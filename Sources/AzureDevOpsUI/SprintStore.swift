import AppKit
import AzureDevOpsCore
import BriefBarCore
import Combine
import CopilotTasks

/// Main-thread view model for the Sprint section, in windows, widgets and popovers: your team's current sprint.
/// It reads Azure DevOps only while one of them is on screen.
@MainActor
final class SprintStore: ObservableObject {
    @Published private(set) var board: SprintBoard?
    /// Your teams, to choose from.
    @Published private(set) var teams: [TeamRef] = []
    @Published private(set) var problem: PulseProblem?
    @Published private(set) var isRefreshing = false
    @Published private(set) var refreshedAt: Date?
    @Published private(set) var hasLoaded = false
    /// Something shows the sprint on screen, so it's read.
    @Published private(set) var isShowing = false
    /// Your open tasks and bugs outside the sprint, as last read, while My Work wants them, or since (`setOutside`); nil
    /// until a read tried.
    @Published private(set) var outside: OutsideWork?
    /// My Work shows their cards, with + All My Tasks: Show Links reads their pull requests, as it does the sprint's.
    @Published private(set) var showsOutside = false
    /// Whose sign-in the sprint and your work outside it were read as, once it's known: a move of one goes only as them
    /// (`SprintMoves`).
    @Published private(set) var account: String?
    /// What the Sprint page shows: the sprint going on, another of the team's sprints, or All My Open Work.
    @Published private(set) var pageShows: PageShows = .current
    /// The team's sprints, past, current and future, for the page's title menu and its ‹ ›, as last read while a window
    /// showed the page; nil until then.
    @Published private(set) var sprints: TeamSprintList?
    /// Why the team's sprints couldn't be read, the last time a read of them failed; nil once one didn't.
    @Published private(set) var sprintsProblem: String?
    /// The board of the sprint the page shows in place of the one going on, as last read; nil while it's read, and while the
    /// page shows the one going on.
    @Published private(set) var browsed: SprintBoard?
    /// Why that board couldn't be read.
    @Published private(set) var browseProblem: PulseProblem?
    /// The stories of your open work, with all their tasks, for All My Open Work, as last read; nil until a read tried.
    @Published private(set) var stories: StoryTasks?
    /// A window shows the Sprint page on screen: what it shows besides the sprint going on is read, and Show Links reads
    /// its pull requests, only while one does.
    @Published private(set) var pageIsShowing = false

    /// What the Sprint page shows. The page's own, in memory only: the sprint going on once BriefBar starts again, or once you
    /// choose another team, or someone else signs in; the sidebar, the widgets, the menu bar, My Work and the command line keep
    /// to the sprint going on.
    enum PageShows: Equatable {
        /// The team's sprint going on, or that there's none.
        case current
        /// Another of the team's sprints, chosen from the page's title or its ‹ ›.
        case sprint(Sprint)
        /// Your open tasks and bugs in every sprint of the team's project, by where they are (`AllMyWork`).
        case allMyWork
    }

    /// What the Sprint page is called among what wants your work outside the sprint read, beside My Work's viewers.
    static let pageViewer = "sprintPage"

    let settings: AppSettings
    let mode: PRStore.Mode
    private let client: ADOClient
    private var engine: SprintEngine?
    /// What shows the sprint right now: windows, widgets and popovers, by name.
    private var viewers: Set<String> = []
    /// What My Work wants of your work outside the sprint, by the name its viewer shows the sprint by.
    private var outsideViewers: [String: OutsideWanted] = [:]
    /// The windows whose Sprint page is on screen, by name: what it shows besides the sprint going on is read only while one
    /// is.
    private var pageViewers: Set<String> = []
    private var cancellables: Set<AnyCancellable> = []

    init(settings: AppSettings, mode: PRStore.Mode, client: ADOClient) {
        self.settings = settings
        self.mode = mode
        self.client = client
        readNextSprint = { team, current in try await TeamSprints.next(of: team, after: current, client: client) }
        settings.$sprintJustMine
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    /// The board as the page shows it: everyone's, or just yours; the sprint going on's, or the one you chose's once it's read;
    /// nil for All My Open Work.
    var shownBoard: SprintBoard? {
        settings.sprintJustMine ? pageBoard?.justMine() : pageBoard
    }

    /// The whole board the page shows, for your own counts whatever's shown: the sprint going on's, or the one you chose's once
    /// it's read; nil for All My Open Work.
    var pageBoard: SprintBoard? {
        switch pageShows {
        case .current: board
        case .sprint(let sprint): browsed?.sprint.id == sprint.id ? browsed : nil
        case .allMyWork: nil
        }
    }

    /// Why what the page shows couldn't be read, or why the refresh that reads it stopped: for another sprint, its own failure
    /// first, as its board, read before, stays and shows.
    var pageProblem: PulseProblem? {
        if case .sprint = pageShows, let browseProblem { return browseProblem }
        return problem
    }

    /// The sprint the page shows in place of the one going on; nil for that one, and for All My Open Work.
    var browsedSprint: Sprint? {
        if case .sprint(let sprint) = pageShows { return sprint }
        return nil
    }

    /// Your open work in every sprint, as All My Open Work shows it: nil until your work outside the sprint, and the stories
    /// it's under, were read.
    func allMyWork(now: Date) -> AllMyWork? {
        guard outside != nil, stories != nil else { return nil }
        return AllMyWork.make(board: board, outside: outside?.without(board), stories: stories, sprints: sprints, now: now)
    }

    /// Your identity in the team's organization, as the sprint's board, or another sprint's, has it, or your work outside the
    /// sprint, all of it assigned to you; empty while none is read.
    var me: String {
        board?.me ?? browsed?.me ?? outside?.items.first?.assignedTo?.id.lowercased() ?? ""
    }

    /// Your name, for your avatar, from the work assigned to you.
    var myName: String? {
        board.flatMap(DisplayName.me(in:)) ?? outside?.items.first?.assignedTo?.name
    }

    /// The work items the page shows besides the sprint's and your work outside it, while a window shows them: another
    /// sprint's, and the stories of your open work with all their tasks. Show Links reads their pull requests, as it does
    /// the sprint's.
    var pageItems: [WorkItem] {
        guard pageIsShowing else { return [] }
        switch pageShows {
        case .current: return []
        case .sprint: return browsed?.items ?? []
        case .allMyWork: return stories?.items ?? []
        }
    }

    private var configuration: SprintEngine.Configuration {
        SprintEngine.Configuration(
            organizations: settings.organizations, team: settings.sprintTeam, interval: TimeInterval(settings.refreshSeconds)
        )
    }

    func start() {
        switch mode {
        case .demo:
            load(demo: Date())
        case .live:
            guard engine == nil else { return }
            let engine = SprintEngine(client: client, configuration: configuration) { [weak self] snapshot in
                DispatchQueue.main.async { [weak self] in
                    MainActor.assumeIsolated { self?.receive(snapshot) }
                }
            }
            self.engine = engine
            Task { await engine.start() }
            settings.$organizations.map { _ in () }
                .merge(with: settings.$sprintTeam.map { _ in () }, settings.$refreshSeconds.map { _ in () })
                .dropFirst()
                .receive(on: DispatchQueue.main)
                .sink { [weak self] in
                    MainActor.assumeIsolated {
                        guard let self, let engine = self.engine else { return }
                        let configuration = self.configuration
                        Task { await engine.setConfiguration(configuration) }
                    }
                }
                .store(in: &cancellables)
        }
    }

    /// Loads once and waits for it (for `--render`).
    func loadOnce() async {
        switch mode {
        case .demo: load(demo: Date())
        case .live: receive(await SprintEngine.loadOnce(client: client, configuration: configuration))
        }
    }

    private func load(demo now: Date) {
        board = DemoData.sprintBoard(now: now)
        outside = DemoData.outsideWork(now: now)
        teams = [DemoData.team, DemoData.otherTeam]
        sprints = DemoData.teamSprints(now: now)
        loadDemoPage(now: now)
        refreshedAt = now.addingTimeInterval(-20)
        hasLoaded = true
    }

    /// What the demo's Sprint page shows besides the sprint going on, made up: another sprint's board, or the stories of your
    /// open work.
    private func loadDemoPage(now: Date = Date()) {
        switch pageShows {
        case .current: browsed = nil
        case .sprint(let sprint): browsed = DemoData.sprintBoard(for: sprint, now: now)
        case .allMyWork: stories = DemoData.storyTasks(now: now)
        }
    }

    /// What the engine read, as it published it; a test's made-up sprint.
    func receive(_ snapshot: SprintSnapshot) {
        // First, so that what was the last one's goes before what was read as someone else shows. What the page shows goes
        // back to the sprint going on: another's team may not have the sprint chosen.
        if account != snapshot.account {
            if account != nil, snapshot.account != nil { showCurrentSprint() }
            account = snapshot.account
        }
        if board != snapshot.board { board = snapshot.board }
        if outside != snapshot.outside {
            if let problem = snapshot.outside?.problem, problem != outside?.problem {
                Log.app.error("Sprint: your work outside it: \(problem, privacy: .public)")
            }
            outside = snapshot.outside
        }
        if sprints != snapshot.sprints {
            sprints = snapshot.sprints
            // The sprint chosen, as the team's sprints have it now: renamed, or given other days, since it was chosen.
            if let chosen = browsedSprint, let renewed = sprints?.sprints.first(where: { $0.id == chosen.id }), renewed != chosen {
                pageShows = .sprint(renewed)
                updatePage()
            }
        }
        if sprintsProblem != snapshot.sprintsProblem {
            if let problem = snapshot.sprintsProblem { Log.app.error("Sprint: your team's sprints: \(problem, privacy: .public)") }
            sprintsProblem = snapshot.sprintsProblem
        }
        if browsed != snapshot.browsed { browsed = snapshot.browsed }
        if browseProblem != snapshot.browseProblem {
            if let problem = snapshot.browseProblem { Log.app.error("Sprint: another sprint: \(problem.logMessage, privacy: .public)") }
            browseProblem = snapshot.browseProblem
        }
        if stories != snapshot.stories {
            if let problem = snapshot.stories?.problem, problem != stories?.problem {
                Log.app.error("Sprint: the stories of your open work: \(problem, privacy: .public)")
            }
            stories = snapshot.stories
        }
        // The sprint chosen is the one going on now: it shows as that one, read once.
        if let current = board?.sprint, browsedSprint?.id == current.id { showCurrentSprint() }
        if teams != snapshot.teams { teams = snapshot.teams }
        if problem != snapshot.problem {
            problem = snapshot.problem
            if let problem = snapshot.problem { Log.app.error("Sprint: \(problem.logMessage, privacy: .public)") }
        }
        if isRefreshing != snapshot.isRefreshing { isRefreshing = snapshot.isRefreshing }
        if refreshedAt != snapshot.refreshedAt { refreshedAt = snapshot.refreshedAt }
        if snapshot.hasLoaded && !hasLoaded { hasLoaded = true }
        // Keep the team found with a sprint going on, so it isn't looked for again.
        if let found = snapshot.foundTeam, settings.sprintTeam == nil {
            Log.app.info("Showing the sprint of a team with one going on today")
            settings.sprintTeam = found
        }
    }

    /// Something started or stopped showing the sprint. Azure DevOps is read only while something does.
    func setVisible(_ visible: Bool, for viewer: String) {
        let wasActive = !viewers.isEmpty
        if visible { viewers.insert(viewer) } else { viewers.remove(viewer) }
        let active = !viewers.isEmpty
        if isShowing != active { isShowing = active }
        guard active != wasActive, let engine else { return }
        Task { await engine.setActive(active) }
    }

    /// What My Work wants of your open tasks and bugs outside the sprint, for one of its viewers: how many there are, for its
    /// line, or their cards too; nil for nothing. They're read with the sprint while any viewer wants either, as long as
    /// something shows the sprint; their pull requests only while one wants their cards.
    func setOutside(_ wanted: OutsideWanted?, for viewer: String) {
        let wasRead = !outsideViewers.isEmpty
        outsideViewers[viewer] = wanted
        let shows = outsideViewers.values.contains(.cards)
        if showsOutside != shows { showsOutside = shows }
        let read = !outsideViewers.isEmpty
        guard read != wasRead, let engine else { return }
        Task { await engine.setReadsOutside(read) }
    }

    /// Whether My Work wants your work outside the sprint read.
    var readsOutside: Bool {
        !outsideViewers.isEmpty
    }

    // MARK: What the Sprint page shows

    /// Shows another of the team's sprints, the one going on, or All My Open Work, on the Sprint page: the one going on
    /// whichever way you chose it. Read at once, unless it was within the hour, for the team's sprints, or this refresh.
    func show(_ shows: PageShows) {
        var shows = shows
        if case .sprint(let sprint) = shows, sprint.id == board?.sprint.id { shows = .current }
        guard shows != pageShows else { return }
        pageShows = shows
        // The last one's failure isn't this one's, as the engine forgets it too.
        browseProblem = nil
        if mode == .demo { loadDemoPage() }
        updatePage()
    }

    /// Shows the sprint going on again.
    func showCurrentSprint() {
        show(.current)
    }

    /// A window's Sprint page came on screen, or left it: what it shows besides the sprint going on is read only while one is.
    func setPageVisible(_ visible: Bool, for viewer: String) {
        if visible { pageViewers.insert(viewer) } else { pageViewers.remove(viewer) }
        guard !pageViewers.isEmpty != pageIsShowing else { return }
        pageIsShowing = !pageViewers.isEmpty
        updatePage()
    }

    /// Tells the engine what the page wants read while a window shows it: the team's sprints, the board of the sprint you
    /// chose, and, for All My Open Work, the stories of your open work, with your work outside the sprint and its pull
    /// requests, as + All My Tasks reads them.
    private func updatePage() {
        setOutside(pageIsShowing && pageShows == .allMyWork ? .cards : nil, for: Self.pageViewer)
        guard let engine else { return }
        let reads = pageIsShowing ? SprintEngine.PageReads(sprint: browsedSprint, stories: pageShows == .allMyWork) : nil
        Task { await engine.setPage(reads) }
    }

    /// Stops reading for good, when Azure DevOps is turned off.
    func stop() {
        cancellables.removeAll()
        if let engine { Task { await engine.stop() } }
        engine = nil
        viewers = []
        isShowing = false
        outsideViewers = [:]
        showsOutside = false
        pageViewers = []
        pageIsShowing = false
    }

    func refresh() {
        guard let engine else { return }
        Task { await engine.refresh() }
    }

    /// Shows another team's sprint: the sprint going on, whatever the page showed of the last one's.
    func choose(_ team: TeamRef) {
        if team.id != (settings.sprintTeam ?? board?.team)?.id { showCurrentSprint() }
        settings.sprintTeam = team
    }

    func open(_ item: WorkItem) {
        AzureDevOps.open(item.webURL)
    }

    /// A work item's title, if it's in the sprint shown, or among your work outside it, or what else the page shows.
    func title(of reference: WorkItemReference) -> String? {
        let items = (board?.items ?? []) + (outside?.items ?? []) + pageItems
        return items.first { $0.copilotTask.reference.matches(reference) }?.title
    }

    /// The task board of the sprint going on, in Azure DevOps: what Open Task Board opens, in the menu bar's list and the
    /// widget, whatever the Sprint page shows.
    var boardURL: URL? {
        board.map { $0.team.taskboardURL(sprint: $0.sprint) }
    }

    func openBoard() {
        guard let boardURL else { return }
        AzureDevOps.open(boardURL)
    }

    /// What the Sprint page shows, in Azure DevOps, as its ↗ opens it: the task board of the sprint going on, or of the one
    /// you chose; for All My Open Work, the work items assigned to you in the team's project.
    var pageURL: URL? {
        let team = board?.team ?? settings.sprintTeam
        switch pageShows {
        case .current: return boardURL
        case .sprint(let sprint): return team?.taskboardURL(sprint: sprint)
        case .allMyWork: return team?.assignedToMeURL
        }
    }

    func openPage() {
        guard let pageURL else { return }
        AzureDevOps.open(pageURL)
    }

    // MARK: Moving your work to another sprint

    /// How long the team's next sprint, once read, stays known.
    static let nextSprintLifetime: TimeInterval = 3_600

    /// The team's next sprint, as last read, by team: after which sprint, and when (`nextSprint`). In memory only; not when
    /// there was none, as one may be added any time.
    private var nextSprints: [String: (sprint: Sprint, after: String, readAt: Date)] = [:]
    /// Reads a team's sprint after the one going on, with one request (`TeamSprints.next`); a test's stand-in.
    var readNextSprint: @MainActor (TeamRef, Sprint) async throws -> Sprint?

    /// A work item of yours, in the sprint or outside it, as last read, by its key; or one the page shows besides, on another
    /// sprint's board or among the stories of your open work, while a window shows it (`pageItem`).
    func item(_ key: WorkItemKey) -> WorkItem? {
        board?.item(key) ?? outside?.items.first { $0.key == key } ?? pageItem(key)
    }

    /// A work item the page shows besides the sprint's, while a window shows the page, which reads it as often as the sprint
    /// then: on another sprint's board, or among the stories of your open work.
    func pageItem(_ key: WorkItemKey) -> WorkItem? {
        guard pageIsShowing else { return nil }
        switch pageShows {
        case .current: return nil
        case .sprint: return browsed?.item(key)
        case .allMyWork: return stories?.item(key)
        }
    }

    /// Your team's sprint after the one going on (`TeamSprints.next`), for Move to Next Sprint: read with one request, only
    /// as you ask for it, and known for an hour, in memory only, unless a move there fails; nil when Azure DevOps has none,
    /// which isn't kept. The demo's is made up.
    func nextSprint(now: Date = Date()) async throws -> Sprint? {
        guard let board else { return nil }
        if let known = knownNextSprint(now: now) { return known }
        if mode == .demo { return nil }
        let team = board.team, current = board.sprint
        let next = try await readNextSprint(team, current)
        nextSprints[team.id] = next.map { ($0, current.id, now) }
        return next
    }

    /// Your team's sprint after the one going on, as read within the hour, without reading it: nil when it wasn't, or there
    /// was none. The demo's is made up.
    func knownNextSprint(now: Date = Date()) -> Sprint? {
        guard let board else { return nil }
        if mode == .demo { return DemoData.nextSprint(now: now) }
        guard let known = nextSprints[board.team.id], known.after == board.sprint.id,
              now.timeIntervalSince(known.readAt) < Self.nextSprintLifetime
        else { return nil }
        return known.sprint
    }

    /// Forgets your team's next sprint, as read, when it's this one: a move there failed, as when it was deleted or renamed
    /// since, so it's read again as you move one there.
    func forgetNextSprint(at path: String) {
        nextSprints = nextSprints.filter { !OutsideWork.isSamePath($0.value.sprint.path, path) }
    }

    /// A work item of yours BriefBar moved to another sprint, as Azure DevOps answered (`SprintMoves`): it shows where it went
    /// at once, off the sprint's board when it left the sprint, among your work outside it in its new iteration; then the
    /// engine keeps it there, over a read that started before, and reads the sprint and your work outside it again.
    func moved(_ item: WorkItem) {
        board = board?.moving(item)
        outside = outside?.placing(item, board: board)
        browsed = browsed?.moving(item)
        guard let engine else { return }
        Task { await engine.moved(item) }
    }

    // MARK: Changing a work item's state

    /// A work item in the sprint, or one of yours outside it, whose state BriefBar changed, as Azure DevOps answered
    /// (`StateChanges`): it shows in its new state at once; then the engine keeps it in it, over a read that started before,
    /// and reads the sprint, with your work outside it, again. The demo's stays so until it's loaded again.
    func changedState(_ item: WorkItem) {
        board = board?.changingState(item)
        outside = outside?.changingState(item)
        browsed = browsed?.changingState(item)
        stories = stories?.changingState(item)
        guard let engine else { return }
        Task { await engine.changedState(item) }
    }
}
