import AzureDevOpsCore
import BriefBarCore
import BriefBarUI
import Foundation
import Testing
@testable import AzureDevOpsUI

/// What the Sprint page shows besides the sprint going on: another of the team's sprints, or All My Open Work, chosen for
/// the page alone, back to the sprint going on once the team or who's signed in changes, read only while a window shows the
/// page; and what it says of them. With the demo's made-up sprints, as a sprint that reads Azure DevOps would have them.
@MainActor
@Suite struct SprintPageTests {
    nonisolated static let now = Date()

    private func sprintNamed(_ name: String) throws -> Sprint {
        try #require(DemoData.teamSprints(now: Self.now).sprints.first { $0.name == name })
    }

    /// A sprint that reads Azure DevOps, with the demo's Sprint 42, your work outside it, the team's sprints and the stories
    /// of your open work read.
    private func live(settings: AppSettings = AppSettings(defaults: MemoryDefaults())) -> SprintStore {
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        sprint.receive(SprintSnapshot(
            board: DemoData.sprintBoard(now: Self.now), hasLoaded: true, outside: DemoData.outsideWork(now: Self.now), account: "tenant/robin",
            sprints: DemoData.teamSprints(now: Self.now), stories: DemoData.storyTasks(now: Self.now)
        ))
        return sprint
    }

    /// The sprint going on whichever way you chose it; another one's board once it's read; back to the one going on once
    /// that's the one you chose, as a new one starts, once you choose another team, or once someone else signs in.
    @Test func showsAnotherSprintUntilItsTheOneGoingOn() throws {
        let sprint = live()
        let current = try #require(sprint.board?.sprint)
        sprint.show(.sprint(current))
        #expect(sprint.pageShows == .current)

        let next = try sprintNamed("Sprint 43")
        sprint.show(.sprint(next))
        #expect(sprint.pageShows == .sprint(next))
        #expect(sprint.pageBoard == nil)
        sprint.receive(SprintSnapshot(
            board: sprint.board, hasLoaded: true, outside: sprint.outside, account: "tenant/robin", sprints: sprint.sprints,
            browsed: DemoData.sprintBoard(for: next, now: Self.now)
        ))
        #expect(sprint.pageBoard?.sprint == next)
        #expect(sprint.shownBoard?.rows.count == 3)
        sprint.settings.sprintJustMine = true
        #expect(sprint.shownBoard?.rows.map(\.id) == [5205])

        // Sprint 43 goes on now.
        sprint.receive(SprintSnapshot(board: DemoData.sprintBoard(for: next, now: Self.now), hasLoaded: true, account: "tenant/robin"))
        #expect(sprint.pageShows == .current)

        sprint.show(.sprint(try sprintNamed("Sprint 41")))
        sprint.choose(DemoData.team)
        #expect(sprint.pageShows != .current)
        sprint.choose(DemoData.otherTeam)
        #expect(sprint.pageShows == .current)

        sprint.show(.allMyWork)
        sprint.receive(SprintSnapshot(board: sprint.board, hasLoaded: true, account: "tenant/sam"))
        #expect(sprint.pageShows == .current)
    }

    /// All My Open Work reads your work outside the sprint, with its pull requests, as + All My Tasks does, and what the page
    /// shows besides the sprint counts, for Show Links, the details and a change of state, only while a window shows the page.
    @Test func readsWhatThePageShowsOnlyWhileAWindowShowsIt() throws {
        let sprint = live()
        sprint.show(.allMyWork)
        #expect(!sprint.readsOutside && !sprint.showsOutside)
        #expect(sprint.pageItems.isEmpty)
        let closed = WorkItemKey(DemoData.organization, 5184)
        #expect(sprint.pageItem(closed) == nil)

        sprint.setPageVisible(true, for: "window")
        #expect(sprint.readsOutside && sprint.showsOutside)
        #expect(sprint.pageItem(closed)?.isDone == true)
        #expect(sprint.pageItems.contains { $0.key == closed })
        #expect(sprint.item(closed) != nil)

        sprint.show(.current)
        #expect(!sprint.readsOutside && sprint.pageItems.isEmpty)
        sprint.show(.allMyWork)
        sprint.setPageVisible(true, for: "another window")
        sprint.setPageVisible(false, for: "window")
        #expect(sprint.readsOutside)
        sprint.setPageVisible(false, for: "another window")
        #expect(!sprint.readsOutside && !sprint.showsOutside && sprint.pageItem(closed) == nil)
    }

    /// Your open work by where it is, once your work outside the sprint and the stories it's under are read.
    @Test func allMyOpenWorkWaitsForWhatItsMadeOf() {
        let sprint = live()
        #expect(sprint.allMyWork(now: Self.now)?.groups.map(\.name) == ["Sprint 42", "Sprint 41", "Sprint 39", OutsideWork.noSprint])
        #expect(sprint.me == DemoData.me.id.lowercased())
        #expect(sprint.myName == DemoData.me.name)

        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let unread = SprintStore(settings: settings, mode: .live, client: store.client)
        unread.receive(SprintSnapshot(board: DemoData.sprintBoard(now: Self.now), hasLoaded: true))
        #expect(unread.allMyWork(now: Self.now) == nil)
        unread.receive(SprintSnapshot(board: DemoData.sprintBoard(now: Self.now), hasLoaded: true, outside: OutsideWork(), stories: StoryTasks()))
        #expect(unread.allMyWork(now: Self.now)?.groups.map(\.name) == ["Sprint 42"])
    }

    /// With Make Changes in Azure DevOps on, a task on another sprint's board the page shows can be put in another state, as
    /// the sprint's board maps its type's states, and shows in it at once.
    @Test func changesTheStateOfAnotherSprintsTask() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        settings.makesChanges = true
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        await sprint.loadOnce()
        sprint.show(.sprint(try sprintNamed("Sprint 41")))
        let states = StateChanges(sprint: sprint, settings: settings, client: store.client)
        let key = WorkItemKey(DemoData.organization, 5184)
        let closed = try #require(sprint.browsed?.item(key))
        #expect(states.choices(for: closed).isEmpty)

        sprint.setPageVisible(true, for: "window")
        #expect(states.choices(for: closed).map(\.name) == ["New", "Active", "Closed"])
        #expect(await states.change(closed, to: "Active"))
        #expect(sprint.browsed?.item(key)?.state == "Active")
        #expect(sprint.board?.item(key) == nil)
    }

    /// With no sprint going on, a change of a task's state on another sprint's board takes the category that board maps the
    /// state Azure DevOps answered with to, as its menu offered it: a custom state that's done is done.
    @Test func aChangeOnAnotherSprintsBoardTakesTheCategoryItsBoardMaps() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        settings.makesChanges = true
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let previous = try sprintNamed("Sprint 41")
        let task = WorkItem(
            id: 7001, organization: DemoData.organization, project: DemoData.team.projectName, type: "Task", title: "Ship the cart",
            state: "Active", category: .inProgress, assignedTo: DemoData.me, rank: 1
        )
        let board = SprintBoard(
            team: DemoData.team, sprint: previous, rows: [SprintBoard.Row(parent: nil, tasks: [task])], me: DemoData.me.id,
            stateCategories: ["Task": ["New": "Proposed", "Active": "InProgress", "Shipped": "Completed"]]
        )
        sprint.show(.sprint(previous))
        sprint.setPageVisible(true, for: "window")
        sprint.receive(SprintSnapshot(hasLoaded: true, browsed: board))
        let states = StateChanges(sprint: sprint, settings: settings, client: store.client)
        states.send = { write, _, _ in
            guard case .setState(let key, _, let state) = write else { throw ADOError.http(400) }
            return .workItem(try ADOJSON.decoder().decode(ADOWorkItem.self, from: JSONSerialization.data(withJSONObject: [
                "id": key.id, "rev": 2,
                "fields": ["System.Id": key.id, "System.State": state, "System.ChangedDate": "2030-01-01T10:00:00Z"],
            ] as [String: Any])))
        }
        #expect(states.choices(for: task).map(\.name) == ["New", "Active", "Shipped"])
        #expect(await states.change(task, to: "Shipped"))
        #expect(sprint.browsed?.item(task.key)?.category == .completed)
    }

    /// The menu bar's and the widget's Open Task Board open the sprint going on's, whatever the page shows; the page's ↗ opens
    /// what it shows.
    @Test func openTaskBoardKeepsToTheSprintGoingOn() throws {
        let sprint = live()
        let current = try #require(sprint.board)
        let board = current.team.taskboardURL(sprint: current.sprint)
        #expect(sprint.boardURL == board && sprint.pageURL == board)
        let previous = try sprintNamed("Sprint 41")
        sprint.show(.sprint(previous))
        #expect(sprint.boardURL == board)
        #expect(sprint.pageURL == current.team.taskboardURL(sprint: previous))
        sprint.show(.allMyWork)
        #expect(sprint.boardURL == board)
        #expect(sprint.pageURL == current.team.assignedToMeURL)
    }

    /// Another sprint's board, read before, that couldn't be read again shows with why; the sprint going on doesn't take it.
    @Test func aChosenSprintsOwnFailureShowsWithItsBoard() throws {
        let sprint = live()
        let previous = try sprintNamed("Sprint 41")
        sprint.show(.sprint(previous))
        let failed = PulseProblem.unreachable("Azure DevOps answered with HTTP 500.")
        sprint.receive(SprintSnapshot(
            board: sprint.board, hasLoaded: true, outside: sprint.outside, account: "tenant/robin", sprints: sprint.sprints,
            browsed: DemoData.sprintBoard(for: previous, now: Self.now), browseProblem: failed, stories: sprint.stories
        ))
        #expect(sprint.pageBoard?.sprint == previous)
        #expect(sprint.pageProblem == failed)
        sprint.show(.current)
        #expect(sprint.pageProblem == nil)
    }

    /// The sprint chosen, renamed or given other days in Azure DevOps since, shows as the team's sprints have it once they're
    /// read again, its task board's link too; what was read of its board stays.
    @Test func theChosenSprintFollowsTheTeamsSprints() throws {
        let sprint = live()
        let previous = try sprintNamed("Sprint 41")
        sprint.show(.sprint(previous))
        sprint.receive(SprintSnapshot(
            board: sprint.board, hasLoaded: true, outside: sprint.outside, account: "tenant/robin", sprints: sprint.sprints,
            browsed: DemoData.sprintBoard(for: previous, now: Self.now), stories: sprint.stories
        ))
        var renamed = previous
        renamed.name = "Sprint 41 (hardening)"
        renamed.path = previous.path + " (hardening)"
        renamed.finish = previous.finish?.addingTimeInterval(86_400)
        var list = try #require(sprint.sprints)
        list.sprints = list.sprints.map { $0.id == previous.id ? renamed : $0 }
        sprint.receive(SprintSnapshot(
            board: sprint.board, hasLoaded: true, outside: sprint.outside, account: "tenant/robin", sprints: list,
            browsed: sprint.browsed, stories: sprint.stories
        ))
        #expect(sprint.pageShows == .sprint(renamed))
        #expect(sprint.pageURL == sprint.board?.team.taskboardURL(sprint: renamed))
        #expect(sprint.pageBoard?.sprint.id == previous.id)
    }

    /// The details follow the newest of what several reads have of a work item, as one may no longer be read, such as your work
    /// outside the sprint once the page shows another sprint, where it stood first.
    @Test func theDetailsFollowTheNewestCopyOfAWorkItem() {
        #expect(WorkItemDetailsStore.merged([nil, nil]) == nil)
        #expect(WorkItemDetailsStore.merged([nil, []]) == [])
        let stale = WorkItem(
            id: 7001, organization: DemoData.organization, project: DemoData.team.projectName, type: "Task", title: "Ship the cart",
            state: "New", category: .proposed, rank: 1, changedAt: Self.now.addingTimeInterval(-3_600)
        )
        var fresh = stale
        fresh.state = "Active"
        fresh.category = .inProgress
        fresh.changedAt = Self.now
        var other = stale
        other.id = 7002
        #expect(WorkItemDetailsStore.merged([[stale, other], [fresh], nil]) == [fresh, other])
        #expect(WorkItemDetailsStore.merged([[fresh], [stale]]) == [fresh])
    }

    /// A change of state goes from the newest copy of a work item of yours: the stories of your open work, read for All My
    /// Open Work, may have an older one than your work outside the sprint, as one read may fail while the other doesn't.
    @Test func aStateChangeGoesFromTheNewestCopyOfYourWork() throws {
        let sprint = live()
        let key = WorkItemKey(DemoData.organization, 5181)
        let story = WorkItemKey(DemoData.organization, 5180)
        var stories = DemoData.storyTasks(now: Self.now)
        var stale = try #require(stories.item(key))
        stale.state = "New"
        stale.category = .proposed
        stale.changedAt = Self.now.addingTimeInterval(-3 * 86_400)
        stories.tasks[story] = stories.tasks[story]?.map { $0.key == key ? stale : $0 }
        sprint.receive(SprintSnapshot(
            board: sprint.board, hasLoaded: true, outside: sprint.outside, account: "tenant/robin", sprints: sprint.sprints,
            stories: stories
        ))
        sprint.show(.allMyWork)
        sprint.setVisible(true, for: "window")
        sprint.setPageVisible(true, for: "window")
        #expect(sprint.board?.item(key) == nil)
        #expect(sprint.pageItem(key)?.state == "New")
        let store = PRStore(settings: sprint.settings, summarizer: .withoutModel, mode: .live)
        let states = StateChanges(sprint: sprint, settings: sprint.settings, client: store.client)
        #expect(states.item(key)?.state == "Active")
    }

    // MARK: What it says

    private func sprint(from start: Int, days: Int = 14) -> Sprint {
        Sprint(
            id: "s", name: "Sprint 9", path: "Shop\\Sprint 9", start: SprintDayTest.date(start, now: Self.now),
            finish: SprintDayTest.date(start + days - 1, now: Self.now)
        )
    }

    @Test func saysWhereASprintIsInTime() {
        #expect(SprintPageText.timeHeadline(sprint(from: -9), now: Self.now) == "5 days left")
        #expect(SprintPageText.timeHeadline(sprint(from: -13), now: Self.now) == "Last day")
        #expect(SprintPageText.timeHeadline(sprint(from: -30), now: Self.now) == "Sprint is over")
        #expect(SprintPageText.timeHeadline(sprint(from: 5), now: Self.now) == "Starts in 5 days")
        #expect(SprintPageText.timeHeadline(sprint(from: 1), now: Self.now) == "Starts tomorrow")
        #expect(SprintPageText.timeHeadline(Sprint(id: "s", name: "S", path: "S", start: nil, finish: nil), now: Self.now) == "No dates")
        #expect(SprintPageText.timeDetail(sprint(from: -9), now: Self.now) == "Day 10 of 14")
        #expect(SprintPageText.timeDetail(sprint(from: -30), now: Self.now) == "14 days")
        #expect(SprintPageText.emptySprint(sprint(from: 5), now: Self.now) == "Nothing planned yet")
        #expect(SprintPageText.emptySprint(sprint(from: -30), now: Self.now) == "Nothing in this sprint")

        let ended = sprint(from: -30)
        #expect(SprintPageText.menuItem(ended) == "Sprint 9 · \(SprintDates.range(ended.start!, ended.finish!))")
        func group(_ place: AllMyWork.Place, _ sprint: Sprint?) -> AllMyWork.Group {
            AllMyWork.Group(path: "Shop\\Sprint 9", name: "Sprint 9", sprint: sprint, place: place, rows: [], count: 1)
        }
        #expect(SprintPageText.groupDetail(group(.current, sprint(from: -9)), now: Self.now) == "Current · 5 days left")
        #expect(SprintPageText.groupDetail(group(.ended, ended), now: Self.now) == "Ended \(SprintDates.day(ended.finish!))")
        let next = sprint(from: 5)
        #expect(SprintPageText.groupDetail(group(.upcoming, next), now: Self.now) == "Starts \(SprintDates.day(next.start!))")
        #expect(SprintPageText.groupDetail(group(.ended, nil), now: Self.now) == "Over")
        #expect(SprintPageText.groupDetail(group(.none, nil), now: Self.now) == nil)
    }

    @Test func saysWhatAllMyOpenWorkCouldntRead() {
        #expect(SprintPageText.notes(outside: OutsideWork(), stories: StoryTasks()).isEmpty)
        let notes = SprintPageText.notes(
            outside: OutsideWork(isPartial: true, problem: "You're offline."), stories: StoryTasks(problem: "Azure DevOps answered with HTTP 500.")
        )
        #expect(notes == [
            "Couldn't look for your open tasks and bugs. You're offline.",
            "Azure DevOps lists 500 of the work items assigned to you at most: there may be more.",
            "Couldn't read the stories your tasks are under. Azure DevOps answered with HTTP 500.",
        ])
    }

    /// All My Open Work's summary: how many of yours are where, those in iterations whose days aren't known apart from those
    /// in sprints to come.
    @Test func saysWhereYourOpenWorkIs() {
        func group(_ name: String, _ place: AllMyWork.Place, _ count: Int) -> AllMyWork.Group {
            AllMyWork.Group(path: "Shop\\\(name)", name: name, sprint: nil, place: place, rows: [], count: count)
        }
        let work = AllMyWork(groups: [
            group("Sprint 42", .current, 4), group("Sprint 41", .ended, 2), group("Sprint 39", .ended, 1),
            group("Sprint 43", .upcoming, 1), group("Hardening", .other, 2), group(OutsideWork.noSprint, .none, 2),
        ])
        let places = SprintPageText.places(work)
        #expect(places.map(\.text) == [
            "4 in Sprint 42", "3 left in sprints that are over", "1 in sprints to come", "2 in other sprints", "2 in no sprint",
        ])
        #expect(places.map(\.place) == [.current, .ended, .upcoming, .other, .none])
        #expect(SprintPageText.places(AllMyWork()).isEmpty)
    }

    /// While the team's sprints aren't known, the title's menu and ‹ › say they're being read, or why they couldn't be.
    @Test func saysWhyTheTeamsSprintsArentKnown() {
        #expect(SprintPageText.sprintsUnknown(nil) == "Reading your team's sprints…")
        let failed = "Azure DevOps answered with HTTP 500."
        #expect(SprintPageText.sprintsUnknown(failed) == "Couldn't read your team's sprints. Azure DevOps answered with HTTP 500.")
        let sprint = live()
        sprint.receive(SprintSnapshot(board: sprint.board, hasLoaded: true, account: "tenant/robin", sprintsProblem: failed))
        #expect(sprint.sprints == nil && sprint.sprintsProblem == failed)
        sprint.receive(SprintSnapshot(board: sprint.board, hasLoaded: true, account: "tenant/robin", sprints: DemoData.teamSprints(now: Self.now)))
        #expect(sprint.sprintsProblem == nil)
    }
}

/// Days as Azure DevOps keeps a sprint's: midnight UTC of the day that's `offset` days from today here.
private enum SprintDayTest {
    static func date(_ offset: Int, now: Date) -> Date {
        let utc = TimeZone(identifier: "UTC")!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let today = calendar.dateComponents([.year, .month, .day], from: now)
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = utc
        let midnight = gregorian.date(from: today)!
        return gregorian.date(byAdding: .day, value: offset, to: midnight)!
    }
}
