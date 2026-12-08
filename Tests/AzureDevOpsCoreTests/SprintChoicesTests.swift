import Foundation
import Testing
@testable import AzureDevOpsCore

/// What the Sprint page shows besides the sprint going on: the team's sprints in order, its title's menu around the one going
/// on, your open work in every sprint, and what the engine reads for them, only while a window's page wants it.
@Suite struct SprintChoicesTests {
    /// One of the fixtures' team's sprints, two weeks from its first day, `yyyy-MM-dd`, as Azure DevOps lists it.
    private static func iteration(_ number: Int, start: String?, finish: String? = nil, timeFrame: String = "past") -> [String: Any] {
        var json = WorkFixture.iteration(
            "i\(number)", name: "Sprint \(number)", start: start.map { "\($0)T00:00:00Z" }, finish: finish.map { "\($0)T00:00:00Z" }
        )
        var attributes = json["attributes"] as? [String: Any] ?? [:]
        attributes["timeFrame"] = timeFrame
        json["attributes"] = attributes
        return json
    }

    private static func list(_ iterations: [[String: Any]]) throws -> TeamSprintList {
        TeamSprintList(try iterations.map { try Fixture.decode(ADOIteration.self, $0) }, readAt: t(0))
    }

    /// Around the reference time, October 18, 2026: Sprint 7 goes on, October 12 to 25.
    private static var sprints: [[String: Any]] { [
        iteration(9, start: "2026-11-09", finish: "2026-11-22", timeFrame: "future"),
        iteration(5, start: "2026-09-14", finish: "2026-09-27"),
        WorkFixture.iteration(),
        iteration(6, start: "2026-09-28", finish: "2026-10-11"),
        iteration(8, start: "2026-10-26", finish: "2026-11-08", timeFrame: "future"),
        iteration(10, start: nil, timeFrame: "future"),
        iteration(2, start: nil, timeFrame: "past"),
    ] }

    // MARK: The team's sprints

    /// By their first days, whatever order Azure DevOps lists them in; those without dates where it says they are.
    @Test func ordersTheTeamsSprintsByTheirDays() throws {
        let list = try Self.list(Self.sprints)
        #expect(list.sprints.map(\.name) == ["Sprint 2", "Sprint 5", "Sprint 6", "Sprint 7", "Sprint 8", "Sprint 9", "Sprint 10"])
        let seven = try #require(list.sprint(at: "SHOP\\sprint 7"))
        #expect(list.before(seven, now: t(0), calendar: WorkFixture.utc)?.name == "Sprint 6")
        #expect(list.after(seven, now: t(0), calendar: WorkFixture.utc)?.name == "Sprint 8")
        #expect(list.before(list.sprints[0], now: t(0), calendar: WorkFixture.utc) == nil)
        #expect(list.after(list.sprints[6], now: t(0), calendar: WorkFixture.utc) == nil)
        // One it doesn't have goes nowhere.
        let other = Sprint(id: "x", name: "Sprint 3", path: "Other\\Sprint 3", start: nil, finish: nil)
        #expect(list.before(other, now: t(0), calendar: WorkFixture.utc) == nil && list.after(other, now: t(0), calendar: WorkFixture.utc) == nil)

        // With none going on, from today: the last that started, and the first to come.
        let between = try Self.list(Self.sprints.filter { ($0["name"] as? String) != "Sprint 7" })
        #expect(between.before(nil, now: t(0), calendar: WorkFixture.utc)?.name == "Sprint 6")
        #expect(between.after(nil, now: t(0), calendar: WorkFixture.utc)?.name == "Sprint 8")
        // After the last with dates, the first without.
        #expect(between.after(nil, now: t(40 * day), calendar: WorkFixture.utc)?.name == "Sprint 10")
    }

    /// The menu, the latest at the top: the few to come, the one going on, the few before it, then the rest, for Earlier
    /// Sprints; with none going on, around today.
    @Test func theMenuListsTheSprintsAroundTheOneGoingOn() throws {
        let list = try Self.list(Self.sprints)
        let seven = try #require(list.sprint(at: "Shop\\Sprint 7"))
        let sections = list.sections(around: seven, now: t(0), calendar: WorkFixture.utc, upcoming: 2, recent: 2)
        #expect(sections.upcoming.map(\.name) == ["Sprint 9", "Sprint 8"])
        #expect(sections.current?.name == "Sprint 7")
        #expect(sections.recent.map(\.name) == ["Sprint 6", "Sprint 5"])
        #expect(sections.earlier.map(\.name) == ["Sprint 2"])

        let between = try Self.list(Self.sprints.filter { ($0["name"] as? String) != "Sprint 7" })
        let around = between.sections(around: nil, now: t(0), calendar: WorkFixture.utc, upcoming: 3, recent: 4)
        #expect(around.upcoming.map(\.name) == ["Sprint 10", "Sprint 9", "Sprint 8"])
        #expect(around.current == nil)
        #expect(around.recent.map(\.name) == ["Sprint 6", "Sprint 5", "Sprint 2"])
        #expect(around.earlier.isEmpty)
    }

    /// A team whose sprints have no dates, with none going on: those Azure DevOps says the team is past before, the rest to
    /// come, for ‹ ›, and in the menu.
    @Test func sprintsWithoutDatesComeWhereAzureDevOpsSaysTheTeamIs() throws {
        let list = try Self.list([
            Self.iteration(5, start: nil, timeFrame: "future"), Self.iteration(3, start: nil),
            Self.iteration(6, start: nil, timeFrame: "future"), Self.iteration(4, start: nil),
        ])
        #expect(list.sprints.map(\.name) == ["Sprint 3", "Sprint 4", "Sprint 5", "Sprint 6"])
        #expect(list.before(nil, now: t(0), calendar: WorkFixture.utc)?.name == "Sprint 4")
        #expect(list.after(nil, now: t(0), calendar: WorkFixture.utc)?.name == "Sprint 5")
        let sections = list.sections(around: nil, now: t(0), calendar: WorkFixture.utc)
        #expect(sections.upcoming.map(\.name) == ["Sprint 6", "Sprint 5"])
        #expect(sections.current == nil)
        #expect(sections.recent.map(\.name) == ["Sprint 4", "Sprint 3"])
    }

    @Test func saysWhereASprintIsInTime() throws {
        let list = try Self.list(Self.sprints)
        let timings = list.sprints.map { $0.timing(now: t(0), calendar: WorkFixture.utc) }
        #expect(timings == [nil, .ended, .ended, .current, .upcoming, .upcoming, nil])
        #expect(list.sprints[4].daysUntilStart(now: t(0), calendar: WorkFixture.utc) == 8)
        #expect(list.sprints[3].daysUntilStart(now: t(0), calendar: WorkFixture.utc) == nil)
    }

    // MARK: All My Open Work

    private static func item(
        _ id: Int, _ type: String = "Task", state: String = "New", who: Person? = People.me, parent: Int? = nil, rank: Double,
        in iteration: String? = nil, hours: Double? = nil
    ) -> WorkItem {
        WorkItem(
            id: id, organization: Fixture.org, project: "Shop", type: type, title: "Work item \(id)", state: state,
            category: WorkItem.Category(category: nil, state: state), assignedTo: who, parentId: parent, remainingWork: hours,
            rank: rank, iteration: iteration
        )
    }

    /// Sprint 7, going on: a story of Sam's with a task of yours and one of Sam's; one with a task of yours whose others are
    /// closed, one of them in Sprint 6; a task of yours under no story; and a story of yours without tasks.
    private static func board() throws -> SprintBoard {
        let items = [
            item(1, "User Story", state: "Active", who: People.sam, rank: 1),
            item(2, state: "Active", parent: 1, rank: 1, hours: 3),
            item(3, who: People.sam, parent: 1, rank: 2),
            item(4, "User Story", state: "Active", who: People.sam, rank: 2),
            item(5, parent: 4, rank: 1, hours: 2),
            item(6, state: "Closed", who: People.sam, parent: 4, rank: 2),
            item(8, state: "Active", rank: 9),
            item(9, "User Story", rank: 3),
        ]
        typealias Relation = ADOIterationWorkItems.Relation
        var relations: [Relation] = []
        for item in items {
            if let parent = item.parentId {
                relations.append(Relation(rel: "System.LinkTypes.Hierarchy-Forward", source: .init(id: parent), target: .init(id: item.id)))
            } else {
                relations.append(Relation(rel: nil, source: nil, target: .init(id: item.id)))
            }
        }
        let sprint = Sprint(try Fixture.decode(ADOIteration.self, WorkFixture.iteration()))
        return SprintBoard.build(
            team: WorkFixture.team, sprint: sprint, me: People.me.id, relations: relations, items: items, taskTypes: ["Task"]
        )
    }

    /// Your work by where it is: the sprint going on, those over, the latest first, those to come, then no sprint; each story's
    /// or bug's card with your tasks under it, a card for a bug or story of yours, the tasks under no story known last.
    @Test func sortsYourOpenWorkBySprint() throws {
        let board = try Self.board()
        let found = [
            Self.item(10, state: "Active", parent: 1, rank: 4, in: "Shop\\Sprint 5"),
            Self.item(11, "Bug", rank: 5, in: "Shop"),
            Self.item(12, parent: 13, rank: 6, in: "Shop\\Sprint 8"),
            Self.item(16, parent: 99, rank: 7, in: "Shop\\Sprint 6"),
        ]
        let outside = OutsideWork(items: found, sprintPath: board.sprint.path, readAt: t(0))
        let stories = StoryTasks(
            stories: [WorkItemKey(Fixture.org, 13): Self.item(13, "User Story", state: "Active", who: People.sam, rank: 3)],
            tasks: [
                WorkItemKey(Fixture.org, 4): [Self.item(5, parent: 4, rank: 1), Self.item(6, state: "Closed", who: People.sam, parent: 4, rank: 2),
                                              Self.item(7, state: "Closed", who: People.priya, parent: 4, rank: 3, in: "Shop\\Sprint 6")],
                WorkItemKey(Fixture.org, 13): [Self.item(12, parent: 13, rank: 1), Self.item(14, state: "Active", who: People.sam, parent: 13, rank: 2)],
            ],
            readAt: t(0)
        )
        let work = AllMyWork.make(
            board: board, outside: outside, stories: stories, sprints: try Self.list(Self.sprints), now: t(0), calendar: WorkFixture.utc
        )
        #expect(work.groups.map(\.name) == ["Sprint 7", "Sprint 6", "Sprint 5", "Sprint 8", OutsideWork.noSprint])
        #expect(work.groups.map(\.place) == [.current, .ended, .ended, .upcoming, .none])
        #expect(work.groups.map(\.count) == [4, 1, 1, 1, 1])
        #expect(work.groups[1].sprint?.name == "Sprint 6" && work.groups[1].sprint?.start != nil)

        let current = work.groups[0].rows
        #expect(current.map { $0.parent?.id } == [1, 4, 9, nil])
        // Sam's open task isn't shown: only yours.
        #expect(current[0].tasks.map(\.id) == [2])
        // Yours is all that's left of User Story 4: its closed tasks show too, wherever they are.
        #expect(current[1].tasks.map(\.id) == [5, 6, 7])
        #expect(current[2].tasks.isEmpty)
        #expect(current[3].tasks.map(\.id) == [8])
        // Under the board's story, from another sprint; under no story known; under a story read for it.
        #expect(work.groups[2].rows.map { $0.parent?.id } == [1])
        #expect(work.groups[2].rows[0].tasks.map(\.id) == [10])
        #expect(work.groups[1].rows.map { $0.parent?.id } == [nil])
        #expect(work.groups[3].rows.map { $0.parent?.id } == [13])
        #expect(work.groups[3].rows[0].tasks.map(\.id) == [12])
        #expect(work.groups[4].rows.map { $0.parent?.id } == [11])

        #expect(work.items.map(\.id).sorted() == [2, 5, 8, 9, 10, 11, 12, 16])
        #expect(work.count(in: .inProgress) == 3 && work.count(in: .toDo) == 5)
        #expect(work.remainingWork == 5)
        #expect(work.leftBehind == 2)
    }

    /// Without the stories read, the board's tasks say what's left of a story in the sprint; without the team's sprints, an
    /// iteration's name says whether it comes before the sprint going on or after it; without a sprint going on, yours
    /// outside it are all there is.
    @Test func sortsYourOpenWorkWithWhatsKnown() throws {
        let board = try Self.board()
        let outside = OutsideWork(items: [
            Self.item(10, rank: 4, in: "Shop\\Sprint 5"), Self.item(12, rank: 5, in: "Shop\\Sprint 8"),
        ], sprintPath: board.sprint.path, readAt: t(0))
        let work = AllMyWork.make(board: board, outside: outside, stories: nil, sprints: nil, now: t(0), calendar: WorkFixture.utc)
        #expect(work.groups.map(\.name) == ["Sprint 7", "Sprint 5", "Sprint 8"])
        #expect(work.groups.map(\.place) == [.current, .ended, .upcoming])
        // Task 6, the other of User Story 4's in the sprint, is closed.
        #expect(work.groups[0].rows[1].tasks.map(\.id) == [5, 6])

        let alone = AllMyWork.make(board: nil, outside: outside, stories: nil, sprints: nil, now: t(0), calendar: WorkFixture.utc)
        #expect(alone.groups.map(\.place) == [.other, .other])
        #expect(alone.groups.map(\.name) == ["Sprint 8", "Sprint 5"])
        #expect(AllMyWork.make(board: nil, outside: nil, stories: nil, sprints: nil, now: t(0)).groups.isEmpty)
    }

    /// The demo's: Sprint 42's, what's left in Sprint 41 and Sprint 39, then what's in no sprint, with User Story 5180's closed
    /// tasks, as the rest of it is yours.
    @Test func theDemosOpenWorkIsInFourPlaces() {
        let work = AllMyWork.make(
            board: DemoData.sprintBoard(), outside: DemoData.outsideWork(), stories: DemoData.storyTasks(), sprints: DemoData.teamSprints(),
            now: Date()
        )
        #expect(work.groups.map(\.name) == ["Sprint 42", "Sprint 41", "Sprint 39", OutsideWork.noSprint])
        #expect(work.groups[0].rows.map { $0.parent?.id } == [5101, 5110, nil])
        #expect(work.groups[1].rows.map { $0.parent?.id } == [5101, 5180])
        #expect(work.groups[1].rows[1].tasks.map(\.id) == [5181, 5182, 5184, 5185])
        #expect(work.groups[3].rows.map { $0.parent?.id } == [5180, nil])
        #expect(work.leftBehind == 4)
    }

    /// Only what's open is your open work: one of yours outside the sprint that BriefBar closed, which your work outside it keeps
    /// until it's read again, isn't, as a task of the sprint's that's closed isn't; and a story that was removed is no card, as
    /// the sprint's board has none, your open tasks under it going with those under no story known.
    @Test func leavesOutWhatsClosedAndStoriesThatWereRemoved() {
        let removed = Self.item(30, "User Story", state: "Removed", who: People.sam, rank: 1)
        var outside = OutsideWork(items: [
            Self.item(10, state: "Active", rank: 4, in: "Shop\\Sprint 5"), Self.item(31, parent: 30, rank: 5, in: "Shop\\Sprint 5"),
        ], sprintPath: "Shop\\Sprint 7", readAt: t(0))
        var closed = outside.items[0]
        closed.state = "Closed"
        closed.category = .completed
        outside = outside.changingState(closed)
        #expect(outside.items.count == 2)
        let stories = StoryTasks(
            stories: [removed.key: removed], tasks: [removed.key: [Self.item(31, parent: 30, rank: 1)]], readAt: t(0)
        )
        let work = AllMyWork.make(board: nil, outside: outside, stories: stories, sprints: nil, now: t(0), calendar: WorkFixture.utc)
        #expect(work.items.map(\.id) == [31])
        #expect(work.groups.map(\.count) == [1])
        #expect(work.groups.first?.rows.map { $0.parent?.id } == [nil])
        #expect(work.groups.first?.rows.first?.tasks.map(\.id) == [31])
    }

    /// What was read of a story's tasks and the sprint's board's of them, the newest copy of each: a read of the stories that
    /// failed keeps what it read before, while the board, read since, has Sam's task reopened, so yours aren't all that's left
    /// of the story; and the other way round, the stories read after the board found it closed.
    @Test func aStorysTasksAreTheNewestOfWhatWasReadAndTheBoards() throws {
        let story = WorkItemKey(Fixture.org, 4)
        func task(_ state: String, changed: TimeInterval) -> WorkItem {
            var task = Self.item(6, state: state, who: People.sam, parent: 4, rank: 2)
            task.changedAt = t(changed)
            return task
        }
        func cards(board: SprintBoard, read: WorkItem) -> [Int] {
            let stories = StoryTasks(
                tasks: [story: [Self.item(5, parent: 4, rank: 1), read]], readAt: t(-3 * day), problem: "Azure DevOps answered with HTTP 500."
            )
            let outside = OutsideWork(items: [], sprintPath: board.sprint.path, readAt: t(0))
            let work = AllMyWork.make(board: board, outside: outside, stories: stories, sprints: nil, now: t(0), calendar: WorkFixture.utc)
            return work.groups.first?.rows.first { $0.parent?.key == story }?.tasks.map(\.id) ?? []
        }
        let reopened = try Self.board().changingState(task("Active", changed: 0))
        #expect(cards(board: reopened, read: task("Closed", changed: -3 * day)) == [5])
        let open = try Self.board().changingState(task("Active", changed: -day))
        #expect(cards(board: open, read: task("Closed", changed: 0)) == [5, 6])
    }

    // MARK: Reading

    private func engine(_ server: StubServer) -> SprintEngine {
        SprintEngine(
            client: server.client(), configuration: SprintEngine.Configuration(organizations: [Fixture.org], team: WorkFixture.team),
            now: { t(0) }, calendar: WorkFixture.utc
        ) { _ in }
    }

    /// Serves Sprint 7, going on, with User Story 1 and your Task 2 under it; Sprint 6, over, with User Story 20 and your
    /// Task 21 under it; the team's sprints; your work, Task 2 and Task 21; and the stories with their links.
    private func serve(_ server: StubServer) {
        WorkFixture.serve(
            server,
            relations: ["i1": WorkFixture.relations([1], children: [(1, 2)]), "i6": WorkFixture.relations([20], children: [(20, 21)])],
            items: [
                WorkFixture.workItem(1, "User Story", "Story", state: "Active"),
                WorkFixture.workItem(2, state: "Active", assignee: People.me, parent: 1),
                WorkFixture.workItem(3, state: "Closed", assignee: People.sam, parent: 1, iteration: "Shop\\Sprint 6"),
                WorkFixture.workItem(20, "User Story", "Old story", state: "Active", assignee: People.sam),
                WorkFixture.workItem(21, assignee: People.me, parent: 20, iteration: "Shop\\Sprint 6"),
            ]
        )
        let iterations = StubServer.Reply.json(Fixture.list([Self.iteration(6, start: "2026-09-28", finish: "2026-10-11"), WorkFixture.iteration()]))
        server.on("/t1/_apis/work/teamsettings/iterations") { request in
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard request.url?.path.hasSuffix("/iterations") == true, !query.contains(where: { $0.name == "$timeframe" }) else { return nil }
            return iterations
        }
        server.on("/_apis/work/predefinedqueries/AssignedToMe", json: ["results": [["id": 2], ["id": 21]], "hasMore": false])
        func under(_ ids: [Int]) -> [[String: Any]] {
            ids.map { ["rel": "System.LinkTypes.Hierarchy-Forward", "url": "https://dev.azure.com/\(Fixture.org)/_apis/wit/workItems/\($0)"] }
        }
        var story = WorkFixture.workItem(1, "User Story", "Story", state: "Active")
        story["relations"] = under([2, 3]) + [["rel": "ArtifactLink", "url": "vstfs:///Git/PullRequestId/p%2Fr%2F7"]]
        var old = WorkFixture.workItem(20, "User Story", "Old story", state: "Active", assignee: People.sam)
        old["relations"] = under([21])
        server.on("/_apis/wit/workitems", query: ["$expand": "relations"], json: Fixture.list([story, old]))
    }

    /// The team's sprints, another sprint's board and the stories of your open work, read only once the page wants them,
    /// after the sprint and your work outside it, with GET requests: the team's sprints once an hour, the rest each refresh.
    /// No longer wanted, what was read stays, read no more.
    @Test func readsWhatTheSprintPageWantsOnlyOnceItWantsIt() async throws {
        let server = StubServer()
        serve(server)
        let engine = engine(server)
        await engine.refreshNow()
        #expect(await engine.currentSnapshot().sprints == nil)
        #expect(server.requests.count == 6)

        await engine.setPage(SprintEngine.PageReads())
        await engine.refreshNow()
        let sprints = try #require(await engine.currentSnapshot().sprints)
        #expect(sprints.sprints.map(\.name) == ["Sprint 6", "Sprint 7"])
        // The sprint's work items and their fields, then the team's sprints.
        #expect(server.requests.count == 9)
        #expect(server.requests.last?.url?.absoluteString
            == "https://dev.azure.com/contoso/p1/t1/_apis/work/teamsettings/iterations?api-version=7.1")

        await engine.setPage(SprintEngine.PageReads(sprint: sprints.sprints[0]))
        await engine.refreshNow()
        var snapshot = await engine.currentSnapshot()
        let browsed = try #require(snapshot.browsed)
        #expect(browsed.sprint.name == "Sprint 6")
        #expect(browsed.rows.map(\.id) == [20])
        #expect(browsed.myWork.map(\.id) == [21])
        #expect(snapshot.board?.sprint.name == "Sprint 7")
        // The sprint's, then Sprint 6's: the team's sprints were read within the hour.
        #expect(server.requests.count == 13)

        await engine.setReadsOutside(true)
        await engine.setPage(SprintEngine.PageReads(stories: true))
        #expect(await engine.currentSnapshot().browsed == nil)
        await engine.refreshNow()
        snapshot = await engine.currentSnapshot()
        let stories = try #require(snapshot.stories)
        #expect(stories.stories.keys.map(\.id).sorted() == [1, 20])
        #expect(stories.tasks[WorkItemKey(Fixture.org, 1)]?.map(\.id) == [2, 3])
        #expect(stories.tasks[WorkItemKey(Fixture.org, 20)]?.map(\.id) == [21])
        #expect(stories.readAt == t(0) && stories.problem == nil)
        let relations = server.requests.filter { $0.url?.query?.contains("$expand=relations") == true }
        #expect(relations.count == 1)
        #expect(URLComponents(url: try #require(relations.first?.url), resolvingAgainstBaseURL: false)?.queryItems?
            .first { $0.name == "ids" }?.value == "1,20")
        // The sprint's work items, your work outside it, then the stories, and what's under them.
        #expect(server.requests.count == 19)
        #expect(server.requests.allSatisfy { $0.httpMethod == "GET" && $0.httpBody == nil })

        let read = snapshot
        await engine.setPage(nil)
        await engine.refreshNow()
        #expect(server.requests.count == 23)
        #expect(await engine.currentSnapshot().stories == read.stories)
    }

    /// Another team, or someone else signing in, forgets what was read for the page; and a sprint that can't be read says why.
    @Test func forgetsWhatWasReadForThePageForAnotherTeam() async throws {
        let server = StubServer()
        serve(server)
        let engine = engine(server)
        let six = Sprint(try Fixture.decode(ADOIteration.self, Self.iteration(6, start: "2026-09-28", finish: "2026-10-11")))
        await engine.setPage(SprintEngine.PageReads(sprint: six))
        await engine.refreshNow()
        #expect(await engine.currentSnapshot().browsed?.sprint.id == "i6")

        let gone = Sprint(id: "i5", name: "Sprint 5", path: "Shop\\Sprint 5", start: nil, finish: nil)
        server.on("/iterations/i5/workitems") { _ in .status(404) }
        await engine.setPage(SprintEngine.PageReads(sprint: gone))
        await engine.refreshNow()
        var snapshot = await engine.currentSnapshot()
        #expect(snapshot.browsed == nil)
        #expect(snapshot.browseProblem != nil)
        #expect(snapshot.problem == nil && snapshot.board != nil)

        await engine.setPage(SprintEngine.PageReads(sprint: six))
        await engine.refreshNow()
        await engine.setConfiguration(SprintEngine.Configuration(organizations: [Fixture.org], team: WorkFixture.otherTeam))
        snapshot = await engine.currentSnapshot()
        #expect(snapshot.sprints == nil && snapshot.browsed == nil && snapshot.browseProblem == nil)
    }

    /// The team's sprints that can't be read say why, for the page's menu, while the sprint is read as ever; until a read gets
    /// them, at the next refresh.
    @Test func saysWhyTheTeamsSprintsCouldntBeRead() async throws {
        let server = StubServer()
        serve(server)
        let failing = Locked(true)
        server.on("/t1/_apis/work/teamsettings/iterations") { request in
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard failing.value, request.url?.path.hasSuffix("/iterations") == true, !query.contains(where: { $0.name == "$timeframe" }) else { return nil }
            return .status(500)
        }
        let engine = engine(server)
        await engine.setPage(SprintEngine.PageReads())
        await engine.refreshNow()
        var snapshot = await engine.currentSnapshot()
        #expect(snapshot.sprints == nil)
        #expect(snapshot.sprintsProblem == "Azure DevOps answered with HTTP 500.")
        #expect(snapshot.problem == nil && snapshot.board != nil)

        failing.set(false)
        await engine.refreshNow()
        snapshot = await engine.currentSnapshot()
        #expect(snapshot.sprints?.sprints.map(\.name) == ["Sprint 6", "Sprint 7"])
        #expect(snapshot.sprintsProblem == nil)
    }

    /// The sprint the page chose, renamed or given other days since it chose it, is read as the team's sprints have it now.
    @Test func readsTheChosenSprintAsTheTeamsSprintsHaveItNow() async throws {
        let server = StubServer()
        serve(server)
        let engine = engine(server)
        let chosen = Sprint(id: "i6", name: "Sprint 6 (old)", path: "Shop\\Sprint 6 (old)", start: nil, finish: nil)
        await engine.setPage(SprintEngine.PageReads(sprint: chosen))
        await engine.refreshNow()
        let browsed = try #require(await engine.currentSnapshot().browsed)
        #expect(browsed.sprint.name == "Sprint 6" && browsed.sprint.path == "Shop\\Sprint 6" && browsed.sprint.start != nil)
        #expect(browsed.rows.map(\.id) == [20])
    }

    /// The page no longer wants what a refresh is about to read for it, as its window left it while a widget keeps the sprint
    /// read, or it shows something else since: what the page wanted is asked again before each request, and nothing more is
    /// read for it. Held: the team's sprints, then the stories of your open work.
    @Test func stopsReadingForThePageOnceItNoLongerWantsIt() async throws {
        let six = Sprint(try Fixture.decode(ADOIteration.self, Self.iteration(6, start: "2026-09-28", finish: "2026-10-11")))
        // Who's signed in, your teams, the sprint, your identity, the board's setup, the sprint's work items and their fields;
        // then, with your work outside the sprint, the query and what it lists; then the team's sprints, then the stories.
        for (wanted, outside, holdAt, then) in [
            (SprintEngine.PageReads(sprint: six), false, 8, nil as SprintEngine.PageReads?),
            (SprintEngine.PageReads(stories: true), true, 11, SprintEngine.PageReads()),
        ] {
            let server = StubServer()
            serve(server)
            let tokens = HeldTokens(server.id, holdAt: holdAt)
            let engine = SprintEngine(
                client: server.client(tokens: tokens),
                configuration: SprintEngine.Configuration(organizations: [Fixture.org], team: WorkFixture.team), now: { t(0) },
                calendar: WorkFixture.utc
            ) { _ in }
            await engine.setReadsOutside(outside)
            await engine.setPage(wanted)
            let refresh = Task { await engine.refreshNow() }
            try await waitUntilHeld(tokens)
            await engine.setPage(then)
            await tokens.release()
            await refresh.value
            let last = try #require(server.requests.last?.url)
            if wanted.stories {
                #expect(last.query?.contains("$expand=relations") == true)
                #expect(await engine.currentSnapshot().stories == nil)
            } else {
                #expect(last.path.hasSuffix("/teamsettings/iterations"))
                #expect(!server.requests.contains { $0.url?.path.contains("/iterations/i6/workitems") == true })
                #expect(await engine.currentSnapshot().browsed == nil)
            }
            #expect(await engine.currentSnapshot().problem == nil)
        }
    }
}
