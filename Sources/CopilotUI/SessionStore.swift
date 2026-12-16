import AppKit
import Combine
import BriefBarCore
import BriefBarUI
import CopilotCore
import Foundation

/// Main-thread view model: turns engine snapshots into the sorted, resolved session list, with the tasks BriefBar sent to
/// the Copilot CLI, which the app doesn't list.
@MainActor
final class SessionStore: ObservableObject {
    @Published private(set) var sessions: [SessionSnapshot] = []
    /// The sessions as each one stands itself, before Nest Sessions Under Their Parents lists a parent that finished with
    /// the sessions it started that still run, as waiting for them: what a Razer Naga's lights show (`NagaLights`).
    @Published private(set) var unnestedSessions: [SessionSnapshot] = []
    @Published private(set) var counts = PhaseCounts()
    /// Reference time for relative labels; ticks every 15 s.
    @Published private(set) var now = Date()
    @Published private(set) var problem: String?
    @Published private(set) var hasLoaded = false
    /// What it lists was read with where each session's work goes, as Pull Request Order needs: till then, after it starts
    /// or begins reading that, which pull requests each session opened can't be told.
    @Published private(set) var hasReadLinks = false
    /// The tasks in `sessions`, by their sessions' IDs: what their rows open, and their menus.
    @Published private(set) var tasks: [String: SentTask] = [:]
    /// The Copilot app is on this Mac. Without it, sessions are the Copilot CLI's, and open in a terminal (`CLISession`).
    @Published private(set) var appInstalled: Bool
    /// The sessions that opened, or work on, a pull request the app recorded, with the sessions that started and coordinate
    /// them, for Pull Request Order (`OrderSessions`): none unless the engine reads where each session's work goes.
    @Published private(set) var orderSessions: [OrderSession] = []

    private let settings: AppSettings
    private let openSession: @MainActor (String) -> Void
    private let openCLISession: @MainActor (String) -> Void
    /// Opens sessions without the app, in a terminal, unless `openCLISession` was given: it stops as this does.
    let cliSessions: CLISession.Opener
    private let isAppInstalled: @MainActor () -> Bool
    /// Where the Copilot app's files are; nil for the demo without made-up data, which reads nothing.
    let paths: CopilotPaths?
    /// The tasks BriefBar sent to the Copilot CLI, as the source that sent them says.
    private let sentTasks: SentTasks?
    private var engine: SessionEngine?
    private var state = EngineSnapshot()
    private var ticker: Timer?
    private var cancellables: Set<AnyCancellable> = []
    /// Show Links or Pull Request Order: the engine reads where each session's work goes too.
    private var readsLinks = false
    /// The pull requests each session told BriefBar it opened, with Updates from Copilot Sessions on (`SessionReports`).
    private var toldOpened: [ItemRef: [ItemRef]] = [:]

    /// - Parameters:
    ///   - openSession: opens a session in the Copilot app.
    ///   - openCLISession: opens one without the app; by default, as `cliSessions` does.
    ///   - isAppInstalled: whether the Copilot app is on this Mac, looked at again every so often.
    init(
        settings: AppSettings, paths: CopilotPaths?, sentTasks: SentTasks? = nil,
        openSession: @escaping @MainActor (String) -> Void = CopilotApp.open,
        openCLISession: (@MainActor (String) -> Void)? = nil,
        isAppInstalled: @escaping @MainActor () -> Bool = { CopilotApp.isInstalled }
    ) {
        self.settings = settings
        self.paths = paths
        self.openSession = openSession
        let cliSessions = CLISession.Opener()
        self.cliSessions = cliSessions
        self.openCLISession = openCLISession ?? { id in
            if let paths { cliSessions.open(id, paths: paths) }
        }
        self.isAppInstalled = isAppInstalled
        self.sentTasks = sentTasks
        appInstalled = isAppInstalled()
    }

    var activeSessions: [SessionSnapshot] { sessions.filter { $0.phase != .idle } }

    func sessions(in phase: DisplayPhase) -> [SessionSnapshot] {
        sessions.filter { $0.phase == phase }
    }

    func start() {
        guard engine == nil, ticker == nil else { return }
        guard let paths else {
            problem = "There's no made-up Copilot data. Run make demo-data, or set \(CopilotPaths.directoryVariable)."
            hasLoaded = true
            hasReadLinks = true
            return
        }
        let engine = SessionEngine(paths: paths) { [weak self] state in
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated { self?.receive(state) }
            }
        }
        self.engine = engine
        engine.setReadsLinks(readsLinks)
        engine.start()

        settings.$keepEndedMinutes.map { _ in () }
            .merge(with: settings.$cleared.map { _ in () },
                   settings.$viewed.map { _ in () },
                   settings.$moveViewedToIdle.map { _ in () },
                   settings.$showRelayedQuestionsOnce.map { _ in () },
                   settings.$nestSessions.map { _ in () })
            .dropFirst(6)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in MainActor.assumeIsolated { self?.recompute() } }
            .store(in: &cancellables)

        // After the change: a @Published value emits before it's set.
        sentTasks?.$tasks.dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in MainActor.assumeIsolated { self?.recompute() } }
            .store(in: &cancellables)

        NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.didActivateApplicationNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refreshAppInstalled()
                    self?.recompute()
                }
            }
            .store(in: &cancellables)

        let ticker = Timer(timeInterval: 15, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshAppInstalled()
                self?.recompute()
            }
        }
        ticker.tolerance = 3
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker
    }

    /// Stops watching, and forgets what it read.
    func stop() {
        engine?.stop()
        engine = nil
        ticker?.invalidate()
        ticker = nil
        cancellables.removeAll()
        state = EngineSnapshot()
        sessions = []
        unnestedSessions = []
        tasks = [:]
        orderSessions = []
        counts = PhaseCounts()
        problem = nil
        hasLoaded = false
        hasReadLinks = false
        // A session still being opened in Terminal opens nothing now.
        cliSessions.stop()
    }

    func refresh() {
        engine?.refresh()
    }

    /// Whether to read where each session's work goes too, for Show Links and Pull Request Order.
    func setReadsLinks(_ reads: Bool) {
        readsLinks = reads
        engine?.setReadsLinks(reads)
    }

    /// The pull requests each session told BriefBar it opened, which go with it for Pull Request Order as the ones the app
    /// records it opened do.
    func setTold(opened: [ItemRef: [ItemRef]]) {
        guard opened != toldOpened else { return }
        toldOpened = opened
        updateOrderSessions()
    }

    private func updateOrderSessions() {
        let orderSessions = OrderSessions.sessions(state.records.map(\.meta), told: toldOpened)
        if orderSessions != self.orderSessions { self.orderSessions = orderSessions }
    }

    /// Opens the session or task: a session in the Copilot app, or without it, in a terminal; a task, what it's for, as a
    /// click does from where it shows (`inWindow`: a page of BriefBar's window), in BriefBar's window or where it lives
    /// (`SentTask.click`). Only the opt-in setting dismisses its recent completion. A session whose question another
    /// session asks you for opens that one, where you answer it.
    func open(_ session: SessionSnapshot, inWindow: Bool = false) {
        markViewedIfEnded(session)
        if let task = tasks[session.id] {
            task.click(inWindow: inWindow)
        } else {
            open(sessionId: session.answerIn?.id ?? session.id)
        }
    }

    /// Shows what a task is for in BriefBar's window, from one of its pages, such as the Overview's brief: false when it's
    /// not a task, or what it's for can't show there.
    func show(_ session: SessionSnapshot) -> Bool {
        guard let task = tasks[session.id], task.canShow() else { return false }
        markViewedIfEnded(session)
        return task.show()
    }

    /// Opens what a task is for the other way, as its menu's item after the one a click does chose it (`SentTask.otherOpening`),
    /// where it lives or in BriefBar's window: as a click does, the opt-in setting dismisses its recent completion.
    func open(_ session: SessionSnapshot, theOtherWay opening: () -> Void) {
        markViewedIfEnded(session)
        opening()
    }

    /// Opens a session itself, even when its question is asked in another session.
    func openItself(_ session: SessionSnapshot) {
        open(sessionId: session.id)
    }

    /// Where opening a session itself opens it, for its tooltip or VoiceOver's hint: in the Copilot app, or, without it,
    /// in Terminal.
    var opensItselfHelp: String {
        appInstalled ? "Opens the session in GitHub Copilot" : "Opens the session in Terminal"
    }

    /// Opens a session in the Copilot app, or without it, in a terminal: looked at again on each click.
    private func open(sessionId id: String) {
        refreshAppInstalled()
        if appInstalled {
            openSession(id)
        } else {
            openCLISession(id)
        }
    }

    /// Opens the session that started this one, which its ↳ tag names: that session itself, even when another session
    /// asks you its question, in the Copilot app or without it, in a terminal.
    func openParent(of session: SessionSnapshot) {
        guard let parent = session.parent else { return }
        if let listed = sessions.first(where: { $0.id == parent.id }) {
            markViewedIfEnded(listed)
        }
        open(sessionId: parent.id)
    }

    /// With Move Viewed Sessions to Idle, opening a finished or stopped session dismisses it.
    private func markViewedIfEnded(_ session: SessionSnapshot) {
        if settings.moveViewedToIdle, session.phase == .done || session.phase == .stopped {
            settings.markViewed([session.id])
            recompute()
        }
    }

    /// The task BriefBar sent that a row shows, rather than a session of the app's.
    func task(for id: String) -> SentTask? {
        tasks[id]
    }

    func clear(_ phase: DisplayPhase) {
        settings.clear(sessions(in: phase).map(\.id))
        recompute()
    }

    func receive(_ state: EngineSnapshot) {
        self.state = state
        hasLoaded = true
        if hasReadLinks != state.readsLinks { hasReadLinks = state.readsLinks }
        updateProblem()
        // Before the sessions, which Pull Request Order reads them with.
        updateOrderSessions()
        recompute()
    }

    /// The engine's problem, unless it's only that there's no app database on a Mac without the app (`CopilotApp`).
    private func updateProblem() {
        let problem = CopilotApp.problem(of: state, isInstalled: { appInstalled })
        guard problem != self.problem else { return }
        self.problem = problem
        if let problem { Log.app.error("\(problem, privacy: .public)") }
    }

    /// Looks again whether the Copilot app is on this Mac, since you may have installed or removed it.
    private func refreshAppInstalled() {
        let installed = isAppInstalled()
        guard installed != appInstalled else { return }
        appInstalled = installed
        if state.databaseMissing { updateProblem() }
    }

    private func recompute() {
        let now = Date()
        let options = ResolverOptions(
            recentWindow: TimeInterval(settings.keepEndedMinutes * 60), moveViewedToIdle: settings.moveViewedToIdle,
            showRelayedQuestionsOnce: settings.showRelayedQuestionsOnce
        )
        var resolved = state.records.map {
            StatusResolver.snapshot(
                for: $0, now: now, options: options, view: state.view,
                clearedAt: settings.cleared[$0.id], viewedAt: settings.viewed[$0.id]
            )
        }

        if settings.moveViewedToIdle, CopilotApp.isFrontmost, let viewed = state.view.viewedSessionId,
           let index = resolved.firstIndex(where: { $0.id == viewed }),
           resolved[index].phase == .done || resolved[index].phase == .stopped {
            settings.markViewed([viewed], at: now)
            resolved[index] = StatusResolver.snapshot(
                for: state.records[index], now: now, options: options, view: state.view,
                clearedAt: settings.cleared[viewed], viewedAt: now
            )
        }
        if options.showRelayedQuestionsOnce {
            resolved = RelayedQuestions.merge(resolved, records: state.records)
        }

        // The tasks BriefBar sent. Once you open one's session in the app, its database lists it, and then it's the app's;
        // without the database, every recent session folder is listed, the tasks' too, and those are the tasks'.
        let sent = sentTasks?.tasks ?? []
        if !state.listedByApp {
            let ids = Set(sent.map(\.id))
            resolved.removeAll { ids.contains($0.id) }
        }
        var shown: [String: SentTask] = [:]
        let listed = Set(resolved.map(\.id))
        for task in sent where !listed.contains(task.id) && shown[task.id] == nil {
            shown[task.id] = task
            resolved.append(Self.snapshot(
                of: task, now: now, options: options, clearedAt: settings.cleared[task.id], viewedAt: settings.viewed[task.id]
            ))
        }

        let sorted = SessionOrdering.sorted(resolved)
        let shownSessions = settings.nestSessions ? SessionNesting.nest(sorted, records: state.records) : sorted
        self.now = now
        // Before the sessions, which Show Links reads them with.
        if shown != tasks { tasks = shown }
        if sorted != unnestedSessions { unnestedSessions = sorted }
        if shownSessions != sessions { sessions = shownSessions }
        let newCounts = PhaseCounts(shownSessions)
        if newCounts != counts { counts = newCounts }
    }

    /// A task BriefBar sent, as the list shows it with the sessions: running while it gets ready and works; once it ends,
    /// highlighted until dismissed or Keep Finished Sessions For passes, as a session is. One you stopped yourself
    /// is idle at once.
    static func snapshot(of task: SentTask, now: Date, options: ResolverOptions, clearedAt: Date?, viewedAt: Date?) -> SessionSnapshot {
        let reason: StatusReason
        switch task.stage {
        case .starting: reason = .starting
        case .working: reason = .working
        case .finished: reason = .finished
        case .failed: reason = .failed
        case .stopped: reason = .interrupted
        }
        let isCleared = clearedAt.map { $0 >= (task.since ?? .distantPast) } == true
        let isViewed = options.moveViewedToIdle && viewedAt.map { $0 >= (task.since ?? .distantPast) } == true
        return StatusResolver.snapshot(
            unlisted: task.id, name: task.name, place: task.place, reason: reason, detail: task.detail, since: task.since,
            now: now, options: options, isSeen: task.stoppedByYou || isCleared || isViewed
        )
    }
}
