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
