import AppKit
import AzureDevOpsCore
import BriefBarCore
import Combine

/// The work item whose details show beside the sprint, and what's read of it. A work item is read when you open it, and
/// again when the sprint shows that it changed while it shows; what's read is kept in memory for a quarter of an hour, so
/// going back and forth between work items doesn't read them again, and then forgotten, but for the details on screen.
@MainActor
final class WorkItemDetailsStore: ObservableObject {
    /// The work item that shows: as the sprint knows it at first, which shows at once, then as last read.
    @Published private(set) var selected: WorkItem?
    /// Its details, once read; while they're read again, the ones read before.
    @Published private(set) var details: WorkItemDetails?
    @Published private(set) var isLoading = false
    /// Why its details couldn't be read, the last time they were.
    @Published private(set) var failure: ADOError?
    /// A work item you went on from, and the pages that showed over it then, to go back to.
    struct Visit: Equatable {
        var item: WorkItem
        var pages: [ItemRef] = []
    }

    /// The work items you went to from the details, to go back to: the latest last.
    @Published private(set) var history: [Visit] = []
    /// The pages of pull requests and Copilot sessions opened over the work item's details from what's linked to it, the
    /// latest last: ‹ goes back through them first.
    @Published private(set) var pages: [ItemRef] = []

    /// What reading a work item brings: its details, or why they couldn't be read; and who's signed in to the Azure CLI,
    /// when the sign-in says.
    struct Read: Sendable {
        var result: Result<WorkItemDetails, ADOError>
        var account: String?
    }

    /// Reads a work item's details: from Azure DevOps, or, in tests, as they say.
    typealias Reader = @Sendable (WorkItem) async -> Read

    let mode: PRStore.Mode
    private let reader: Reader
    private let now: () -> Date
    /// Whether a window shows the Sprint page, and opening it there: the source's.
    var hasPage: () -> Bool = { false }
    var openPage: () -> Void = {}

    private var board: SprintBoard?
    /// Your work outside the sprint, as My Work last read it, by key: what shows of one of them follows it, as a work item in
    /// the sprint follows the sprint.
    private var outside: [WorkItemKey: WorkItem] = [:]
    /// The team whose sprint showed last: another's closes the details.
    private var team: String?
    /// The windows that show the Sprint page on screen, where the details are: a work item that changes is read again
    /// only while one does, and once one does again.
    private var viewers: Set<String> = []
    private var cache: [WorkItemKey: WorkItemDetails] = [:]
    /// Who's signed in to the Azure CLI, which what's kept was read as, once known.
    private var account: String?
    /// The work item being read, and whether the sprint showed it changed meanwhile, which what's read may not have.
    private var loading: (key: WorkItemKey, task: Task<Void, Never>?, changedMeanwhile: Bool)?
    /// A Copilot session said the work item being read changed while it was read (`reloadIfShowing`): what's read may be
    /// from before, so it's read once more.
    private var rereadAfterLoading: WorkItemKey?
    /// Forgets what was read a quarter of an hour ago, when it's due.
    private var expiry: Task<Void, Never>?
    private var cancellables: Set<AnyCancellable> = []

    /// What's read shows without being read again for this long, unless the sprint shows that it changed.
    static let freshFor: TimeInterval = 60
    /// And is kept, to show while it's read again, for this long, for this many work items. The details on screen stay
    /// while they show.
    static let keptFor: TimeInterval = 15 * 60
    static let keptCount = 30

    /// - Parameters:
    ///   - outside: your work outside the sprint, as My Work reads it (`SprintStore.outside`), nil while nothing's read of it;
    ///     none by default.
    ///   - reader: how to read a work item's details live; Azure DevOps, with `client`, by default.
    init(
        mode: PRStore.Mode, client: ADOClient, board: AnyPublisher<SprintBoard?, Never>,
        outside: AnyPublisher<[WorkItem]?, Never> = Empty().eraseToAnyPublisher(), now: @escaping () -> Date = Date.init,
        reader: Reader? = nil
    ) {
        self.mode = mode
        self.reader = reader ?? { [client] item in await Self.read(item, client: client) }
        self.now = now
        board
            .receive(on: DispatchQueue.main)
            .sink { [weak self] board in MainActor.assumeIsolated { self?.boardChanged(board) } }
            .store(in: &cancellables)
        outside
            .receive(on: DispatchQueue.main)
            .sink { [weak self] items in MainActor.assumeIsolated { self?.outsideChanged(items) } }
            .store(in: &cancellables)
    }

    /// Shows a work item from the sprint: where you came from before is forgotten.
    func show(_ item: WorkItem) {
        history = []
        pages = []
        select(item)
    }

    /// Shows a work item the details link to, such as a story's task, to come back from, with the pages that showed.
    func follow(_ item: WorkItem) {
        guard let selected else { return }
        guard selected.key != item.key else {
            // Its own, from a page over it: back to it.
            pages = []
            return
        }
        history.append(Visit(item: selected, pages: pages))
        pages = []
        select(item)
    }

    /// Shows the page of a pull request or a Copilot session linked to the work item, over its details, to come back from;
    /// one that shows already, under the one on top, by going back to it.
    func open(page ref: ItemRef) {
        guard selected != nil, ref.kind != .workItem else { return }
        if let index = pages.firstIndex(of: ref) {
            pages = Array(pages.prefix(through: index))
        } else {
            pages.append(ref)
        }
    }

    /// Shows a work item from the sprint with the page of something linked to it over its details, as a link on its card
    /// opens it: where you came from before is forgotten, and ‹ goes back to the work item. False for a work item, which
    /// has no page.
    @discardableResult
    func show(page ref: ItemRef, over item: WorkItem) -> Bool {
        guard ref.kind != .workItem else { return false }
        show(item)
        open(page: ref)
        return true
    }

    /// Back from a page, then to the work item you came from, with the pages that showed over it.
    func back() {
        if !pages.isEmpty {
            pages.removeLast()
            return
        }
        guard let previous = history.popLast() else { return }
        select(previous.item)
        pages = previous.pages
    }

    /// Back to one of the pages that show, or, for nil, to the work item under them.
    func back(toPage index: Int?) {
        guard let index else {
            pages = []
            return
        }
        guard pages.indices.contains(index) else { return }
        pages = Array(pages.prefix(through: index))
    }

    /// Takes the pages away, those to go back to too: when Show Links goes off, which they come from.
    func closePages() {
        pages = []
        history = history.map { Visit(item: $0.item) }
    }

    /// Whether ‹ goes anywhere.
    var canGoBack: Bool { !pages.isEmpty || !history.isEmpty }

    func close() {
        cancelLoading()
        selected = nil
        details = nil
        failure = nil
        history = []
        pages = []
    }

    /// From a list or a widget: shows the work item on the Sprint page, in BriefBar's window; in Azure DevOps when no
    /// window shows that page.
    func reveal(_ item: WorkItem) {
        guard hasPage() else {
            AzureDevOps.open(item.webURL)
            return
        }
        show(item)
        openPage()
    }

    /// Reads it again, now.
    func reload() {
        guard let selected else { return }
        load(selected)
    }

    /// Reads it again now if it's one of these, as a Copilot session said it changed it (`AgentRereads`): only while a
    /// window shows the details; and once more after the read under way, which may be from before the change.
    func reloadIfShowing(_ keys: Set<WorkItemKey>) {
        guard let selected, !viewers.isEmpty, keys.contains(selected.key) else { return }
        if let loading {
            if loading.key == selected.key { rereadAfterLoading = selected.key }
            return
        }
        load(selected)
    }

    /// Reads it again when what shows was read a while ago: when its page shows again.
    func refreshIfStale() {
        guard let selected, loading == nil, !isFresh(cache[selected.key], for: selected) else { return }
        load(selected)
    }

    func openInAzureDevOps() {
        guard let selected else { return }
        AzureDevOps.open(selected.webURL)
    }

    /// A window started or stopped showing the Sprint page on screen.
    func setVisible(_ visible: Bool, for viewer: String) {
        if visible {
            viewers.insert(viewer)
            refreshIfStale()
        } else {
            viewers.remove(viewer)
            // What shows is forgotten in time too, now.
            if viewers.isEmpty { scheduleExpiry() }
        }
    }

    /// Forgets what was read a quarter of an hour ago or more: the work items read before, and the one that shows, but
    /// while it shows on screen.
    func expire() {
        let date = now()
        cache = cache.filter { date.timeIntervalSince($0.value.readAt) < Self.keptFor }
        if viewers.isEmpty, let details, date.timeIntervalSince(details.readAt) >= Self.keptFor {
            close()
        }
        scheduleExpiry()
    }

    /// The work items whose details are kept, for tests.
    var keptWorkItems: Set<WorkItemKey> { Set(cache.keys) }

    /// A work item the details link to, such as a task: the newest of what the sprint knows of it and what was read with
    /// the details.
    func linked(_ link: WorkItemDetails.Link) -> WorkItem? {
        guard let organization = selected?.organization else { return link.item }
        return Self.newest(known(WorkItemKey(organization, link.workItemId)), link.item)
    }

    /// Someone signed in to the Azure CLI, as the pull requests' refresh or a read tells. When it's someone else than
    /// before, nothing read as the last one stays: what shows closes, what's being read stops, and what's kept goes, as
    /// the sprint starts over with what the new one can read.
    func accountChanged(_ account: String?) {
        guard let account else { return }
        defer { self.account = account }
        guard let known = self.account, known != account else { return }
        close()
        cache = [:]
        scheduleExpiry()
        Log.app.info("Signed in to the Azure CLI as another account: forgot the work items' details")
    }

    /// Stops for good, when Azure DevOps is turned off, and forgets what it read.
    func stop() {
        close()
        cache = [:]
        board = nil
        outside = [:]
        account = nil
        viewers = []
        expiry?.cancel()
        expiry = nil
        cancellables.removeAll()
    }

    /// For `--render`: the work item's details, read once, and waited for.
    func loadOnce(_ item: WorkItem) async {
        show(item)
        while let task = loading?.task {
            await task.value
            // A read that ended without finishing: don't wait on it again.
            if loading?.task == task { break }
        }
    }

    // MARK: Reading

    private func select(_ item: WorkItem) {
        // The newest of what the sprint knows and what came with it, such as a link read with other details: what it
        // knows of when it changed decides whether what's kept of it is still fresh.
        let item = Self.newest(known(item.key), item) ?? item
        let key = item.key
        if selected?.key != key {
            cancelLoading()
            failure = nil
        }
        let cached = cache[key].flatMap { now().timeIntervalSince($0.readAt) < Self.keptFor ? $0 : nil }
        selected = Self.newest(item, cached?.item)
        details = cached
        if loading?.key != key, !isFresh(cached, for: item) {
            load(item)
        }
    }

    private func isFresh(_ details: WorkItemDetails?, for item: WorkItem) -> Bool {
        guard let details else { return false }
        if Self.isNewer(item.changedAt, than: details.item.changedAt) { return false }
        return now().timeIntervalSince(details.readAt) < Self.freshFor
    }

    private func load(_ item: WorkItem) {
        cancelLoading()
        let key = item.key
        isLoading = true
        switch mode {
        case .demo:
            let read = DemoData.workItemDetails(organization: item.organization, id: item.id, now: now())
                ?? WorkItemDetails(item: item, readAt: now())
            loading = (key, nil, false)
            finish(key, Read(result: .success(read), account: nil))
        case .live:
            let reader = self.reader
            let task = Task { [weak self] in
                let result = await reader(item)
                // Another work item, or none, shows now.
                guard !Task.isCancelled else { return }
                self?.finish(key, result)
            }
            loading = (key, task, false)
        }
    }

    /// Reads a work item's details from Azure DevOps, with the sign-in its requests used.
    nonisolated static func read(_ item: WorkItem, client: ADOClient) async -> Read {
        let result: Result<WorkItemDetails, ADOError>
        do {
            result = .success(try await WorkItemDetailsReader.read(
                client: client, organization: item.organization, project: item.project, id: item.id
            ))
        } catch let error as ADOError {
            result = .failure(error)
        } catch {
            result = .failure(.network(error.localizedDescription))
        }
        // The token the requests went with, which the client keeps, even one it got again during them.
        return Read(result: result, account: try? await client.tokens.token().account)
    }

    private func finish(_ key: WorkItemKey, _ outcome: Read) {
        guard let current = loading, current.key == key else { return }
        loading = nil
        isLoading = false
        let readsAgain = rereadAfterLoading == key
        if readsAgain { rereadAfterLoading = nil }
        defer {
            // A session said it changed while it was read: once more, while it's on screen, unless a read is under way
            // again already.
            if readsAgain, loading == nil, !viewers.isEmpty, let selected, selected.key == key { load(selected) }
        }
        if let account = outcome.account, let known = self.account, account != known {
            // Someone else signed in while it was read: start over, without what was read as either.
            accountChanged(account)
            return
        }
        if let account = outcome.account { self.account = account }
        switch outcome.result {
        case .success(let read):
            remember(read)
            defer { scheduleExpiry() }
            guard selected?.key == key else { return }
            details = read
            failure = nil
            // What the sprint, or a link, last said of it.
            let shown = Self.newest(known(key), selected)
            selected = Self.newest(shown, read.item)
            // The sprint showed it changed while it was read, after what was read: read it again, while it's on screen,
            // rather than show an old description under a new title.
            if current.changedMeanwhile, !viewers.isEmpty, let shown, Self.isNewer(shown.changedAt, than: read.item.changedAt) {
                load(shown)
            }
        case .failure(let error):
            guard selected?.key == key else { return }
            failure = error
            Log.app.error("Couldn't read a work item's details: \(error.description, privacy: .public)")
            // The sprint showed it changed while it was read: try again, while it's on screen.
            if current.changedMeanwhile, !viewers.isEmpty, let selected { load(selected) }
        }
    }

    private func cancelLoading() {
        loading?.task?.cancel()
        loading = nil
        rereadAfterLoading = nil
        isLoading = false
    }

    /// Wakes when the oldest of what's kept is a quarter of an hour old: what's read before, and what shows while it isn't
    /// on screen.
    private func scheduleExpiry() {
        expiry?.cancel()
        expiry = nil
        var dates = cache.values.map(\.readAt)
        if viewers.isEmpty, let details { dates.append(details.readAt) }
        guard let oldest = dates.min() else { return }
        let delay = max(oldest.addingTimeInterval(Self.keptFor).timeIntervalSince(now()), 1)
        expiry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            self?.expire()
        }
    }

    private func remember(_ read: WorkItemDetails) {
        let date = now()
        cache[read.key] = read
        cache = cache.filter { date.timeIntervalSince($0.value.readAt) < Self.keptFor }
        if cache.count > Self.keptCount {
            for old in cache.values.sorted(by: { $0.readAt < $1.readAt }).prefix(cache.count - Self.keptCount) {
                cache[old.key] = nil
            }
        }
    }

    /// The sprint refreshed: what shows of the work item follows it, and its details are read again when it changed since,
    /// while they're on screen; otherwise once they are. Another team's sprint closes them. The sprint's store calls it
    /// through `init`'s publisher.
    func boardChanged(_ board: SprintBoard?) {
        self.board = board
        guard let board else { return }
        if let team, team != board.team.id, selected != nil {
            close()
        }
        team = board.team.id
        guard let selected, let fresh = board.item(selected.key) else { return }
        keepUp(with: fresh)
    }

    /// Your work outside the sprint was read again, for My Work: what shows of one of them follows it, and its details are
    /// read again when it changed, as for the sprint's (`boardChanged`); or once it's no longer among them, as once it's
    /// done, to show what it is now; but not when what was read goes (nil), as for another team or account. The source's
    /// store calls it through `init`'s publisher.
    func outsideChanged(_ items: [WorkItem]?) {
        let before = outside
        outside = Dictionary((items ?? []).map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        guard items != nil, let selected, board?.item(selected.key) == nil else { return }
        if let fresh = outside[selected.key] {
            keepUp(with: fresh)
        } else if before[selected.key] != nil {
            // Now, or once more after a read under way, which may be from before.
            reloadIfShowing([selected.key])
        }
    }

    /// A work item whose state BriefBar changed that the sprint's board doesn't have, as Azure DevOps answered
    /// (`StateChanges`), such as one My Work's Map shows: what shows of it follows at once, and its details are read again
    /// while they show, as for the sprint's (`keepUp`).
    func changed(_ item: WorkItem) {
        guard selected?.key == item.key else { return }
        keepUp(with: item)
    }

    /// A work item as the sprint, or your work outside it, has it now.
    private func known(_ key: WorkItemKey) -> WorkItem? {
        board?.item(key) ?? outside[key]
    }

    /// What shows of the work item follows it as the sprint, or your work outside it, has it now, and its details are read
    /// again when it changed since, while they're on screen.
    private func keepUp(with fresh: WorkItem) {
        guard let selected else { return }
        let changed = Self.isNewer(fresh.changedAt, than: selected.changedAt)
        let newest = Self.newest(fresh, selected)
        if newest != selected { self.selected = newest }
        if loading?.key == fresh.key {
            // Being read: what comes may be from before the change, which its end checks.
            if changed { loading?.changedMeanwhile = true }
        } else if !viewers.isEmpty, Self.isNewer(fresh.changedAt, than: details?.item.changedAt ?? selected.changedAt) {
            // It changed since it was read, or, when it couldn't be, since it showed: read it again.
            load(fresh)
        }
    }

    /// The one that changed last; the sprint's, which knows its team's states, when neither did. One that doesn't say when
    /// it changed, such as a linked work item that couldn't be read, gives way to what's read. The details guess the
    /// category of the state, so they keep the sprint's while it's in the same state, of the same type and in the same
    /// project: not once it was turned into another type, or moved to another project, whose process may put a state of
    /// the same name in another category. Its type's and project's names whatever the case of their letters.
    /// Work items from several reads, once each: of one more than one has, the newest (`newest`), where the first of them
    /// listed it; nil when none of them was read, as `init`'s `outside` takes them.
    nonisolated static func merged(_ reads: [[WorkItem]?]) -> [WorkItem]? {
        guard reads.contains(where: { $0 != nil }) else { return nil }
        var order: [WorkItemKey] = []
        var byKey: [WorkItemKey: WorkItem] = [:]
        for item in reads.compactMap({ $0 }).joined() {
            if let known = byKey[item.key] {
                byKey[item.key] = newest(known, item)
            } else {
                order.append(item.key)
                byKey[item.key] = item
            }
        }
        return order.compactMap { byKey[$0] }
    }

    nonisolated static func newest(_ sprint: WorkItem?, _ read: WorkItem?) -> WorkItem? {
        guard let read else { return sprint }
        guard let sprint else { return read }
        if sprint.changedAt != nil || read.changedAt == nil {
            guard isNewer(read.changedAt, than: sprint.changedAt) else { return sprint }
        }
        var item = read
        if item.state == sprint.state, item.type.caseInsensitiveCompare(sprint.type) == .orderedSame,
           item.project.caseInsensitiveCompare(sprint.project) == .orderedSame {
            item.category = sprint.category
        }
        if item.rank == nil { item.rank = sprint.rank }
        return item
    }

    private nonisolated static func isNewer(_ date: Date?, than other: Date?) -> Bool {
        guard let date, let other else { return false }
        return date > other
    }

    // MARK: Saying what went wrong

    /// What to say when a work item's details can't be read, but for signing in, which shows its own way.
    nonisolated static func message(for error: ADOError) -> String {
        switch error {
        case .notFound: return "Azure DevOps can't find this work item. It may have been deleted, or moved where you can't see it."
        case .forbidden: return "You don't have access to this work item."
        case .otherDirectory(let organization, _): return "\(organization) is in a directory your Azure CLI isn't signed in to."
        case .offline: return "You're offline."
        case .throttled: return "Azure DevOps asked BriefBar to slow down. Try again in a minute."
        default: return error.description
        }
    }
}
