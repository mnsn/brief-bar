import AzureDevOpsCore
import BriefBarCore
import BriefBarUI
import Foundation
import NotificationCenterDB

/// Azure DevOps' command-line modes, mainly for checking what its list would show.
package enum AzureDevOpsCommandLine: SourceCommandLine {
    package static let source = SourceID.azureDevOps
    package static var descriptionVersion: Int { AzureDevOpsSource.descriptionVersion }
    package static let flags = ["--orgs", "--chats", "--sprint", "--teams", "--pipelines", WaitCLI.flag, PushGuardCLI.flag]
    package static let usage = """
        Azure DevOps:
          --orgs             List your organizations, and the ones where you have pull requests
          --chats            List the pull request links in every app's notifications in Notification
                             Center, and the pull requests they name by their page's title: run it from
                             Terminal, which needs Full Disk Access. Started as an app, BriefBar refuses it
          --sprint           Print your team's current sprint: its stories and bugs, with their tasks
            --team <name>    …of this team instead of the app's choice
            --mine           …only your stories and tasks
          --teams            List your teams, and which have a sprint going on today
          --pipelines        Print the pipelines pinned in the app: their latest runs and stages
            --search <text> --project <name>   Find pipelines to pin by name or number instead
              --status       …and show how the first five are doing
          --wait <pull request>   For agents: wait on one of your pull requests, by its link, or its
                             number with --org, reading it every minute, until its next build passes or
                             fails, comments wait on you, it has merge conflicts or it closes. Then print
                             what to do, as the pull_request_prompt tool does. Exits with 0 when the build
                             passed, 1 when it can't read it, 2 on wrong usage, 3 at the timeout, 4 when a
                             build failed, 5 for comments, 6 for conflicts, 7 once it's completed or
                             abandoned. Only while agents and Azure DevOps are on in the app
            --timeout <minutes>   …for at most this long, from 1 to 120 (90 by default)
          --push-guard <pull request>   For BriefBar's own Push & Reply tasks, whose Copilot CLI runs it
                             before each shell command, with the command on its standard input: it
                             denies a push other than the one the task's prompt names, and one it can't
                             check. Not for you to run
          --org <name>       Read this organization instead of the app's choice (repeatable)
          It signs in with the Azure CLI (az login) and only reads: every request is a GET. Set
          BRIEFBAR_AZ to the path of az to use another one. --dump, --json and --watch leave out pull
          requests sent in chats, which only the app keeps, in memory: --chats lists them.
        """

    struct Options {
        var demo = false
        var organizations: [String] = []
        var team: String?
        var mine = false
        var search: String?
        var project: String?
        var status = false

        init(_ options: CommandLineOptions) {
            demo = options.demo
            let arguments = options.arguments
            mine = arguments.contains("--mine")
            status = arguments.contains("--status")
            var index = 0
            while index < arguments.count {
                let value = index + 1 < arguments.count ? arguments[index + 1] : nil
                switch (arguments[index], value) {
                case ("--org", let value?):
                    organizations.append(value)
                    index += 1
                case ("--team", let value?):
                    team = value
                    index += 1
                case ("--search", let value?):
                    search = value
                    index += 1
                case ("--project", let value?):
                    project = value
                    index += 1
                default:
                    break
                }
                index += 1
            }
        }
    }

    package static func run(_ options: CommandLineOptions) -> Int32? {
        // The demo never uses the Azure CLI, your settings, Azure DevOps or Notification Center.
        if options.arguments.contains(PushGuardCLI.flag) {
            return PushGuardCLI.run(options)
        }
        if options.arguments.contains(WaitCLI.flag) {
            return WaitCLI.run(options)
        }
        if options.arguments.contains("--orgs") {
            return options.demo ? listDemoOrganizations() : listOrganizations()
        }
        if options.arguments.contains("--chats") {
            return options.demo ? listDemoChatLinks() : listChatLinks()
        }
        let work = Options(options)
        if options.arguments.contains("--sprint") {
            return WorkCLI.sprint(work)
        }
        if options.arguments.contains("--teams") {
            return WorkCLI.teams(work)
        }
        if options.arguments.contains("--pipelines") {
            return work.search != nil ? WorkCLI.searchPipelines(work) : WorkCLI.pipelines(work)
        }
        return nil
    }

    package static func dump(_ options: CommandLineOptions) -> Int32 {
        let loaded = load(Options(options))
        printTable(loaded)
        return loaded.items.isEmpty && loaded.problem != nil ? 1 : 0
    }

    private struct Output: Encodable {
        var organizations: [String]
        var counts: GroupCounts
        /// By section, the counts by state that a menu-bar item can add up across sources.
        var states: [String: StateCounts]
        var items: [PRSnapshot]
        var problem: String?
    }

    package static func json(_ options: CommandLineOptions) -> [String: Any]? {
        let loaded = load(Options(options))
        let counts = GroupCounts(loaded.items)
        // To Review needs you only while the app shows it in the menu bar. The demo never reads your settings.
        let showToReview = !options.demo && appDefaults?.bool(forKey: SettingsKey.showToReview) == true
        return jsonObject(Output(
            organizations: loaded.organizations, counts: counts,
            states: [SectionID.azureDevOpsPullRequests.rawValue: counts.states(showToReview: showToReview)],
            items: loaded.items, problem: loaded.problem
        ))
    }

    package static func watch(_ options: CommandLineOptions) -> Bool {
        let options = Options(options)
        if options.demo {
            watchDemo()
            return false
        }
        startWatching(options)
        return true
    }

    // MARK: Loading

    struct Loaded {
        var organizations: [String]
        var items: [PRSnapshot]
        var problem: String?
    }

    /// The installed app's settings (read-only), so the output matches its list.
    static var appDefaults: UserDefaults? { AppSettings.appDefaults }

    /// The organizations to read: `--org`, or the app's.
    static func organizations(_ options: Options) -> [String] {
        options.organizations.isEmpty ? appDefaults?.stringArray(forKey: SettingsKey.organizations) ?? [] : options.organizations
    }

    static func classifierOptions(_ defaults: UserDefaults? = appDefaults) -> ClassifierOptions {
        let idleDays = defaults?.object(forKey: SettingsKey.idleDays) as? Int ?? 14
        let keepDoneHours = defaults?.object(forKey: SettingsKey.keepDoneHours) as? Int ?? 24
        return ClassifierOptions(
            inactiveAfter: idleDays > 0 ? TimeInterval(idleDays) * 86_400 : nil,
            keepDoneFor: TimeInterval(keepDoneHours > 0 ? keepDoneHours : 24) * 3_600
        )
    }

    /// What the app's accounts have seen.
    static func seenBook(_ defaults: UserDefaults? = appDefaults) -> SeenBook {
        let decoder = JSONDecoder()
        return SeenBook(
            current: defaults?.data(forKey: SettingsKey.seen).flatMap { try? decoder.decode(SeenState.self, from: $0) }
                ?? SeenState.firstRun(),
            others: defaults?.data(forKey: SettingsKey.otherSeen).flatMap { try? decoder.decode([String: SeenState].self, from: $0) }
                ?? [:]
        )
    }

    /// The Azure CLI's tokens, asked for in the directory the app last read with, as the app asks for them: so what's read
    /// is its account's.
    static func tokens(
        _ defaults: UserDefaults? = appDefaults, runner: any ProcessRunning = ProcessRunner(), locator: AzureCLILocator = AzureCLILocator()
    ) -> AzureCLITokenProvider {
        AzureCLITokenProvider(
            homeTenant: defaults?.string(forKey: SettingsKey.accountDirectory)
                ?? seenBook(defaults).current.account.flatMap(AccessToken.tenant(ofAccount:)),
            homeAccountTenant: defaults?.string(forKey: SettingsKey.accountOrigin), locator: locator, runner: runner
        )
    }

    /// A problem, as the command line says it: with what to run when signing in fixes it, since there's no Sign In
    /// button. Only this says a directory's ID, which signing in to it needs.
    static func text(of problem: PulseProblem) -> String {
        problem.signInCommand.map { "\(problem.message) Run \($0)." } ?? problem.message
    }

    /// What went wrong, as the command line says it: for an organization in a directory the Azure CLI isn't signed in
    /// to, which one, and what to run; when signed out, what to run, in your directory when it's that one that wants you
    /// to sign in again.
    static func describe(_ error: Error) -> String {
        guard let error = error as? ADOError else { return error.localizedDescription }
        if case .otherDirectory = error { return text(of: PulseProblem.from(error)) }
        if case .auth(.signedOut) = error, let command = PulseProblem.from(error).signInCommand {
            return "You're signed out of the Azure CLI. Run \(command)."
        }
        return error.description
    }

    /// Without pull requests sent in chats: only the app finds those, and keeps them in memory. With the ones you watch, and
    /// without what you marked as read in the app.
    static func resolve(_ snapshot: PulseSnapshot, seen: SeenState, options: ClassifierOptions, now: Date = Date()) -> [PRSnapshot] {
        PROrdering.sorted(snapshot.records.compactMap { record in
            PRClassifier.snapshot(
                for: record, seenCutoff: seen.cutoff(for: record.id), dismissedCutoff: seen.dismissedCutoff(for: record.id),
                read: seen.readThreads(of: record.id), now: now, options: options
            )
        })
    }

    private static func load(_ options: Options) -> Loaded {
        if options.demo {
            let now = Date()
            let snapshot = DemoData.snapshot(now: now)
            return Loaded(organizations: snapshot.organizations,
                          items: resolve(snapshot, seen: DemoData.seenState(now: now), options: ClassifierOptions(), now: now))
        }
        let client = ADOClient(tokens: AzureDevOpsCommandLine.tokens())
        var organizations = options.organizations
        if organizations.isEmpty {
            organizations = appDefaults?.stringArray(forKey: SettingsKey.organizations) ?? []
        }
        if organizations.isEmpty {
            FileHandle.standardError.write(Data("No organizations chosen in the app yet: looking for yours…\n".utf8))
            let found: Result<OrganizationDiscovery.Found, ADOError> = wait {
                do {
                    return .success(try await OrganizationDiscovery.discover(client: client))
                } catch {
                    return .failure((error as? ADOError) ?? .network(error.localizedDescription))
                }
            }
            switch found {
            case .success(let found): organizations = found.withPullRequests
            case .failure(let error):
                return Loaded(organizations: [], items: [], problem: "Couldn't find your organizations: \(describe(error))")
            }
        }
        let configuration = PulseEngine.Configuration(
            organizations: organizations, keepDoneFor: classifierOptions().keepDoneFor,
            followMerges: appDefaults?.object(forKey: SettingsKey.followMerges) as? Bool ?? true
        )
        // The pull requests you watch, as the app keeps them.
        let watched = Set((appDefaults?.data(forKey: SettingsKey.watchedPullRequests)
            .flatMap { try? JSONDecoder().decode([PullRequestLink].self, from: $0) } ?? []).map(\.key))
        var snapshot = wait { await PulseEngine.loadOnce(client: client, configuration: configuration, linked: watched) }
        snapshot.records = snapshot.records.map { watched.contains($0.id) ? $0.watched() : $0 }
        return Loaded(
            organizations: organizations,
            items: resolve(snapshot, seen: seenBook().state(for: snapshot.account), options: classifierOptions()),
            problem: snapshot.problem.map(text(of:))
        )
    }

    // MARK: Output

    private static func printTable(_ loaded: Loaded) {
        if let problem = loaded.problem { print("! \(problem)") }
        let now = Date()
        let counts = GroupCounts(loaded.items)
        print(PRGroup.allCases.map { "\($0.countLabel(counts[$0])) \(counts[$0])" }.joined(separator: " · "))
        print(row("GROUP", "STATUS", "SINCE", "PULL REQUEST", "DETAIL"))
        for item in loaded.items {
            print(row(
                item.group.rawValue, item.headline, Elapsed.short(since: item.since, now: now),
                "!\(item.key.number) \(item.title) [\(item.repository)]", item.detail ?? ""
            ))
        }
    }

    private static func row(_ group: String, _ status: String, _ since: String, _ title: String, _ detail: String) -> String {
        [pad(group, 9), pad(status, 30), pad(since, 7), pad(title, 50), String(detail.prefix(70))].joined(separator: " ")
    }

    static func pad(_ text: String, _ width: Int) -> String {
        let clipped = text.count > width ? String(text.prefix(width - 1)) + "…" : text
        return clipped.padding(toLength: width, withPad: " ", startingAt: 0)
    }

    private static func listOrganizations() -> Int32 {
        let client = ADOClient(tokens: AzureDevOpsCommandLine.tokens())
        let result: Result<([String], OrganizationDiscovery.Probe), ADOError> = wait {
            do {
                let all = try await OrganizationDiscovery.memberships(client: client)
                return .success((all, await OrganizationDiscovery.probe(all, client: client)))
            } catch {
                return .failure((error as? ADOError) ?? .network(error.localizedDescription))
            }
        }
        switch result {
        case .success(let (all, probe)):
            let watched = Set(appDefaults?.stringArray(forKey: SettingsKey.organizations) ?? [])
            print("\(all.count) organizations; \(probe.withPullRequests.count) with pull requests (*); watched by the app (+)")
            for name in all {
                let mark = probe.withPullRequests.contains(name) ? "*" : probe.failures[name] != nil ? "?" : " "
                print("\(mark)\(watched.contains(name) ? "+" : " ") \(name)")
            }
            if let failure = probe.failures.min(by: { $0.key < $1.key }) {
                FileHandle.standardError.write(Data("Couldn't check \(probe.failures.count) (?), such as \(failure.key): \(failure.value.description)\n".utf8))
                return 1
            }
            return 0
        case .failure(let error):
            FileHandle.standardError.write(Data("\(describe(error))\n".utf8))
            return 1
        }
    }

    /// What `--chats` finds: every pull request link in the stored notifications, and every pull request they name only by
    /// its page's title, with who sent it where. It doesn't ask a model whether those messages ask you to review them.
    private static func listChatLinks() -> Int32 {
        let database = ChatLinkDatabase.url()
        switch DatabaseAccess.check(database) {
        case .denied:
            FileHandle.standardError.write(Data("""
                Can't read Notification Center's database: give Terminal Full Disk Access in System Settings › \
                Privacy & Security › Full Disk Access, then quit and reopen Terminal and run this again.

                """.utf8))
            return 1
        case .missing:
            FileHandle.standardError.write(Data("There's no Notification Center database at \(database.path).\n".utf8))
            return 1
        case .granted:
            break
        }
        let records: [StoredRecord]
        do {
            records = try NotificationDatabase.loadEveryApp(at: database).records
        } catch {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            return 1
        }
        let found = ChatLinkScanner.read(records)
        let apps = Set(records.map(\.bundleIdentifier)).count
        print("\(records.count) notifications from \(apps) apps; \(found.links.count) links to pull requests, "
              + "\(found.mentions.count) named by their title")
        let organization = PullRequestMention.organization(among: appDefaults?.stringArray(forKey: SettingsKey.organizations) ?? [])
        printChatLinks(found.links, byTitle: found.mentions, in: organization)
        return 0
    }

    /// The made-up links in the demo, without reading Notification Center.
    private static func listDemoChatLinks() -> Int32 {
        let links = DemoData.records(now: Date()).flatMap(\.chatLinks)
        print("Made-up notifications; \(links.count) links to pull requests")
        printChatLinks(links)
        return 0
    }

    /// A title doesn't say its organization: those it names are in the one the app watches, `?` unless it watches just one.
    private static func printChatLinks(_ links: [ChatLink], byTitle mentions: [PullRequestMention] = [], in organization: String? = nil) {
        let now = Date()
        let rows = links.map { ($0, "") } + mentions.map { ($0.link(in: organization ?? "?"), " (by title)") }
        for (link, how) in rows.sorted(by: { $0.0.sentAt > $1.0.sentAt }) {
            print([pad(Elapsed.short(since: link.sentAt, now: now), 7), pad(link.appName, 10), pad(link.sender ?? "", 28),
                   "\(link.key)\(how)  \(link.messageURL == nil ? "" : "(message link)")"].joined(separator: " "))
        }
    }

    private static func listDemoOrganizations() -> Int32 {
        print("1 organization; 1 with pull requests (*); watched by the app (+)")
        print("*+ \(DemoData.organization)")
        return 0
    }

    /// The made-up pull requests, then the demo's one change a second later, as `--watch` prints them.
    private static func watchDemo() {
        setvbuf(stdout, nil, _IOLBF, 0)
        print("Watching \(DemoData.organization), made-up pull requests")
        let now = Date()
        let printer = WatchPrinter(seen: SeenBook(current: DemoData.seenState(now: now)), options: ClassifierOptions())
        let snapshot = DemoData.snapshot(now: now)
        printer.print(snapshot)
        Thread.sleep(forTimeInterval: 1)
        printer.print(DemoData.update(snapshot, at: Date()))
        print("That's all the demo does.")
    }

    /// What `--watch` keeps running.
    nonisolated(unsafe) private static var watching: [Any] = []

    private static func startWatching(_ options: Options) {
        let organizations = options.organizations.isEmpty
            ? appDefaults?.stringArray(forKey: SettingsKey.organizations) ?? []
            : options.organizations
        let printer = WatchPrinter(seen: seenBook(), options: classifierOptions())
        let queue = DispatchQueue(label: "BriefBar.AzureDevOps.watch")
        let engine = PulseEngine(
            client: ADOClient(tokens: AzureDevOpsCommandLine.tokens()), configuration: PulseEngine.Configuration(organizations: organizations)
        ) { snapshot in queue.async { printer.print(snapshot) } }
        setvbuf(stdout, nil, _IOLBF, 0)
        print("Watching \(organizations.joined(separator: ", ")), refreshing every minute — Ctrl-C to stop")
        Task { await engine.start() }
        watching = [engine, printer]
    }
}

/// Prints only the pull requests whose status changed. Confined to the watch queue.
private final class WatchPrinter: @unchecked Sendable {
    private var seen: SeenBook
    private let options: ClassifierOptions
    private var problem: String?
    private var previous: [String: PRSnapshot] = [:]
    private let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    init(seen: SeenBook, options: ClassifierOptions) {
        self.seen = seen
        self.options = options
    }

    func print(_ snapshot: PulseSnapshot) {
        guard !snapshot.isRefreshing else { return }
        let now = Date()
        let message = snapshot.problem.map(AzureDevOpsCommandLine.text(of:))
        if message != problem {
            problem = message
            if let message { Swift.print("\(formatter.string(from: now))  ! \(message)") }
        }
        // Once, so an account's first run starts when it was first seen.
        if let account = snapshot.account { seen.signIn(account, now: now) }
        for item in AzureDevOpsCommandLine.resolve(snapshot, seen: seen.current, options: options, now: now) {
            let old = previous[item.id]
            previous[item.id] = item
            guard old == nil || old?.group != item.group || old?.headline != item.headline || old?.detail != item.detail else { continue }
            if old == nil, item.group == .idle { continue }
            let detail = item.detail.map { " — \($0.prefix(90))" } ?? ""
            Swift.print("\(formatter.string(from: now))  \(item.group.rawValue.padding(toLength: 9, withPad: " ", startingAt: 0)) "
                + "\(item.headline): !\(item.key.number) \(item.title)\(detail)")
        }
    }
}
