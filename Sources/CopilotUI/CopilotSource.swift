import AppKit
import BriefBarCore
import BriefBarUI
import Combine
import CopilotCore
import SwiftUI

/// What every GitHub Copilot app session is doing: which are running, which need you, and which have
/// finished or stopped. It reads the Copilot app's own files, and needs no permission.
@MainActor
package final class CopilotSource: BriefBarSource {
    /// 2: Show Links. 3: what Copilot recorded of a session's work, for a work item's details. 4: a session's
    /// conversation, for summaries. 5: with Pull Request Order on, which pull request each session started from or opened.
    /// 6: with Updates from Copilot Sessions on, what sessions tell BriefBar they work on and opened.
    /// 7: with Pull Request Order on, while Apple Intelligence is on, the titles of the sessions on a mission's pull
    /// requests help Apple's on-device model name it, on this Mac.
    /// 8: with Pull Request Order on, while Apple Intelligence is on, the titles of the sessions on a mission's pull
    /// requests also help Apple's on-device model tell whether they look like different pieces of work, to suggest
    /// splitting it, on this Mac.
    nonisolated package static let descriptionVersion = 8

    package let id = SourceID.copilot
    package let name = "GitHub Copilot"
    package let symbol = "waveform.path.ecg"
    package let description = SourceDescription(
        version: CopilotSource.descriptionVersion,
        summary: "Your Copilot app sessions, and which need you",
        reads: "The GitHub Copilot app's own files under ~/.copilot, read-only: its database of sessions, and each session's event log; BriefBar never changes them. Only if you turn on Show Links: also which pull request each session started from or opened, and its project's GitHub repository and folder name, from the same database; and, when you open the details of a work item a session is linked to, or ask for a summary of the session or of something it's linked to, what Copilot recorded of that session's work: its checkpoints, the notes Copilot writes as a session goes on, and the last thing it said, which BriefBar keeps in memory only. New: only if you turn on Pull Request Order: also which pull request each session started from or opened, and its project's GitHub repository and folder name, from the same database, to tell which pull requests sessions opened under the session that coordinates them. New: only if you turn on Pull Request Order: while Apple Intelligence is on, the titles of the sessions on a mission's pull requests help Apple's on-device model name it, and tell whether its pull requests look like different pieces of work, to suggest splitting it, on this Mac. New: only when a summary is written of a session, or of something linked to it, or, for one ten minutes old or more, again as you open it, to tell whether it's still current: what was asked in that session, by you or by another session, and Copilot's answers, from its event log. With Apple Intelligence, what a summary is written from stays on this Mac; with a Copilot model, BriefBar sends it to GitHub Copilot through the Copilot CLI, which keeps a copy in its session history. BriefBar keeps none of it. New: only if you turn on Updates from Copilot Sessions, in Settings › Agents: what each session tells BriefBar through its tools for agents, the work items and pull requests it's working on and the pull requests it opened, which BriefBar shows with Show Links and Pull Request Order: what it works on until it says it stopped, it's archived or it's been idle for a day, and what it opened for 30 days. It keeps only which finished sessions you've cleared or, with Move Viewed Sessions to Idle on, viewed, with Show Links, the links you add to sessions or hide, and, with Updates from Copilot Sessions, what sessions told it, as references only, never titles.",
        network: "None from BriefBar: Copilot's list makes no network requests. When a summary is written with a Copilot model, the Copilot CLI sends what it covers to GitHub Copilot.",
        needs: "Nothing: macOS doesn't protect these files.",
        requirements: []
    )
    package let sections = [
        SectionInfo(
            id: .copilotSessions, title: "Sessions", symbol: "waveform.path.ecg",
            tint: Color(red: 0.86, green: 0.30, blue: 0.56), counted: CountNoun("Copilot session", "Copilot sessions"),
            states: Set(ItemState.allCases), surfaces: [.menuBar, .widgets, .windows]
        ),
    ]
    package var panelWidth: CGFloat { MenuPanelView.width }

    /// The groups counted in the menu bar: what to look at. Idle only shows in the list.
    private static let shownPhases: [DisplayPhase] = [.needsYou, .running, .done, .stopped]

    private let services: AppServices
    let settings: AppSettings
    let store: SessionStore
    /// Show Sessions on a Razer Naga.
    private let naga: NagaLights
    private var linkObservers: Set<AnyCancellable> = []
    /// What `--render` read, for its other pictures.
    private var rendered: EngineSnapshot?

    /// - Parameter mouse: the Razer Naga Trinity whose lights show the sessions, with Show Sessions on a Razer Naga on:
    ///   only the app itself passes it, never `--render` or the demo.
    package convenience init(services: AppServices, mouse: (any NagaLighting)? = nil) {
        // The demo reads only made-up data, never your own, and its sessions are the app's, never the CLI's.
        self.init(
            services: services, paths: services.isDemo ? CopilotPaths.overridden() : CopilotPaths.default(), mouse: mouse
        )
    }

    /// With the Copilot folder it reads, such as a test's, and, for a test, whether the Copilot app is on this Mac.
    init(
        services: AppServices, paths: CopilotPaths?, mouse: (any NagaLighting)? = nil,
        isAppInstalled: (@MainActor () -> Bool)? = nil
    ) {
        self.services = services
        settings = AppSettings(defaults: services.defaults)
        store = SessionStore(
            settings: settings, paths: paths, sentTasks: services.sentTasks,
            isAppInstalled: isAppInstalled ?? { [isDemo = services.isDemo] in isDemo || CopilotApp.isInstalled }
        )
        naga = NagaLights(mouse: mouse, settings: settings, store: store)
    }

    private func environment<V: View>(_ view: V) -> some View {
        view
            .interfaceOptions(from: services)
            .environmentObject(store)
            .environmentObject(settings)
            .environmentObject(services)
            .environmentObject(services.loginItem)
    }

    // MARK: Lifecycle

    package func start() {
        store.start()
        naga.start()
        tellStories()
        tellDemoUpdates()
        // After the change: a @Published value emits before it's set.
        services.links.$isOn.removeDuplicates().map { _ in () }
            .merge(with: services.pullRequestOrder.$isOn.removeDuplicates().map { _ in () })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.store.setReadsLinks(self.readsLinks)
                    self.publishLinks()
                    self.publishOrder()
                }
            }
            .store(in: &linkObservers)
        // What sessions told BriefBar, as they tell it, with Updates from Copilot Sessions on; and as time passes, which
        // ends what an idle session works on, and what was told long enough ago.
        services.sessionUpdates.$reports.map { _ in () }
            .merge(with: services.sessionUpdates.$isOn.removeDuplicates().map { _ in () })
            .merge(with: store.$now.dropFirst().filter { [weak self] _ in
                MainActor.assumeIsolated { self?.services.sessionUpdates.isOn == true }
            }.map { _ in () })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in MainActor.assumeIsolated { self?.sessionUpdatesChanged() } }
            .store(in: &linkObservers)
        store.$sessions
            .sink { [weak self] sessions in
                MainActor.assumeIsolated {
                    self?.publishLinks(sessions)
                    self?.publishOrder(sessions)
                }
            }
            .store(in: &linkObservers)
        // Where ↗ on a session's Ask… answer opens it, the Copilot app or Terminal, for its tooltip, as the app is installed
        // or removed, though no session changed: once that's set, which Published tells before it is.
        store.$appInstalled.removeDuplicates().dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.publishLinks() } }
            .store(in: &linkObservers)
        store.$orderSessions.removeDuplicates()
            .sink { [weak self] sessions in MainActor.assumeIsolated { self?.publishOrder(orderSessions: sessions) } }
            .store(in: &linkObservers)
        // Once what it lists was read with where each session's work goes, though no session changed: till then, what a
        // mission is made of isn't counted. After the change, with the sessions read with it.
        store.$hasReadLinks.removeDuplicates().dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.publishOrder() } }
            .store(in: &linkObservers)
    }

    package func stop() {
        linkObservers.removeAll()
        // The mouse's lights go off, as they'd show sessions it no longer follows.
        naga.stop()
        // Ask… of its sessions stops, and what they were asked and answered goes, as their summaries go with what it said:
        // every session's, one that left its list since it was asked too, such as one archived meanwhile, but the tasks
        // BriefBar sent, which Azure DevOps lists.
        let tasks = Set(services.sentTasks.tasks.compactMap { ItemRef.session($0.id) })
        services.sessionAsks.forgetSessions { !tasks.contains($0) }
        // And what it opens in Terminal: a session still being opened opens nothing now.
        store.stop()
        services.links.withdraw(.copilot)
        services.stories.withdraw(.copilot)
        services.pullRequestOrder.withdraw(.copilot)
    }

    package func deleteSavedData() {
        settings.forgetDismissed()
        // The links you added or hid to Copilot sessions.
        services.links.forget(.copilot)
        // Which sessions told the orders, and the pull requests opened under a session, when that's what you focus on.
        services.pullRequestOrder.forget(.copilot)
        // Scripts that would have opened sessions in Terminal, but never ran. The demo never writes any.
        if !services.isDemo { CLISession.forgetScripts() }
    }

    /// Whether the engine reads where each session's work goes: for Show Links, and for Pull Request Order.
    private var readsLinks: Bool {
        services.links.isOn || services.pullRequestOrder.isOn
    }

    // MARK: Show Links

    /// Tells Show Links about the sessions: what each one is, the branch and repository it works in, and the pull requests
    /// the app recorded it started from or opened. The tasks BriefBar sent are the source's that sent them to tell.
    private func publishLinks(_ sessions: [SessionSnapshot]? = nil) {
        let links = services.links
        guard links.isOn else {
            links.withdraw(.copilot)
            return
        }
        var facts: [ItemLink] = []
        for session in sessions ?? store.sessions where store.task(for: session.id) == nil {
            facts += session.recordedLinks
        }
        let updates = services.sessionUpdates
        if updates.isOn {
            facts += updates.reports.links(Self.listing(sessions ?? store.sessions), now: store.now)
        }
        links.publish(.copilot, links: facts, items: items(sessions ?? store.sessions))
    }

    // MARK: Updates from Copilot Sessions

    /// The sessions it lists, the app's and the tasks BriefBar sent, and since when each idle one has been: what a session
    /// told BriefBar shows only while it's listed, and what it works on until it's been idle for a day.
    nonisolated static func listing(_ sessions: [SessionSnapshot]) -> SessionReports.Listing {
        var listing = SessionReports.Listing()
        for session in sessions {
            guard let ref = ItemRef.session(session.id) else { continue }
            listing.sessions.insert(ref)
            if session.phase == .idle { listing.idleSince[ref] = session.since ?? .distantPast }
        }
        return listing
    }

    /// What sessions told BriefBar changed, or Updates from Copilot Sessions was turned on or off: the pull requests each
    /// opened go with it for Pull Request Order, and what each works on shows again.
    private func sessionUpdatesChanged() {
        let updates = services.sessionUpdates
        let told = SessionReports.Listing(sessions: Set(updates.reports.reports.keys))
        store.setTold(opened: updates.isOn ? updates.reports.opened(told, now: store.now) : [:])
        publishLinks()
        publishOrder()
    }

    /// What each of the app's sessions is, as its row shows it, and what opening it does.
    private func items(_ sessions: [SessionSnapshot]) -> [LinkedItem] {
        var items: [LinkedItem] = []
        for session in sessions where store.task(for: session.id) == nil {
            guard let ref = ItemRef.session(session.id) else { continue }
            let store = self.store
            items.append(LinkedItem(
                ref: ref, label: session.displayName, title: session.displayName, symbol: session.rowSymbol,
                color: session.phase == .idle ? .secondary : session.rowColor, textColor: session.rowTextColor,
                state: session.phase.state, status: session.headline,
                place: [session.projectName, session.branch].compactMap { $0 }.joined(separator: " · "), hint: session.branchHint,
                date: session.since,
                open: {
                    // As it is when you click it.
                    store.open(store.sessions.first { $0.id == session.id } ?? session)
                },
                openItself: ({ store.openItself(session) }, store.opensItselfHelp)
            ))
        }
        return items
    }

    // MARK: Pull Request Order

    /// Tells Pull Request Order about the sessions, while it's on: the pull requests each opened, as the app recorded them,
    /// the sessions that started and coordinate it, what each session is, for a mission to name them, and what each
    /// does or how it ended, and since when, which its pull requests' stages follow: a task BriefBar sent's too, which
    /// has no row of its own until you open it in the Copilot app; and whether the sessions were read with where each
    /// one's work goes.
    private func publishOrder(_ sessions: [SessionSnapshot]? = nil, orderSessions: [OrderSession]? = nil) {
        let order = services.pullRequestOrder
        guard order.isOn else {
            order.withdraw(.copilot)
            return
        }
        let updates = services.sessionUpdates
        let working = updates.isOn ? updates.reports.workingOn(Self.listing(sessions ?? store.sessions), now: store.now) : [:]
        let shown = sessions ?? store.sessions
        var activities: [ItemRef: StageSession.Activity] = [:]
        var since: [ItemRef: Date] = [:]
        for session in shown {
            guard let ref = ItemRef.session(session.id) else { continue }
            activities[ref] = session.stageActivity
            since[ref] = session.since
        }
        order.publish(
            .copilot, sessions: orderSessions ?? store.orderSessions, items: items(shown), working: working,
            sessionActivities: activities, activitiesSince: since, listed: store.hasReadLinks
        )
    }

    /// Tells the details what's known of its sessions, when they ask, and summaries what was said in each,
    /// as it writes a summary.
    func tellStories() {
        services.stories.register(.copilot, kinds: [.session]) { [weak self] ref in await self?.tell(ref) }
        services.stories.registerContext(.copilot, kinds: [.session]) { [weak self] ref in
            await self?.conversation(ref) ?? []
        }
    }

    /// What Copilot knows of a session beyond its row: where it stands, if it's one of the app's, and what Copilot recorded
    /// of its work, the app's or a task's that Azure DevOps sent, read from its folder off the main thread.
    private func tell(_ ref: ItemRef) async -> ItemStory? {
        let snapshot = store.sessions.first { ItemRef.session($0.id) == ref }
        // Nothing's read once Show Links is off, or the details stopped asking.
        guard let paths = store.paths, services.links.isOn, !Task.isCancelled else {
            return SessionStory.make(snapshot: snapshot, account: nil)
        }
        let id = ref.id
        let account = await Self.offMain { Task.isCancelled ? nil : SessionAccount.read(paths: paths, id: id) }
        return SessionStory.make(snapshot: snapshot, account: account)
    }

    /// What was asked in a session and what Copilot answered, the app's or a task's that Azure DevOps sent, read from its
    /// log off the main thread, for a summary as it's written (`SessionConversation`). Nothing's read once Show Links is
    /// off, or the summary stopped, even when that's while it's read.
    private func conversation(_ ref: ItemRef) async -> [ItemStory.Fact] {
        guard let paths = store.paths, services.links.isOn, !Task.isCancelled else { return [] }
        let id = ref.id
        let digest = await Self.offMain { SessionConversation.digest(paths: paths, id: id) }
        guard services.links.isOn, !Task.isCancelled, !digest.isEmpty else { return [] }
        return [ItemStory.Fact("Conversation", digest)]
    }

    /// Does `work` off the main thread, and stops it when the task that waits for it is cancelled: work that hasn't
    /// started by then finds itself cancelled, and a read checks before each file it opens.
    private static func offMain<Value: Sendable>(_ work: @escaping @Sendable () -> Value) async -> Value {
        let task = Task.detached(priority: .utility, operation: work)
        return await withTaskCancellationHandler { await task.value } onCancel: { task.cancel() }
    }

    // MARK: Menu bar

    package func segment(for section: SectionID) -> MenuBarSegment {
        let counts = store.counts
        let font = NSFont.menuBarFont(ofSize: 0)
        let title = NSMutableAttributedString()
        for phase in Self.shownPhases where counts[phase] > 0 {
            title.append(NSAttributedString(string: " "))
            // Monochrome keeps the check and the exclamation mark cut out; one palette color fills them in.
            title.append(MenuBarDrawing.symbol(phase.symbol, color: phase.nsColor, font: font, sizeDelta: -2, monochrome: true))
            title.append(MenuBarDrawing.count(counts[phase], font: font))
        }
        let spoken = Self.shownPhases.filter { counts[$0] > 0 }.map { "\(counts[$0]) \($0.countLabel(counts[$0]))" }
        return MenuBarSegment(
            glyph: symbol,
            title: title,
            summary: spoken.isEmpty ? "Copilot: all quiet" : "Copilot: " + spoken.joined(separator: ", "),
            count: counts.needsYou,
            needsAttention: counts.needsYou > 0,
            states: counts.states
        )
    }

    package var segmentsChanged: AnyPublisher<Void, Never> {
        store.$counts.removeDuplicates().map { _ in () }.eraseToAnyPublisher()
    }

    /// Sessions that need you, are running, finished or stopped. Idle ones aren't in any state. That list mixes every
    /// source's, newest first, so it doesn't nest them: one that another started has its ↳ tag there.
    package func stateRows(for section: SectionID) -> [StateRow] {
        store.sessions.compactMap { session in
            session.phase.state.map { state in
                StateRow(
                    id: session.id, state: state, date: session.since,
                    view: AnyView(environment(SessionRow(session: session, nests: false)))
                )
            }
        }
    }

    /// The same sessions, each in a sentence: what it waits for you on, or how it ended. Copilot's are in BriefBar's
    /// own words, without Apple Intelligence. A task's opens what it's for as its row does: from the window's Overview,
    /// its pull request in the window wherever it can.
    package func briefLines(for section: SectionID) -> [BriefLine] {
        store.sessions.compactMap { session in
            session.phase.state.map { state in
                var show: (@MainActor () -> Bool)?
                if store.task(for: session.id) != nil {
                    show = { [store] in store.show(session) }
                }
                return BriefLine(
                    id: "copilot/\(session.id)/\(session.reason.rawValue)", source: id, state: state, date: session.since,
                    sentence: session.briefSentence, open: { [store] in store.open(session) }, show: show
                )
            }
        }
    }

    /// Any session's change, such as a new question, not only the counts.
    package var stateRowsChanged: AnyPublisher<Void, Never> {
        store.$sessions.map { _ in () }.eraseToAnyPublisher()
    }

    package func panel(for section: SectionID) -> AnyView {
        AnyView(environment(MenuPanelView()))
    }

    package func page(for section: SectionID) -> AnyView {
        AnyView(environment(SessionsPage()).environment(\.panelStyle, .page))
    }

    package func panelWillShow(_ section: SectionID) {
        store.refresh()
    }

    // MARK: Widgets

    package func widget(for section: SectionID, size: WidgetSize, rows: Int) -> AnyView {
        AnyView(environment(WidgetSectionView(rows: rows)))
    }

    package func widgetHeight(for section: SectionID, rows: Int) -> CGFloat {
        WidgetSectionView.height(rows: rows, options: services.interfaceOptions)
    }

    package func widgetWidth(for section: SectionID, size: WidgetSize) -> CGFloat {
        size.width
    }

    package func widgetMenu(for section: SectionID) -> AnyView {
        AnyView(environment(SourceMenuContent()))
    }

    // MARK: Settings

    package func settingsView() -> AnyView {
        AnyView(environment(CopilotSettings()))
    }

    // MARK: Rendering

    package func loadForRendering() async {
        tellStories()
        guard let paths = store.paths else {
            store.start()
            return
        }
        tellDemoUpdates()
        let state = SessionEngine.loadOnce(paths: paths, links: readsLinks)
        rendered = state
        store.receive(state)
        // With what the demo's sessions told, which publishes the links and the order too.
        sessionUpdatesChanged()
    }

    /// The demo's sessions tell BriefBar what they work on, as if they had, in memory.
    private func tellDemoUpdates() {
        guard services.isDemo else { return }
        services.sessionUpdates.tellDemo(DemoSessionUpdates.reports(now: Date()))
    }

    /// The list again with each option that changes what it shows turned on, unless it's on already: Show Relayed
    /// Questions Once, Nest Sessions Under Their Parents, and both.
    package func extraRenderings() -> [(name: String, view: AnyView)] {
        guard let rendered else { return [] }
        let relayed = settings.showRelayedQuestionsOnce
        let nested = settings.nestSessions
        var options: [(name: String, relayed: Bool, nested: Bool)] = []
        if !relayed { options.append(("sessions-relayed-questions-once", true, nested)) }
        if !nested { options.append(("sessions-nested", relayed, true)) }
        if !relayed, !nested { options.append(("sessions-nested-relayed-questions-once", true, true)) }
        return options.map { option in
            (name: option.name, view: panel(rendering: rendered, relayed: option.relayed, nested: option.nested))
        }
    }

    /// The list from what `--render` read, with these options, and the others as they are.
    private func panel(rendering state: EngineSnapshot, relayed: Bool, nested: Bool) -> AnyView {
        let options = AppSettings(defaults: MemoryDefaults())
        options.keepEndedMinutes = settings.keepEndedMinutes
        options.moveViewedToIdle = settings.moveViewedToIdle
        options.showContextUsage = settings.showContextUsage
        options.showRelayedQuestionsOnce = relayed
        options.nestSessions = nested
        let store = SessionStore(
            settings: options, paths: nil, sentTasks: services.sentTasks,
            isAppInstalled: { [isDemo = services.isDemo] in isDemo || CopilotApp.isInstalled }
        )
        store.receive(state)
        let panel = MenuPanelView()
            .interfaceOptions(from: services)
            .environmentObject(store)
            .environmentObject(options)
            .environmentObject(services)
            .environmentObject(services.loginItem)
            .background(Color(nsColor: .windowBackgroundColor))
        return AnyView(panel)
    }
}
