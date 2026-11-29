import AzureDevOpsCore
import BriefBarCore
import BriefBarUI
import CopilotTasks
import SwiftUI

/// What My Work's Board shows, with My Work Page on.
enum MyWorkShows: String, CaseIterable, Sendable {
    /// Your pull requests, as the Board did on the Pull Requests page.
    case pullRequests
    /// Your sprint work with them: + Sprint Tasks.
    case sprintTasks
    /// Your sprint work, and your open tasks and bugs outside the sprint, with them: + All My Tasks.
    case allTasks

    /// Whether it shows your work: the sprint's, and with + All My Tasks, yours outside it.
    var showsWork: Bool {
        self != .pullRequests
    }

    /// What it wants of your open tasks and bugs outside the sprint: how many there are, for + Sprint Tasks' line, or their
    /// cards too.
    var outside: OutsideWanted? {
        switch self {
        case .pullRequests: nil
        case .sprintTasks: .count
        case .allTasks: .cards
        }
    }
}

/// What My Work wants of your open tasks and bugs outside the sprint, which are read only while it wants either: how many
/// there are, for its line; or their cards too, which have Show Links read their pull requests.
enum OutsideWanted: Sendable {
    case count
    case cards
}

/// Your sprint work as My Work's Board takes it (`SprintWork`), from what BriefBar reads already: the sprint, Show Links'
/// links, your lists and the linked pull requests they don't have, the tasks you sent to Copilot, and the pipelines after your
/// merges; and, with + All My Tasks, your open tasks and bugs outside the sprint, as it reads them for My Work, the same way.
enum MyWorkFacts {
    /// What's known of an Azure DevOps pull request: as your lists have it, with whether it's yours, else as Show Links read
    /// it.
    typealias KnownPullRequest = (pullRequest: PullRequest, isYours: Bool)

    /// Your work items in the sprint, what's left (`SprintBoard.myWork`) then what's done (`SprintBoard.myDone`), each in its
    /// order, with the story it's for, how far along it is, the pull requests Show Links links it to, and whether a task you
    /// sent to Copilot works on it.
    /// - Parameters:
    ///   - linked: what Show Links links a work item to; nothing while it's off.
    ///   - pullRequest: what's known of an Azure DevOps pull request; nil for one BriefBar hasn't read, or couldn't.
    ///   - copilotWorks: whether a task you sent to Copilot works on a work item now.
    static func work(
        in board: SprintBoard, linked: (ItemRef) -> [ItemRef], pullRequest: (PRKey) -> KnownPullRequest?,
        copilotWorks: (WorkItem) -> Bool
    ) -> [SprintWork] {
        let alone = Set(board.rows.filter(\.tasks.isEmpty).compactMap(\.parent?.id))
        var parents: [Int: WorkItem] = [:]
        for row in board.rows {
            guard let parent = row.parent else { continue }
            for task in row.tasks where parents[task.id] == nil { parents[task.id] = parent }
        }
        return (board.myWork + board.myDone).map { item in
            let story: ItemRef? = if alone.contains(item.id) {
                item.linkRef
            } else if let parent = parents[item.id] {
                parent.linkRef
            } else {
                item.parentId.map { .workItem(organization: item.organization, id: $0) }
            }
            return work(item, story: story, linked: linked, pullRequest: pullRequest, copilotWorks: copilotWorks)
        }
    }

    /// Your open tasks and bugs outside the sprint (`OutsideWork`), in their order, as the sprint's: each with the story it's
    /// for, its parent for a task and itself for a bug, how far along it is, the pull requests Show Links links it to,
    /// whether a task you sent to Copilot works on it, and its sprint, when that's after the current one.
    static func work(
        outside: OutsideWork, linked: (ItemRef) -> [ItemRef], pullRequest: (PRKey) -> KnownPullRequest?, copilotWorks: (WorkItem) -> Bool
    ) -> [SprintWork] {
        outside.items.map { item in
            var mine = work(item, story: outside.story(of: item), linked: linked, pullRequest: pullRequest, copilotWorks: copilotWorks)
            mine.isOutside = true
            mine.laterSprint = outside.isLater(item) ? item.iteration : nil
            return mine
        }
    }

    /// Your sprint work, then your work outside the sprint, for + All My Tasks: but for a story or bug of yours in the sprint
    /// with no tasks there, a card of its own, when tasks of yours under it are outside the sprint. As on the Sprint page,
    /// where a story with tasks is no card, the tasks are the work, and it's their lane's.
    static func work(sprint: [SprintWork], outside: [SprintWork]) -> [SprintWork] {
        let storiesOfTasks = Set(outside.compactMap { $0.story == $0.ref ? nil : $0.story })
        return sprint.filter { $0.story != $0.ref || !storiesOfTasks.contains($0.ref) } + outside
    }

    /// Where Show Them takes the Board: the first card of what the line counts, yours outside the sprint's iteration
    /// (`OutsideWork.notInSprint`), not one in it that its board doesn't have.
    static func card(of outside: OutsideWork, on board: PullRequestBoard) -> ItemRef? {
        card(of: Set(outside.notInSprint.map(\.linkRef)), on: board)
    }

    /// Where Show Them takes the Board: the first card of its own of your work outside the sprint, lanes from the top, columns
    /// from the left, each in its order; else the first pull request's card that names one; nil with neither.
    static func card(of outside: Set<ItemRef>, on board: PullRequestBoard) -> ItemRef? {
        for lane in board.lanes {
            for column in board.columns {
                let first = lane.items(in: column).first { item in
                    if case .work(let task) = item { outside.contains(task.ref) } else { false }
                }
                if let first { return first.ref }
            }
        }
        let names = { (card: BoardCard) in !outside.isDisjoint(with: board.workOfPullRequests[card.ref] ?? []) }
        for lane in board.lanes {
            for column in board.columns {
                if let card = lane.cards(in: column).first(where: names) { return card.ref }
            }
        }
        return nil
    }

    /// What My Work's search finds a card on the Board by (`BoardSearch.Card`). A pull request's: its number, "PR !4102", and
    /// its title; its repository and source branch; the work items of yours its card names, and any other Show Links links it
    /// to, even while Show has only pull requests, by type and ID, "Task 5112", and title, as the sprint, your work outside it
    /// or Show Links read them; the Copilot sessions Show Links links it to, by name; and its mission's name, with the story
    /// it's for. A work item's: its type and ID, and its title; the pull requests its card names, "PR !4120", with their titles
    /// and repositories, as your lists or Show Links read them; the sessions Show Links links it to, through those pull
    /// requests too; and its story, by type, ID and title, with that story's mission's name. So a mission's name, or a story's
    /// ID, finds its cards, with Lanes: None too; a repository's name its pull requests' cards; and a session's link the cards
    /// it works on.
    /// - Parameters:
    ///   - title: what a pull request, a work item or a session is called, as its source says.
    ///   - workItem: one of your work items as BriefBar read it, for its type and title.
    ///   - linkedWorkItem: a linked work item the sprint doesn't show, as Show Links read it, such as your task outside the
    ///     sprint with Show: Pull Requests, or someone else's.
    ///   - pullRequest: a pull request as your lists have it, else as Show Links read it, such as a teammate's: for its title,
    ///     repository and branch.
    ///   - linked: what Show Links links a pull request or a work item to; nothing while it's off.
    ///   - missions: the missions, as By Mission lists them.
    ///   - missionTitle: a mission's name, as its lane's header says it.
    static func searched(
        _ item: BoardItem, on board: PullRequestBoard, title: (ItemRef) -> String?, workItem: (ItemRef) -> WorkItem?,
        linkedWorkItem: (WorkItemKey) -> WorkItem?, pullRequest: (PRKey) -> PullRequest?, linked: (ItemRef) -> [ItemRef],
        missions: [OrderMission], missionTitle: (OrderMission) -> String
    ) -> BoardSearch.Card {
        func known(_ ref: ItemRef) -> WorkItem? {
            guard ref.kind == .workItem, let id = ref.number else { return nil }
            return workItem(ref) ?? linkedWorkItem(WorkItemKey(ref.scope, id))
        }
        func read(_ ref: ItemRef) -> PullRequest? {
            guard ref.kind == .pullRequest, let number = ref.number else { return nil }
            return pullRequest(PRKey(ref.scope, number))
        }
        func called(_ ref: ItemRef) -> String? {
            title(ref) ?? read(ref)?.title
        }
        /// A pull request's repository: a GitHub one's is in its reference.
        func repository(of ref: ItemRef) -> String? {
            ref.kind == .gitHubPullRequest ? ref.scope : read(ref)?.repositoryName
        }
        func names(ofWorkItem ref: ItemRef) -> [String] {
            let item = known(ref)
            return [item.map { "\($0.type) \($0.id)" } ?? ref.id, item?.title ?? called(ref)].compactMap { $0 }
        }
        func names(of mission: OrderMission?) -> [String] {
            guard let mission else { return [] }
            let story = mission.story.map { story in
                names(ofWorkItem: story.ref) + [story.type.map { "\($0) \(story.ref.id)" }].compactMap { $0 }
            }
            return [missionTitle(mission)] + (story ?? [])
        }
        switch item {
        case .pullRequest(let card):
            var seen: Set<ItemRef> = []
            let links = linked(card.ref)
            let work = ((board.workOfPullRequests[card.ref] ?? []) + links.filter { $0.kind == .workItem })
                .filter { seen.insert($0).inserted }
            let sessions = links.filter { $0.kind == .session }
            let mission = card.mission.flatMap { key in missions.first { $0.key == key } }
            let itself = ["PR \(card.ref.shortOrderLabel)", called(card.ref), repository(of: card.ref), read(card.ref)?.sourceBranch]
            return BoardSearch.Card(
                refs: [card.ref] + work + sessions,
                names: itself.compactMap { $0 } + work.flatMap(names(ofWorkItem:)) + sessions.compactMap(title) + names(of: mission)
            )
        case .work(let task):
            let pullRequests = task.work.pullRequests.map(\.ref)
            let sessions = linked(task.ref).filter { $0.kind == .session }
            let story = task.work.story.flatMap { $0 == task.ref ? nil : $0 }
            let mission = task.work.story.flatMap { story in missions.first { $0.story?.ref == story } }
            return BoardSearch.Card(
                refs: [task.ref] + pullRequests + sessions,
                names: names(ofWorkItem: task.ref)
                    + pullRequests.flatMap { ["PR \($0.shortOrderLabel)", called($0), repository(of: $0)].compactMap { $0 } }
                    + sessions.compactMap(title) + (story.map(names(ofWorkItem:)) ?? []) + names(of: mission)
            )
        }
    }

    /// One of your work items, for its story.
    private static func work(
        _ item: WorkItem, story: ItemRef?, linked: (ItemRef) -> [ItemRef], pullRequest: (PRKey) -> KnownPullRequest?,
        copilotWorks: (WorkItem) -> Bool
    ) -> SprintWork {
        let pullRequests = linked(item.linkRef).filter(\.kind.isPullRequest).map { ref in
            LinkedPullRequest(ref: ref, state: state(of: ref, pullRequest: pullRequest))
        }
        return SprintWork(
            ref: item.linkRef, story: story, progress: progress(of: item.category), pullRequests: pullRequests,
            copilotWorks: copilotWorks(item)
        )
    }

    /// How far along a work item in a state of this category is, on the Board: a removed one as one started, as it isn't
    /// on the sprint's board to show.
    static func progress(of category: WorkItem.Category) -> SprintWork.Progress {
        switch category {
        case .proposed: .toDo
        case .resolved: .resolved
        case .completed: .completed
        case .inProgress, .removed: .inProgress
        }
    }

    /// What a linked pull request is, for a work item whose pull requests aren't on the board: one on GitHub, linked in
    /// BriefBar, counts as open, as BriefBar reads nothing more of it; one closed without merging as abandoned.
    static func state(of ref: ItemRef, pullRequest: (PRKey) -> KnownPullRequest?) -> LinkedPullRequest.State {
        guard ref.kind == .pullRequest else { return .open(author: nil) }
        guard let number = ref.number, let known = pullRequest(PRKey(ref.scope, number)) else { return .unknown }
        switch known.pullRequest.status {
        case .active: return .open(author: known.isYours ? nil : known.pullRequest.author.firstName)
        case .completed: return .merged
        case .abandoned, .other: return .abandoned
        }
    }

    /// Whether one of your merged pull requests is out, for Completed: BriefBar follows its pipelines after the merge no
    /// more, and none of them failed or waits, as they passed or one was canceled, which Done counts as finished too; or it
    /// follows none, with Follow Pipelines After You Merge off. While it follows them, it isn't: for half an hour after the
    /// merge until a run starts, while one runs or waits, a little while after the last one finished, as more may start
    /// (`MergeChain`); nor once one failed.
    /// - Parameter followsMerges: Follow Pipelines After You Merge is on.
    static func isOut(_ record: PRRecord?, followsMerges: Bool, now: Date) -> Bool {
        guard followsMerges, let record, record.pullRequest.status == .completed else { return true }
        if let merge = record.merge {
            if merge.isFollowing { return false }
            return merge.summary.map { $0.outcome == .passed || $0.outcome == .canceled } ?? true
        }
        // No run found yet: they're looked for a while after the merge.
        guard record.pullRequest.mergeCommit != nil, let mergedAt = record.pullRequest.closedAt else { return true }
        return !MergeChain.isFollowing(mergedAt: mergedAt, runs: [], at: now)
    }

    /// What keeps one of your merged pull requests in Merged, after "Merged" on its card: what its pipelines after the merge
    /// do while it isn't out, "Production waits for approval", "1 pipeline running", "No pipeline has started yet", "Its
    /// pipelines finished · more may start", but one that failed, whose mark says so; then the work items of yours it names
    /// that aren't done, "Task 5112 still open". Nil for none.
    /// - Parameter open: the work items of yours it names that aren't done, as its card names them: "Task 5112".
    static func held(_ record: PRRecord?, open: [String], followsMerges: Bool, now: Date) -> String? {
        var parts: [String] = []
        if let record, !isOut(record, followsMerges: followsMerges, now: now) {
            switch record.merge?.summary {
            case nil: parts.append("No pipeline has started yet")
            case let summary?:
                switch summary.outcome {
                case .waiting: parts.append("\(summary.stage ?? summary.pipeline ?? "A stage") waits for approval")
                case .running: parts.append(summary.running == 1 ? "1 pipeline running" : "\(summary.running) pipelines running")
                case .passed, .canceled: parts.append("Its pipelines finished · more may start")
                case .failed: break
                }
            }
        }
        if !open.isEmpty { parts.append(open.joined(separator: ", ") + " still open") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Whether a work item is assigned to you: as the sprint's board has you; else as your pull requests in the work item's
    /// organization have you, as with Show: Pull Requests, which reads no sprint, or for a team in another organization.
    static func isAssigned(_ item: WorkItem, board: SprintBoard?, records: [PRRecord]) -> Bool {
        if let board, item.isAssigned(to: board.me) { return true }
        let organization = item.organization.lowercased()
        let me = records.first { $0.id.organization.lowercased() == organization }?.me
        return me.map(item.isAssigned(to:)) ?? false
    }
}

private struct OnMyWorkKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// A pull request's details show on My Work, where its mission's name shows its lane on the Board, rather than By Mission
    /// on the Pull Requests page.
    var isOnMyWork: Bool {
        get { self[OnMyWorkKey.self] }
        set { self[OnMyWorkKey.self] = newValue }
    }
}

/// My Work, with My Work Page on: Up Next and the Board, which leave Azure DevOps' Pull Requests page for it, with your pull
/// requests and, with + Sprint Tasks, your sprint work. A click on a pull request's card shows its details beside the Board,
/// and on a work item's, the work item's, as on the Sprint page; over the Board in a narrow window.
struct MyWorkPage: View {
    /// A linked pull request your lists don't show, as Show Links read it.
    let linkedPullRequest: (PRKey) -> PullRequest?
    /// A linked work item the sprint doesn't show, as Show Links read it, for what the Board's search finds a card by.
    var linkedWorkItem: (WorkItemKey) -> WorkItem? = { _ in nil }
    /// What it shows, for pictures; nil for what you chose.
    var shows: MyWorkShows? = nil
    /// The Board's lanes, for pictures; nil for those you chose.
    var lanes: BoardLanes? = nil
    /// What the Board's search starts with, for pictures; nil for nothing.
    var search: String? = nil
    /// The Board or the Map, for pictures; nil for the one you chose.
    var view: MyWorkView? = nil
    /// How the Map puts its cards together, for pictures; nil for how you chose.
    var grouping: WorkMapGrouping? = nil
    /// The cards hidden on the Map, for pictures; nil for those you hid.
    var hidden: MapHidden? = nil
    /// Whether the Map shows others' work, for pictures; nil for what you chose.
    var others: Bool? = nil
    /// Whether the Map shows what's done, for pictures; nil for what you chose.
    var showsDone: Bool? = nil
    /// How far up the Map shows parents (`MapParentLevel`), for pictures; nil for what you chose.
    var parentLevel: Int? = nil

    @EnvironmentObject private var services: AppServices

    var body: some View {
        MyWorkContent(
            links: services.links, linkedPullRequest: linkedPullRequest, linkedWorkItem: linkedWorkItem, shows: shows, lanes: lanes,
            search: search, view: view, grouping: grouping, hidden: hidden, others: others, showsDone: showsDone,
            parentLevel: parentLevel
        )
    }
}

extension MyWorkPage {
    /// My Work's pictures, while Pull Request Order is on: with + Sprint Tasks, wide enough for every column, in a narrow
    /// window, and with Lanes: None; with + All My Tasks; with Pull Requests; with + All My Tasks searched for “checkout”, wide
    /// and in a narrow window, for “!4115”, whose task's other pull request shows as related, and for a session's name,
    /// “migrate stored”; what + Sprint Tasks says while Show Links is off; and the Map, with + Sprint Tasks, By Mission, All,
    /// All as wide as the page beside a card's details, By Mission in a narrow window, with text at 150%, with !4102
    /// hidden, with others' work, By Mission and All, and with Done off. And, at about a window's size, for the README and
    /// its tour: the Board with + Sprint Tasks and Lanes: None, your tasks in To start and In progress beside your pull
    /// requests, and the Map By Mission with Parents: Features, wide enough for the first mission's graph and its feature,
    /// and tall enough for them below the Reviews band.
    static func renderings(
        services: AppServices, linkedPullRequest: @escaping (PRKey) -> PullRequest?,
        linkedWorkItem: @escaping (WorkItemKey) -> WorkItem?, environment: (AnyView) -> AnyView
    ) -> [(name: String, view: AnyView)] {
        guard services.pullRequestOrder.isOn else { return [] }
        let shown: [(name: String, shows: MyWorkShows, lanes: BoardLanes, size: CGSize, search: String?)] = [
            ("my-work-sprint-tasks", .sprintTasks, .missions, CGSize(width: 1_600, height: 2_050), nil),
            ("my-work-sprint-tasks-narrow", .sprintTasks, .missions, CGSize(width: 560, height: 2_250), nil),
            ("my-work-sprint-tasks-lanes-none", .sprintTasks, BoardLanes.none, CGSize(width: 1_600, height: 950), nil),
            ("my-work-all-tasks", .allTasks, .missions, CGSize(width: 1_600, height: 2_150), nil),
            ("my-work-pull-requests", .pullRequests, .missions, CGSize(width: 1_200, height: 1_250), nil),
            ("my-work-search", .allTasks, .missions, CGSize(width: 1_600, height: 1_250), "checkout"),
            ("my-work-search-narrow", .allTasks, .missions, CGSize(width: 560, height: 1_500), "checkout"),
            ("my-work-search-related", .allTasks, .missions, CGSize(width: 1_600, height: 650), "!4115"),
            ("my-work-search-session", .allTasks, .missions, CGSize(width: 1_600, height: 650), "migrate stored"),
            ("my-work-board-window", .sprintTasks, BoardLanes.none, CGSize(width: 1_260, height: 875), nil),
        ]
        let demo = DemoData.organization
        typealias Mapped = (
            name: String, grouping: WorkMapGrouping, size: CGSize, scale: CGFloat?, hidden: MapHidden?, others: Bool, done: Bool,
            parents: Int?
        )
        let features = MapParentLevel.stories + 1
        let mapped: [Mapped] = [
            ("my-work-map", .byMission, CGSize(width: 2_000, height: 2_700), nil, nil, false, true, nil),
            ("my-work-map-all", .all, CGSize(width: 2_200, height: 1_300), nil, nil, false, true, nil),
            ("my-work-map-all-beside-details", .all, CGSize(width: 900, height: 1_500), nil, nil, false, true, nil),
            ("my-work-map-narrow", .byMission, CGSize(width: 560, height: 2_700), nil, nil, false, true, nil),
            ("my-work-map-150", .byMission, CGSize(width: 1_400, height: 3_600), 1.5, nil, false, true, nil),
            ("my-work-map-hidden", .byMission, CGSize(width: 2_000, height: 1_300), nil,
             MapHidden([.card(.pullRequest(organization: demo, number: 4102))]), false, true, nil),
            ("my-work-map-others", .byMission, CGSize(width: 2_000, height: 2_900), nil, nil, true, true, nil),
            ("my-work-map-all-others", .all, CGSize(width: 2_200, height: 1_500), nil, nil, true, true, nil),
            ("my-work-map-done-off", .byMission, CGSize(width: 2_000, height: 1_900), nil, nil, false, false, nil),
            ("my-work-map-window", .byMission, CGSize(width: 1_260, height: 1_110), nil, nil, false, true, features),
        ]
        let showLinksOff = SprintTasksNeedShowLinks(links: Links(defaults: MemoryDefaults(), isDemo: false))
            .padding(16)
            .frame(width: 700, alignment: .leading)
            .background(WindowBackdrop())
            .environment(\.isRendering, true)
        let foot = (name: "my-work-show-links-off", view: environment(AnyView(showLinksOff)))
        let maps = mapped.map { name, grouping, size, scale, hidden, others, done, parents in
            let page = MyWorkPage(
                linkedPullRequest: linkedPullRequest, linkedWorkItem: linkedWorkItem, shows: .sprintTasks, view: .map,
                grouping: grouping, hidden: hidden, others: others, showsDone: done, parentLevel: parents
            )
                .environment(\.panelStyle, .page)
            let scaled: AnyView = if let scale {
                AnyView(page.environment(\.textScale, scale))
            } else {
                AnyView(page.textSize(from: services))
            }
            let framed = scaled
                .frame(width: size.width, height: size.height)
                .background(WindowBackdrop())
                .environment(\.isRendering, true)
            return (name: name, view: environment(AnyView(framed)))
        }
        let boards = shown.map { name, shows, lanes, size, search in
            let page = MyWorkPage(
                linkedPullRequest: linkedPullRequest, linkedWorkItem: linkedWorkItem, shows: shows, lanes: lanes, search: search
            )
                .environment(\.panelStyle, .page)
                .textSize(from: services)
                .frame(width: size.width, height: size.height)
                .background(WindowBackdrop())
                .environment(\.isRendering, true)
            return (name: name, view: environment(AnyView(page)))
        }
        return [foot] + boards + maps
    }
}

extension MyWorkPage {
    /// My Work's pictures with Make Changes in Azure DevOps on, at the width of a 946-point window, with + All My Tasks: as
    /// it is, Start next last in Up Next and where each card outside the sprint is a menu; once Task 5052 moved to Sprint 42,
    /// with Undo; and what the line under the header says otherwise. Each has a sprint and moves of its own.
    static func moveRenderings(
        services: AppServices, linkedPullRequest: @escaping (PRKey) -> PullRequest?,
        pages: [(name: String, sprint: SprintStore, moves: SprintMoves)], lines: [SprintMoves],
        environment: (AnyView) -> AnyView
    ) -> [(name: String, view: AnyView)] {
        guard services.pullRequestOrder.isOn else { return [] }
        var renderings = pages.map { name, sprint, moves in
            let page = MyWorkPage(linkedPullRequest: linkedPullRequest, shows: .allTasks, lanes: .missions)
                .environmentObject(sprint)
                .environmentObject(moves)
                .environment(\.panelStyle, .page)
                .textSize(from: services)
                .frame(width: 946, height: 2_400)
                .background(WindowBackdrop())
                .environment(\.isRendering, true)
            return (name: name, view: environment(AnyView(page)))
        }
        let shown = VStack(alignment: .leading, spacing: 14) {
            ForEach(lines.indices, id: \.self) { index in
                SprintMoveLine(moves: lines[index]) {}
            }
        }
        .padding(16)
        .frame(width: 946, alignment: .leading)
        .background(WindowBackdrop())
        .environment(\.isRendering, true)
        renderings.append((name: "my-work-move-lines", view: environment(AnyView(shown))))
        return renderings
    }
}

/// Whose details show beside My Work's Board, a work item's or a pull request's, of those the source's stores hold, which its
/// other pages and windows show theirs in too: the work item's while you clicked one last here, or while no pull request's
/// show; else the pull request's. The Board marks the card of whichever show; and while they cover the Board, its ⌘→ and ⌘←
/// move only a pull request whose own details those are, never one the store holds behind a work item's details.
struct MyWorkDetails {
    /// The work item whose details show, rather than a pull request's.
    let workItem: WorkItem?
    /// The pull request whose details show, rather than a work item's.
    let pullRequest: PRSnapshot?
    /// The pull request whose own details show, with nothing over them, whose card the Board's keys move (`shownOnTop`).
    let pullRequestOnTop: ItemRef?

    /// - Parameter showsWorkItem: whether you clicked a work item's card last, rather than a pull request's.
    @MainActor
    init(workItem: WorkItem?, showsWorkItem: Bool, pullRequest details: PullRequestDetailsStore) {
        if let workItem, showsWorkItem || details.selected == nil {
            self.workItem = workItem
            pullRequest = nil
            pullRequestOnTop = nil
        } else {
            self.workItem = nil
            pullRequest = details.selected
            pullRequestOnTop = details.shownOnTop
        }
    }

    var showsAny: Bool {
        workItem != nil || pullRequest != nil
    }
}

/// My Work's page, as Show Links links your sprint work to your pull requests.
private struct MyWorkContent: View {
    @ObservedObject var links: Links
    let linkedPullRequest: (PRKey) -> PullRequest?
    let linkedWorkItem: (WorkItemKey) -> WorkItem?
    let shows: MyWorkShows?
    let lanes: BoardLanes?
    let view: MyWorkView?
    let grouping: WorkMapGrouping?
    let hidden: MapHidden?
    let others: Bool?
    let showsDone: Bool?
    let parentLevel: Int?

    @EnvironmentObject private var services: AppServices
    @EnvironmentObject private var store: PRStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var sprint: SprintStore
    @EnvironmentObject private var copilot: CopilotTasksStore
    @EnvironmentObject private var workItemDetails: WorkItemDetailsStore
    @EnvironmentObject private var pullRequestDetails: PullRequestDetailsStore
    @EnvironmentObject private var ordering: PullRequestOrder
    @EnvironmentObject private var moves: SprintMoves
    @EnvironmentObject private var states: StateChanges
    @EnvironmentObject private var dependencies: MapDependencies
    @Environment(\.textScale) private var textScale

    /// The work item's details show rather than a pull request's: you clicked a work item's card last.
    @LocalState private var showsWorkItem = false
    /// A move of a work item of yours to another sprint that waits for you to confirm it, in this window only.
    @LocalState private var proposal: SprintMoves.Proposal?
    /// What you search the Board for, as you type it: in this window, while it shows My Work, and never kept.
    @LocalState private var searchText: String
    /// The search's field has the keyboard.
    @FocusState private var isSearching: Bool

    /// - Parameter search: what the Board's search starts with, for pictures.
    init(
        links: Links, linkedPullRequest: @escaping (PRKey) -> PullRequest?, linkedWorkItem: @escaping (WorkItemKey) -> WorkItem?,
        shows: MyWorkShows?, lanes: BoardLanes?, search: String?, view: MyWorkView?, grouping: WorkMapGrouping?, hidden: MapHidden?,
        others: Bool?, showsDone: Bool?, parentLevel: Int?
    ) {
        self.links = links
        self.linkedPullRequest = linkedPullRequest
        self.linkedWorkItem = linkedWorkItem
        self.shows = shows
        self.lanes = lanes
        self.view = view
        self.grouping = grouping
        self.hidden = hidden
        self.others = others
        self.showsDone = showsDone
        self.parentLevel = parentLevel
        _searchText = LocalState(wrappedValue: search ?? "")
    }

    /// What the Board shows: your pull requests, or your sprint work with them, and your work outside the sprint too.
    private var shown: MyWorkShows {
        shows ?? settings.myWorkShows
    }

    /// The Board or the Map.
    private var shownView: MyWorkView {
        view ?? ordering.myWorkView
    }

    /// The sprint's work goes on the Board: + Sprint Tasks or + All My Tasks, with Show Links on, which is how it goes with
    /// pull requests.
    private var showsWork: Bool {
        shown.showsWork && links.isOn
    }

    /// Your open tasks and bugs outside the sprint, as last read, without what the sprint's board has now: on the Board with
    /// + All My Tasks, and counted by the line under the header with + Sprint Tasks too. Nil while it shows neither.
    private var outside: OutsideWork? {
        guard showsWork else { return nil }
        return sprint.outside?.without(sprint.board)
    }

    /// Whose details show, a work item's or a pull request's.
    private var shownDetails: MyWorkDetails {
        MyWorkDetails(workItem: workItemDetails.selected, showsWorkItem: showsWorkItem, pullRequest: pullRequestDetails)
    }

    var body: some View {
        // Worked out once each time the page draws, for the search's count and the Board; which cards name their
        // repository, by the whole board, so that a card says the same while the search shows only part of its lane. The
        // Map has a band for each mission, whatever the Board's lanes; Up Next stays as the Board has it, with the lanes you
        // chose, whose order Start next follows.
        let chosen = self.board
        let ownLanes = shownView == .map && (lanes ?? ordering.lanes) != .missions
        let whole = ownLanes ? board(showing: shown, lanes: .missions) : chosen
        let board = searched(whole)
        let upNext = ownLanes ? searched(chosen) : board
        let naming = PullRequestsPage.namingRepositories(on: whole, items: store.items)
        VStack(spacing: 0) {
            PageHeader(title: "My Work", subtitle: subtitle) {
                PageRefreshStatus(page: .pullRequests, withSprint: showsWork)
                if ordering.isOn {
                    MyWorkViewPicker(order: ordering, shown: view)
                }
                if shownView == .map {
                    MapGroupingPicker(order: ordering, shown: grouping)
                } else {
                    BoardLanesPicker(order: ordering, shown: lanes)
                }
            }
            showPicker(board)
            // What a move to another sprint is doing, or did, under Show, with the header: in sight wherever the page is
            // scrolled, as the cards you move from are far below the header.
            if moves.state != nil || moves.finding != nil {
                SprintMoveLine(moves: moves) {
                    Task {
                        if let found = await moves.retryFinding() { proposal = found }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 14)
                .padding(.trailing, 20)
                .padding(.bottom, 10)
            }
            // What a change of a work item's state is doing, or did, as you moved its card on the Board, or chose it in its
            // menus or its details, there too.
            if states.line != nil {
                StateChangeLine(changes: states)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 14)
                    .padding(.trailing, 20)
                    .padding(.bottom, 10)
            }
            // One split, whichever details show, so that the Board keeps its place as you click from one kind to the other.
            let detailsShown = shownDetails
            DetailsSplit(
                showsDetails: detailsShown.showsAny,
                preferredWidth: detailsShown.workItem != nil ? $settings.sprintDetailsWidth : $settings.pullRequestDetailsWidth,
                listRoomGrowsWithText: true
            ) {
                content(board, upNext: upNext, naming: naming, done: mapDone(whole, searched: board))
            } details: {
                // A pull request's, or one linked to a work item's, shows its mission's lane here.
                Group {
                    if detailsShown.workItem != nil {
                        WorkItemDetailsPanel()
                    } else {
                        PullRequestDetailsPanel()
                    }
                }
                .environment(\.isOnMyWork, true)
            }
        }
        .confirmationDialog(
            proposal.map(SprintMoveText.title) ?? "", isPresented: Binding(get: { proposal != nil }, set: { if !$0 { proposal = nil } }),
            presenting: proposal
        ) { proposal in
            Button(SprintMoveText.confirm(proposal)) { Task { await moves.move(proposal) } }
            Button("Cancel", role: .cancel) {}
        } message: { proposal in
            Text(SprintMoveText.message(proposal))
        }
    }

    /// What the Board shows, on a row of its own under the header, with the Board's search at its end: in the header, its
    /// three choices, which have no symbols to shrink to, took the title's and the subtitle's room in a narrow window. Where
    /// the row is too narrow for Show's label beside the search, as in the narrowest window with larger text, it goes
    /// without, then with a smaller control, which keeps every word.
    private func showPicker(_ board: PullRequestBoard?) -> some View {
        HStack(spacing: 12) {
            ViewThatFits(in: .horizontal) {
                showRow(label: true)
                showRow(label: false)
                showRow(label: false).controlSize(.small)
            }
            // Show takes the room it needs first, the search what's left, up to its own width.
            .layoutPriority(1)
            if board != nil {
                searchField(board)
                    .frame(minWidth: 150 * textScale, idealWidth: 260 * textScale, maxWidth: 260 * textScale)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 18)
        .padding(.trailing, 24)
        .padding(.bottom, 10)
        .contentShape(Rectangle())
        .gesture(WindowDragGesture())
    }

    /// The Board's search (`BoardSearch`): ⌘F, or a click on its magnifier, gives it the keyboard; Escape clears it, as its ✕
    /// does, then leaves it; Return takes the keyboard to the first card that matches, as Show Them does. While you search,
    /// it says how many cards match, and how many it shows as related to them.
    private func searchField(_ board: PullRequestBoard?) -> some View {
        HStack(spacing: 5) {
            Button {
                isSearching = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("f", modifiers: .command)
            .help(MyWorkText.searchHelp)
            .accessibilityHidden(true)
            TextField(MyWorkText.searchPrompt, text: $searchText)
                .textFieldStyle(.plain)
                .focused($isSearching)
                .onSubmit {
                    // On the Map with Done off, the first that it shows: not one that's done.
                    let skipsDone = shownView == .map && !(showsDone ?? ordering.mapShowsDone)
                    guard let first = skipsDone ? board?.firstCard(skipping: WorkMapGraph.isDone) : board?.firstCard else { return }
                    // The field lets go of the keyboard, for the card to take it.
                    isSearching = false
                    ordering.revealedCard = first
                }
                .onExitCommand {
                    if searchText.isEmpty { isSearching = false } else { searchText = "" }
                }
                .help(MyWorkText.searchHelp)
                .accessibilityLabel("Search the Board")
                .accessibilityHint(MyWorkText.searchHint)
            if let board, board.search != nil {
                Text(BoardText.matchCount(board.cardCount, related: board.related.count))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear the search")
                .accessibilityLabel("Clear Search")
            }
        }
        .font(size: 12)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.06)))
    }

    /// Show's control, after its label or not.
    private func showRow(label: Bool) -> some View {
        HStack(spacing: 6) {
            if label {
                Text("Show")
                    .font(size: 12)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            SegmentedPicker("Show", selection: Binding(get: { shown }, set: { settings.myWorkShows = $0 }), segments: [
                .init(MyWorkShows.pullRequests, title: "Pull Requests"),
                .init(MyWorkShows.sprintTasks, title: "+ Sprint Tasks"),
                .init(MyWorkShows.allTasks, title: "+ All My Tasks"),
            ])
            .fixedSize()
            .help(MyWorkText.showHelp)
        }
    }

    private var subtitle: String {
        let counts = store.counts
        var parts = [PRGroup.needsYou, .failing, .ready, .toReview].filter { counts[$0] > 0 }.map { "\(counts[$0]) \($0.countLabel(counts[$0]))" }
        if showsWork, let board = sprint.board {
            let left = board.myWork.count
            parts.append(left == 0 ? "Nothing of yours left in \(board.sprint.name)" : "\(left) of yours left in \(board.sprint.name)")
        }
        if !parts.isEmpty { return parts.joined(separator: " · ") }
        return store.hasLoaded ? "Nothing needs you" : "Your pull requests by stage, and what's next"
    }

    // MARK: The Board

    /// The Board, Up Next and each mission's next steps, worked out once each time the page draws, with your sprint work
    /// while it shows it, and your work outside the sprint with + All My Tasks, after the sprint's, even with no sprint
    /// going on. Nil while Pull Request Order is off, as My Work is then.
    private var board: PullRequestBoard? {
        board(showing: shown)
    }

    /// The Board as a choice of Show's has it, in your order (`LaneOrders`), with its lanes, or those you chose.
    private func board(showing shown: MyWorkShows, lanes: BoardLanes? = nil) -> PullRequestBoard? {
        guard ordering.isOn else { return nil }
        let board = ordering.board(kinds: PullRequestsByMission.kinds, lanes: lanes ?? self.lanes ?? ordering.lanes)
        let missions = PullRequestsByMission.missions(ordering.missions)
        guard shown.showsWork, links.isOn else { return board.inYourOrder(ordering.laneOrders, missions: missions) }
        let sprintBoard = sprint.board
        let outside = shown == .allTasks ? self.outside : nil
        guard sprintBoard != nil || outside?.items.isEmpty == false else {
            return board.inYourOrder(ordering.laneOrders, missions: missions)
        }
        let follows = settings.followMerges, now = store.now
        return board.withWork(
            work(in: sprintBoard, outside: outside), missions: missions, stories: sprintBoard?.rows.compactMap(\.parent?.linkRef) ?? [],
            isOut: { ref in MyWorkFacts.isOut(record(of: ref), followsMerges: follows, now: now) }, startPick: ordering.startPick,
            yourOrder: ordering.laneOrders
        )
    }

    /// One of the list's pull requests, as the engine read it.
    private func record(of ref: ItemRef) -> PRRecord? {
        ref.number.flatMap { store.record(for: PRKey(ref.scope, $0)) }
    }

    /// Your sprint work, then your work outside it, as Show Links links them to pull requests.
    private func work(in board: SprintBoard?, outside: OutsideWork?) -> [SprintWork] {
        let me = board?.me ?? ""
        let linked = { (ref: ItemRef) in links.connections(of: ref).map(\.item.ref) }
        let pullRequest = { (key: PRKey) -> MyWorkFacts.KnownPullRequest? in
            if let record = store.record(for: key) { return (record.pullRequest, record.role == .author) }
            return linkedPullRequest(key).map { ($0, !me.isEmpty && $0.author.id == me.lowercased()) }
        }
        let copilotWorks = { (item: WorkItem) in copilot.isOn && copilot.working(on: item) != nil }
        let sprintWork = board.map { MyWorkFacts.work(in: $0, linked: linked, pullRequest: pullRequest, copilotWorks: copilotWorks) } ?? []
        let outsideWork = outside.map {
            MyWorkFacts.work(outside: $0, linked: linked, pullRequest: pullRequest, copilotWorks: copilotWorks)
        } ?? []
        return MyWorkFacts.work(sprint: sprintWork, outside: outsideWork)
    }

    /// The Board as the search shows it, while you search: only the cards that match, by what `MyWorkFacts.searched` finds
    /// each by, with the pull requests' cards related to them; else as it is. A session is called as Show Links' capsules
    /// call it.
    private func searched(_ board: PullRequestBoard?) -> PullRequestBoard? {
        guard let board, let search = BoardSearch(searchText) else { return board }
        let titles = Dictionary(store.items.map { ($0.key.linkRef, $0.title) }, uniquingKeysWith: { first, _ in first })
        let missions = PullRequestsByMission.missions(ordering.missions)
        let title = { (ref: ItemRef) -> String? in
            guard ref.kind == .session else { return titles[ref] ?? ordering.name(of: ref) }
            return links.isDescribed(ref) ? links.describe(ref).label : nil
        }
        return board.matching(search) { item in
            MyWorkFacts.searched(
                item, on: board, title: title, workItem: workItem, linkedWorkItem: linkedWorkItem,
                pullRequest: { store.record(for: $0)?.pullRequest ?? linkedPullRequest($0) },
                linked: { links.connections(of: $0).map(\.item.ref) }, missions: missions, missionTitle: ordering.title(of:)
            )
        }
    }

    /// While the search shows only part of the Map, the cards that are done on the whole board; none otherwise.
    private func mapDone(_ whole: PullRequestBoard?, searched: PullRequestBoard?) -> Set<ItemRef> {
        guard shownView == .map, searched?.search != nil, let whole else { return [] }
        return WorkMap.done(on: whole)
    }

    /// Up Next, the lines about your sprint work and the Board, which the search shows only what matches of.
    /// - Parameters:
    ///   - upNext: the board Up Next comes from: the Board's, with the lanes you chose, while the Map shows.
    ///   - naming: the pull requests whose cards name their repository (`PullRequestBoard.namingRepositories`).
    ///   - done: while the search shows only part of the Map, the cards that are done on the whole board, which the Map
    ///     doesn't count as holding anything back where it leaves them out.
    private func content(
        _ board: PullRequestBoard?, upNext: PullRequestBoard?, naming: Set<ItemRef>, done: Set<ItemRef>
    ) -> some View {
        PageScroll {
            VStack(alignment: .leading, spacing: 18) {
                notices
                if let upNext, store.hasLoaded, !store.items.isEmpty || upNext.startNext != nil {
                    // "2 more ›" scrolls the Board here to its column, from the Map too.
                    UpNextView(
                        upNext: upNext.upNext, order: ordering, startNext: upNext.startNext.map { startNext($0, on: upNext) },
                        startsWork: upNext.showsWork, now: store.now, select: showDetails(of:)
                    ) { stage in
                        if view == nil { ordering.setMyWorkView(.board) }
                        ordering.revealedColumn = stage
                    }
                }
                if shown.showsWork {
                    workLines
                }
                if let board {
                    switch shownView {
                    case .board:
                        PullRequestsByMission(
                            view: .board, ordering: ordering, items: store.items, row: { _, _ in AnyView(EmptyView()) },
                            card: { item, card in boardCard(item, card, board: board, namesRepository: naming.contains(item.key.linkRef)) },
                            isSelected: isSelected, select: select,
                            shownOnTop: shownDetails.pullRequestOnTop, rest: { _ in AnyView(EmptyView()) }, board: board,
                            showByStatus: {
                                settings.pullRequestOrder = .status
                                services.openWindow(.azureDevOpsPullRequests)
                            },
                            now: store.now, work: showsWork ? workContent : nil, saysStoriesNeedShowLinks: shown == .pullRequests
                        )
                    case .map:
                        let missions = PullRequestsByMission.missions(ordering.missions)
                        let backlogs = WorkItemLevels(board: sprint.board)
                        WorkMapView(
                            map: WorkMap(
                                board, missions: missions, state: ordering.mapState, hidden: hidden ?? ordering.mapHidden, done: done,
                                linked: linkedWork(on: board), azureDevOps: Self.lines(of: dependencies.known), work: mapWork,
                                showsOthers: showsWork && (others ?? ordering.mapShowsOthers),
                                showsDone: showsDone ?? ordering.mapShowsDone,
                                parents: Self.parents(of: dependencies.parents), related: Self.related(of: dependencies.related),
                                parentLevel: MapParentLevel.choice(
                                    of: parentLevel ?? ordering.mapParentLevel, among: backlogs.levels.names.count
                                ),
                                level: { ref in anyWorkItem(ref).flatMap(backlogs.level(of:)) }
                            ),
                            grouping: grouping ?? ordering.mapGrouping,
                            missions: missions, order: ordering, content: mapContent(board), shownOthers: others
                        )
                    }
                }
            }
        }
    }

    /// The work items Show Links links to each pull request on the board, for the Map, whatever Show shows: what's said of one
    /// with no card of its own is said of those pull requests' cards. None while Show Links is off.
    private func linkedWork(on board: PullRequestBoard) -> [ItemRef: [ItemRef]] {
        var linked: [ItemRef: [ItemRef]] = [:]
        for ref in board.lanes.flatMap(WorkMap.items(of:)).map(\.ref) where ref.kind.isPullRequest && linked[ref] == nil {
            linked[ref] = links.connections(of: ref).map(\.item.ref).filter { $0.kind == .workItem }
        }
        return linked
    }

    /// The dependencies Azure DevOps links, as lines of the Map between work items.
    static func lines(of dependencies: Set<WorkDependency>) -> Set<MapEdits.Line> {
        Set(dependencies.map { MapEdits.Line(.card($0.before.linkRef), .card($0.after.linkRef)) })
    }

    /// The parents Azure DevOps gives work items, for the Map, by their references.
    static func parents(of parents: [WorkItemKey: WorkItemKey]) -> [ItemRef: ItemRef] {
        Dictionary(parents.map { ($0.key.linkRef, $0.value.linkRef) }, uniquingKeysWith: { first, _ in first })
    }

    /// The work items Azure DevOps links as Related, for the Map, by their references.
    static func related(of related: Set<RelatedWork>) -> Set<MapRelated> {
        Set(related.map { MapRelated($0.first.linkRef, $0.second.linkRef) })
    }

    /// The dependencies lines of the Map between work items are, in Azure DevOps.
    static func dependencies(of lines: [MapEdits.Line]) -> [WorkDependency] {
        lines.compactMap { line in
            guard let before = line.before.ref, let after = line.after.ref, before.kind == .workItem, after.kind == .workItem,
                  let earlier = before.number, let later = after.number
            else { return nil }
            return WorkDependency(WorkItemKey(before.scope, earlier), WorkItemKey(after.scope, later))
        }
    }

    /// A work item as BriefBar reads it now, as its state's menus and a change of it have it (`StateChanges.item`): the
    /// sprint's, anyone's, while something shows the sprint; else whichever changed last of the sprint's, as last read, yours
    /// outside it, one Show Links read and the last one whose state you changed off the sprint's board, as Azure DevOps
    /// answered, as a task of yours outside the sprint once it's done, with the hours left the sprint or yours outside it
    /// last read, which Show Links doesn't read. So what the Map shows of it, and whether Done leaves it out, is what its
    /// state's menu changes it from.
    private func anyWorkItem(_ ref: ItemRef) -> WorkItem? {
        guard ref.kind == .workItem, let id = ref.number else { return nil }
        return states.item(WorkItemKey(ref.scope, id))
    }

    /// Whether a work item is yours: assigned to you, as the sprint or your pull requests have you (`MyWorkFacts.isAssigned`),
    /// or one of yours outside the sprint.
    private func isYours(_ item: WorkItem) -> Bool {
        MyWorkFacts.isAssigned(item, board: sprint.board, records: store.records)
            || outside?.items.contains { $0.key == item.key } == true
    }

    /// What the Map knows of a work item its Board doesn't have: whether it holds nothing back, resolved, done or removed,
    /// and whether it's yours.
    private func mapWork(_ ref: ItemRef) -> MapWorkItem? {
        anyWorkItem(ref).map { item in MapWorkItem(ref: ref, isDone: Self.isDone(item), isYours: isYours(item)) }
    }

    /// Whether a work item holds nothing back on the Map: resolved, done or removed.
    static func isDone(_ item: WorkItem) -> Bool {
        ![.proposed, .inProgress].contains(item.category)
    }

    /// How a work item's node looks: its state, its type, ID, state and title, and whose it is where it isn't yours.
    private func mapFace(_ item: WorkItem) -> WorkMapFace {
        let owner = isYours(item) ? nil : item.assignedTo?.firstName ?? WorkMapText.unassigned
        return WorkMapFace(
            label: "\(item.type) \(item.id)", title: item.title, state: item.state, symbol: item.typeSymbol, color: item.typeColor,
            owner: owner, stateSymbol: item.stateSymbol, stateColor: item.stateColor,
            isTask: item.type.caseInsensitiveCompare("Task") == .orderedSame
        )
    }

    /// + Task's search: the sprint's work items, anyone's, then yours outside it, whose ID, title or assignee has each word
    /// you type, or that a link you paste points to; and any by its ID, from Azure DevOps.
    private var mapFinder: WorkMapFinder {
        WorkMapFinder(
            search: { text in
                guard let search = BoardSearch(text) else { return [] }
                let sprintItems = sprint.board?.rows.flatMap { ($0.parent.map { [$0] } ?? []) + $0.tasks } ?? []
                var seen: Set<WorkItemKey> = []
                return (sprintItems + (outside?.items ?? []))
                    .filter { $0.category != .removed && seen.insert($0.key).inserted }
                    .filter { item in
                        let names = ["\(item.type) \(item.id)", item.title, item.assignedTo?.name].compactMap { $0 }
                        return search.matches(BoardSearch.Card(refs: [item.linkRef], names: names))
                    }
                    .map { WorkMapFound(ref: $0.linkRef, face: mapFace($0), isDone: Self.isDone($0)) }
            },
            lookUp: store.mode == .live ? { id in await lookUpWork(id) } : nil
        )
    }

    /// A work item by its ID, in the sprint's organization, as Azure DevOps has it: one GET. Nil for none, or one you can't see.
    private func lookUpWork(_ id: Int) async -> WorkMapFound? {
        guard let organization = sprint.board?.team.organization ?? outside?.items.first?.organization else { return nil }
        let address = ADOEndpoint.workItems(organization: organization, ids: [id], fields: WorkLinks.workItemFields)
        guard let dto = try? await store.client.get(address, as: ADOList<ADOWorkItem>.self).value.first(where: { $0.id == id }) else {
            return nil
        }
        let item = WorkItem(organization: organization, project: dto.fields.teamProject ?? "", dto)
        return WorkMapFound(ref: item.linkRef, face: mapFace(item), isDone: Self.isDone(item))
    }

    /// What links on the Map do in Azure DevOps, with your sprint work on it: link or take away what a line stands for, one
    /// change at a time, saying how it went at the top of the Map.
    private var mapLinking: WorkMapAzureDevOps {
        WorkMapAzureDevOps(
            held: dependencies.held,
            link: { lines, words in Task { await dependencies.link(Self.dependencies(of: lines), words: words) } },
            unlink: { lines, words in Task { await dependencies.unlink(Self.dependencies(of: lines), words: words) } },
            line: dependencies.line == nil ? nil : AnyView(MapDependencyLine(changes: dependencies))
        )
    }

    /// What the Map draws of the Board's cards: a pull request's node has its card's menu and words, and names the work items
    /// of yours it's for; a work item's, its state, which, as on the Sprint page, is a menu of the states it can be put in
    /// with Make Changes in Azure DevOps on, its type, ID, state and title, and whose it is where it isn't yours. One the Board
    /// has no card for, someone else's or one you added, has Show Details, Open in Azure DevOps and State in its menu too.
    private func mapContent(_ board: PullRequestBoard) -> WorkMapContent {
        let byRef = Dictionary(store.items.map { ($0.key.linkRef, $0) }, uniquingKeysWith: { first, _ in first })
        return WorkMapContent(
            card: { card in byRef[card.ref].map { boardCard($0, card, board: board, namesRepository: false) } },
            work: showsWork ? workContent : nil,
            face: { ref in anyWorkItem(ref).map(mapFace) },
            workOf: { ref in
                let names = (board.workOfPullRequests[ref] ?? []).map { ref in
                    workItem(ref).map { "\($0.type) \($0.id)" } ?? ref.shortOrderLabel
                }
                return names.isEmpty ? nil : names.joined(separator: ", ")
            },
            place: { ref in byRef[ref].flatMap { $0.repository.isEmpty ? nil : $0.repository } },
            laneTitle: { kind in
                switch kind {
                case .mission(let key): UpNextView.missionTitle(key, order: ordering)
                case .story(let ref): sprintItem(ref)?.title ?? ref.shortOrderLabel
                case .reviews: BoardText.reviews
                case .notInAMission: "Not in a mission"
                case .all: ""
                }
            },
            isSelected: { ref in
                ref.kind == .workItem ? shownDetails.workItem?.linkRef == ref : shownDetails.pullRequest?.key.linkRef == ref
            },
            select: { ref in
                if ref.kind == .workItem {
                    if let item = anyWorkItem(ref) { showDetails(of: item) }
                } else {
                    showDetails(of: ref)
                }
            },
            related: board.related,
            showBoard: { ordering.setMyWorkView(.board) },
            ask: { question, target in await askAboutMap(question, target, byRef: byRef) },
            asksSessions: copilot.canSend && copilot.isOn,
            find: showsWork ? mapFinder : nil,
            azureDevOps: showsWork ? mapLinking : nil,
            state: { ref in
                anyWorkItem(ref).map { item in AnyView(StateSymbol(item: item, size: 12) { showDetails(of: item) }) }
            },
            workItem: { ref in
                anyWorkItem(ref).map { item in
                    WorkMapWorkItemMenu(
                        menu: AnyView(Group {
                            Button("Show Details") { showDetails(of: item) }
                            Button("Open in Azure DevOps") { sprint.open(item) }
                            StateMenuItems(item: item)
                        }),
                        actions: AnyView(StateActions(item: item))
                    )
                }
            },
            glances: { ref in mapGlances(ref) },
            parentLevels: WorkItemLevels(board: sprint.board).levels.names
        )
    }

    /// What a node of the Map says at a glance: a pull request's, from what the engine read of it; a work item's, with where
    /// it is for one of yours outside the sprint, as its card says it, from what it was read with.
    private func mapGlances(_ ref: ItemRef) -> [MapGlance] {
        guard ref.kind == .workItem else { return record(of: ref)?.glances ?? [] }
        guard let item = anyWorkItem(ref) else { return [] }
        let place = outside.flatMap { outside in outside.items.first { $0.key == item.key }.flatMap(outside.place(of:)) }
        return item.glances(place: place)
    }

    /// ✨ Ask Copilot on the Map: the prompt, with the links of what's there, sent to a session of the mission or a fork of it,
    /// or copied for a new one; what it did, to say under the band.
    private func askAboutMap(_ question: WorkMapQuestion, _ target: WorkMapAsk, byRef: [ItemRef: PRSnapshot]) async -> String {
        let prompt = WorkMapPrompt.prompt(question) { ref in
            if let item = byRef[ref] { return WorkMapPrompt.Described(label: ref.shortOrderLabel, title: item.title, link: item.url) }
            if let item = anyWorkItem(ref) {
                return WorkMapPrompt.Described(label: "\(item.type) \(item.id)", title: item.title, link: item.webURL)
            }
            return nil
        }
        let (session, forking): (ItemRef?, Bool) = switch target {
        case .copy: (nil, false)
        case .session(let ref): (ref, false)
        case .fork(let ref): (ref, true)
        }
        guard let session else {
            ThisMac.copy(prompt)
            return "Copied a prompt for a new session: paste it in one, and what it tells BriefBar shows here."
        }
        return await copilot.askAboutMap(prompt, session: session.id, forking: forking)
    }

    /// A pull request's card, naming the work items of yours it's for while the Board shows your sprint work, each with the
    /// board's other pull requests for it, "Task 5152 with !4116"; in Merged then, what keeps it there; and its repository
    /// where its lane mixes them.
    private func boardCard(_ item: PRSnapshot, _ card: BoardCard, board: PullRequestBoard, namesRepository: Bool) -> BoardCardContent {
        let items = (board.workOfPullRequests[card.ref] ?? []).map { ref in (ref: ref, item: workItem(ref)) }
        let names = items.map { named in
            named.item.map { MyWorkText.mention($0, place: outside?.place(of: $0)) } ?? named.ref.shortOrderLabel
        }
        let work = zip(items, names).map { named, name in
            MyWorkText.mention(name, with: board.pullRequests(for: named.ref, besides: card.ref), near: card.ref)
        }
        var held: String?
        if board.showsWork, card.stage == .merged, !board.completed.contains(card.ref) {
            let open = zip(items, names).filter { named, _ in named.item?.isDone != true }.map { _, name in name }
            held = MyWorkFacts.held(store.record(for: item.key), open: open, followsMerges: settings.followMerges, now: store.now)
        }
        let named = Set(items.map(\.ref))
        return PullRequestBoardCard.content(
            item, card, store: store, ordering: ordering, lanes: lanes ?? ordering.lanes, work: work, held: held,
            namesRepository: namesRepository, named: named,
            links: LinkCapsules.spoken(item.key.linkRef, excluding: named, links: links)
        ) {
            select(item)
        }
    }

    // MARK: Your sprint work

    private var workContent: BoardWorkContent {
        BoardWorkContent(
            card: { task in workItem(task.ref).map { taskCard(task, item: $0) } },
            story: { ref, isFinished in AnyView(storyHeader(ref, isFinished: isFinished)) },
            isSelected: { ref in shownDetails.workItem?.linkRef == ref },
            select: { ref in if let item = workItem(ref) { showDetails(of: item) } },
            states: boardStates(of:),
            setState: { task, state, done in
                guard let item = workItem(task.ref) else { return done(false) }
                Task { done(await states.change(item, to: state)) }
            }
        )
    }

    /// What moving a work item's card does to its state: it goes in the state of the column you move it to, with Make Changes
    /// in Azure DevOps on, whether it's in the sprint or one of yours outside it (`StateChanges.boardStates(for:)`); one whose
    /// type's states BriefBar doesn't know stays, saying why, as one of yours outside the sprint with no sprint going on,
    /// whose team's process says them.
    private func boardStates(of task: BoardTask) -> BoardTaskStates {
        if let item = workItem(task.ref), let known = states.boardStates(for: item) { return known }
        guard task.work.isOutside, sprint.board == nil else { return .fixed(BoardText.workStays) }
        return .fixed(MyWorkText.noSprintState)
    }

    /// A work item in the sprint.
    private func sprintItem(_ ref: ItemRef) -> WorkItem? {
        sprint.board?.rows.lazy.flatMap { ($0.parent.map { [$0] } ?? []) + $0.tasks }.first { $0.linkRef == ref }
    }

    /// A work item in the sprint, or one of yours outside it while it shows them.
    private func workItem(_ ref: ItemRef) -> WorkItem? {
        sprintItem(ref) ?? outside?.items.first { $0.linkRef == ref }
    }

    /// A work item's card: its menu as on the Sprint page, with Make Next in To start, and State, with Make Changes in Azure
    /// DevOps on, for one in the sprint or of yours outside it; a pull request in it shows over the work item's details, as
    /// there. One outside the sprint says where it is, which, with that setting on, is a menu that moves it to the sprint
    /// going on or the next, as its own menu does.
    private func taskCard(_ task: BoardTask, item: WorkItem) -> BoardCardContent {
        let place = outside?.place(of: item)
        let movable = moves.canMove(item) || moves.undoable?.key == item.key
        let placeHelp: String? = if movable, let place {
            SprintMoveText.placeHelp(place, inNextSprint: moves.isInNextSprint(item))
        } else if sprint.board != nil, !settings.makesChanges {
            SprintMoveText.turnOnHelp
        } else {
            nil
        }
        return BoardCardContent(
            view: AnyView(MyWorkTaskCard(
                item: item, task: task, place: place, moveMenu: movable ? AnyView(moveItems(item)) : nil, placeHelp: placeHelp
            )),
            menu: AnyView(Group {
                Button("Show Details") { showDetails(of: item) }
                Button("Open in Azure DevOps") { sprint.open(item) }
                WorkItemOpenItems(item: item)
                if task.column == .toStart {
                    startPickItem(task)
                }
                CopilotSendMenuItems(item: item)
                StateMenuItems(item: item)
                if movable {
                    Divider()
                    moveItems(item)
                }
                LinkMenuItems(item.linkRef)
            }
            .environment(\.itemNavigation, ItemNavigation(trail: [item.linkRef]) { showPage($0, over: item) })),
            label: "\(item.type) \(item.id) \(item.title)",
            details: [BoardText.why(task, state: item.state, type: item.type)] + (place.map { [$0] } ?? []),
            actions: AnyView(Group {
                StateActions(item: item)
                if movable { moveItems(item) }
            })
        )
    }

    /// Make Next, for a work item in To start, or Let BriefBar Choose Next, for the one you chose for Start next.
    @ViewBuilder
    private func startPickItem(_ task: BoardTask) -> some View {
        if ordering.startPick == task.ref {
            Button("Let BriefBar Choose Next") { ordering.letBriefBarChooseStart() }
        } else {
            Button("Make Next") { ordering.pickStart(task.ref) }
        }
    }

    /// What moves a work item of yours to another sprint, as its place line's menu, its card's and Start next's have it:
    /// Undo, while it's the one you moved last; then Move to the sprint going on, and to the next, but for one in it already,
    /// as BriefBar read it within the hour, which ask first.
    @ViewBuilder
    private func moveItems(_ item: WorkItem) -> some View {
        if let undo = moves.undoable, undo.key == item.key {
            Button("Undo: Move Back to \(SprintMoveText.menuPlace(undo.fromName))") { Task { await moves.undo() } }
                .disabled(moves.isBusy)
        }
        if moves.canMove(item) {
            if let current = moves.currentSprint {
                Button("Move to \(current)…") { proposal = moves.propose(item) }
                    .disabled(moves.isBusy)
            }
            if !moves.isInNextSprint(item) {
                Button("Move to Next Sprint…") { proposeNext(item) }
                    .disabled(moves.isBusy)
            }
        }
    }

    /// Move to Next Sprint…: asks you to confirm once your team's next sprint is known, which is read now unless it was
    /// within the hour.
    private func proposeNext(_ item: WorkItem) {
        Task {
            if let found = await moves.proposeNext(item) { proposal = found }
        }
    }

    /// Start next's slot, with what it says of each work item it has, and its card's menu.
    private func startNext(_ next: StartNext, on board: PullRequestBoard) -> StartNextContent {
        StartNextContent(
            next: next,
            name: { task in workItem(task.ref).map { "\($0.type) \($0.id) \($0.title)" } ?? task.ref.shortOrderLabel },
            why: { task in
                guard let item = workItem(task.ref) else { return "" }
                let why = BoardText.why(task, state: item.state, type: item.type)
                return outside?.place(of: item).map { "\(why) · \($0)" } ?? why
            },
            lane: { task in laneTitle(of: task, on: board) },
            menu: { task in workItem(task.ref).map { taskCard(task, item: $0).menu } ?? AnyView(EmptyView()) },
            select: { ref in if let item = workItem(ref) { showDetails(of: item) } }
        )
    }

    /// Where a work item's card is, as Start next says: its mission's name, its story's title, or that it's in no mission.
    private func laneTitle(of task: BoardTask, on board: PullRequestBoard) -> String {
        if let lane = board.lanes.first(where: { $0.tasks.contains { $0.ref == task.ref } }) {
            switch lane.kind {
            case .mission(let key): return UpNextView.missionTitle(key, order: ordering)
            case .story(let ref): return sprintItem(ref)?.title ?? ref.shortOrderLabel
            case .reviews, .notInAMission, .all: break
            }
        }
        // With Lanes: None, where its mission or story would be.
        if let story = task.work.story, story != task.ref {
            if let mission = ordering.missions.first(where: { $0.story?.ref == story }) { return ordering.title(of: mission) }
            if let item = sprintItem(story) { return item.title }
        }
        return "Not in a mission"
    }

    /// A story's lane's header, for a story with no mission: its type, title and number, which show its details, and, until
    /// its work is all resolved or done (`BoardLane.isFinishedStory`), that its pull requests aren't on your board yet.
    private func storyHeader(_ ref: ItemRef, isFinished: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let story = sprintItem(ref) {
                TypeBadge(item: story, size: 18)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                Button { showDetails(of: story) } label: {
                    Text(story.title)
                        .font(size: 15, weight: .semibold)
                        .multilineTextAlignment(.leading)
                }
                .buttonStyle(.plain)
                .help("Show its details")
                .accessibilityAddTraits(.isHeader)
                Text(verbatim: "\(story.type) \(story.id)" + (isFinished ? "" : " · no pull requests on your board yet"))
                    .font(size: 12)
                    .foregroundStyle(.secondary)
            } else {
                Text(ref.shortOrderLabel)
                    .font(size: 15, weight: .semibold)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .padding(.horizontal, 4)
    }

    /// What + Sprint Tasks and + All My Tasks need, or what's in the way: Show Links, which puts work items with their pull
    /// requests; and the sprint, while it's read, when it can't be, above the cards read before, as on the Sprint page, or
    /// when there's none. Then how many of your tasks and bugs aren't in the sprint: under the sprint's problem too, and with
    /// no sprint going on, once they've been looked for, as they are for a team you chose.
    @ViewBuilder
    private var workLines: some View {
        if !links.isOn {
            SprintTasksNeedShowLinks(links: links)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if let problem = sprint.problem {
                    ProblemView(problem: problem) { store.signIn(for: problem) }
                } else if sprint.board == nil {
                    noSprintLine
                }
                if let board = sprint.board {
                    outsideLine(sprint: board.sprint.name)
                } else if let outside, outside.readAt != nil || outside.problem != nil {
                    outsideLine(sprint: nil)
                }
            }
        }
    }

    /// While the sprint is read, or when there's none.
    private var noSprintLine: some View {
        HStack(spacing: 8) {
            if sprint.isRefreshing || !sprint.hasLoaded {
                ProgressView().controlSize(.small)
                Text("Reading your sprint…")
            } else {
                Image(systemName: "calendar.badge.exclamationmark")
                Text(sprint.teams.isEmpty
                    ? "No sprint to show: you're not on a team in the organizations BriefBar watches."
                    : "No sprint to show: this team has none with today's date. Choose another on the Sprint page.")
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(size: 12)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
    }

    /// How many of your tasks and bugs aren't in the sprint, or are open with none going on.
    private func outsideLine(sprint name: String?) -> some View {
        OutsideSprintLine(outside: outside, sprint: name, showsThem: shown == .allTasks) {
            showOutside()
        }
    }

    /// Show Them: + All My Tasks, with the Board at the first of them, which takes the keyboard's focus, its column opened for
    /// the moment where it's folded. A search that would hide it is cleared.
    private func showOutside() {
        let card = outside.flatMap { outside in board(showing: .allTasks).flatMap { MyWorkFacts.card(of: outside, on: $0) } }
        settings.myWorkShows = .allTasks
        searchText = ""
        if let card { ordering.revealedCard = card }
    }

    // MARK: Selection

    /// Shows a pull request's details from Up Next, which shows only those the list has.
    private func showDetails(of ref: ItemRef) {
        if let item = store.items.first(where: { $0.key.linkRef == ref }) { select(item) }
    }

    /// Shows a pull request's details, in place of a work item's.
    private func select(_ item: PRSnapshot) {
        withAnimation(.easeOut(duration: 0.2)) {
            showsWorkItem = false
            workItemDetails.close()
            pullRequestDetails.show(item)
        }
    }

    /// Shows a work item's details, in place of a pull request's.
    private func showDetails(of item: WorkItem) {
        withAnimation(.easeOut(duration: 0.2)) {
            showsWorkItem = true
            pullRequestDetails.close()
            workItemDetails.show(item)
        }
    }

    /// Shows a pull request linked to a work item over the work item's details, as the Sprint page does: whether it could.
    private func showPage(_ ref: ItemRef, over item: WorkItem) -> Bool {
        guard ref.kind != .workItem else { return false }
        withAnimation(.easeOut(duration: 0.2)) {
            showsWorkItem = true
            pullRequestDetails.close()
            _ = workItemDetails.show(page: ref, over: item)
        }
        return true
    }

    private func isSelected(_ item: PRSnapshot) -> Bool {
        shownDetails.pullRequest?.key == item.key
    }

    @ViewBuilder
    private var notices: some View {
        if let problem = store.problem {
            ProblemView(problem: problem) { store.signIn() }
        }
        if store.mode == .live && settings.organizations.isEmpty && store.items.isEmpty {
            OrganizationsPlaceholder()
        } else if store.isLoading && store.problem == nil {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Loading your pull requests…")
                    .font(style: .body)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
        }
    }
}

/// + Sprint Tasks or + All My Tasks while Show Links is off: BriefBar puts your work with its pull requests only through
/// their links, never by their states, so it shows none of it until then. Turn On… shows its setting.
private struct SprintTasksNeedShowLinks: View {
    @ObservedObject var links: Links

    @LocalState private var showsSetting = false

    static let text = "Your tasks show here with Show Links: BriefBar puts each with its pull requests only through their links."

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "link")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(Self.text)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Turn On…") { showsSetting = true }
                .buttonStyle(.borderless)
                .popover(isPresented: $showsSetting, arrowEdge: .bottom) {
                    LinksSetting(links: links, isBrief: true)
                        .padding(16)
                        .frame(width: 320)
                }
        }
        .font(size: 12)
        .padding(.horizontal, 4)
    }
}

/// How many of your open tasks and bugs aren't in the sprint, under My Work's header with + Sprint Tasks or + All My Tasks, so
/// that one left in an older sprint, or in none, is noticed: with + Sprint Tasks, Show Them shows them, with + All My Tasks,
/// whose cards say where each is. With no sprint going on, how many are open. While they're read for the first time, it says
/// so; when they can't be, why.
private struct OutsideSprintLine: View {
    let outside: OutsideWork?
    /// The sprint's name; nil with none going on.
    let sprint: String?
    /// + All My Tasks shows them on the Board.
    let showsThem: Bool
    /// Shows them: + All My Tasks, with the Board at the first of them.
    let show: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let outside, let problem = outside.problem {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(MyWorkText.outsideProblem(problem, sprint: sprint))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let outside, outside.readAt != nil {
                Image(systemName: outside.count == 0 ? "checkmark.circle" : "calendar")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(MyWorkText.outside(
                    tasks: outside.count - outside.bugCount, bugs: outside.bugCount, sprint: sprint, partial: outside.isPartial
                ))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                if !showsThem, outside.count > 0 {
                    Button("Show Them", action: show)
                        .buttonStyle(.borderless)
                        .help("Show them on the Board: + All My Tasks")
                        .accessibilityHint("Shows them on the Board: + All My Tasks")
                }
            } else {
                ProgressView().controlSize(.small)
                Text(MyWorkText.lookingOutside(sprint: sprint))
                    .foregroundStyle(.secondary)
            }
        }
        .font(size: 12)
        .padding(.horizontal, 4)
    }
}

/// What became of moving a work item of yours to another sprint, or of looking for your team's next sprint for it, under My
/// Work's header, under Show, where it stays as the page scrolls: while it's on its way; once it moved, with Undo, while
/// it's where it went; why it didn't, with Try Again where it may help; each with ✕, but while it's on its way.
private struct SprintMoveLine: View {
    @ObservedObject var moves: SprintMoves
    /// Try Again, for your team's sprints that couldn't be read: they're read again, and the move asks you to confirm it.
    let findAgain: () -> Void

    var body: some View {
        if let finding = moves.finding {
            line {
                switch finding {
                case .reading(let name):
                    ProgressView().controlSize(.small)
                    words(SprintMoveText.finding(name))
                case .failed(let name, _, let problem):
                    symbol("exclamationmark.triangle")
                    words(SprintMoveText.findFailed(name, problem))
                    Button("Try Again", action: findAgain)
                        .buttonStyle(.borderless)
                    dismiss
                case .none(let current):
                    symbol("calendar.badge.exclamationmark")
                    words(SprintMoveText.noNextSprint(after: current))
                    dismiss
                case .already(let name, let sprint):
                    symbol("calendar.badge.checkmark")
                    words(SprintMoveText.already(name, in: sprint))
                    dismiss
                }
            }
        } else if let state = moves.state {
            line {
                switch state {
                case .sending(let move):
                    ProgressView().controlSize(.small)
                    words(SprintMoveText.sending(move))
                case .moved(let move):
                    symbol("checkmark.circle")
                    words(SprintMoveText.moved(move))
                    if moves.undoable == move {
                        Button("Undo") { Task { await moves.undo() } }
                            .buttonStyle(.borderless)
                            .help("Move \(move.name) back to \(SprintMoveText.place(move.fromName))")
                    }
                    dismiss
                case .failed(let move, let problem):
                    symbol("exclamationmark.triangle")
                    words(SprintMoveText.failed(move) + " " + problem.sentence(.setIteration))
                    if SprintMoves.retries(problem) {
                        Button("Try Again") { Task { await moves.retry() } }
                            .buttonStyle(.borderless)
                    }
                    dismiss
                case .outdated(let move):
                    symbol("exclamationmark.triangle")
                    words(SprintMoveText.outdated(move))
                    dismiss
                }
            }
        }
    }

    private func line(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            content()
        }
        .font(size: 12)
        .padding(.horizontal, 4)
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
    }

    private func words(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var dismiss: some View {
        Button {
            moves.dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(size: 9, weight: .bold)
        }
        .buttonStyle(.borderless)
        .help("Dismiss")
        .accessibilityLabel("Dismiss")
    }
}

/// What My Work says of your work outside the sprint.
enum MyWorkText {
    /// Show's tooltip.
    static let showHelp = "+ Sprint Tasks: your sprint work on the Board too, what hasn't started in To start. + All My Tasks: your "
        + "open tasks and bugs outside the sprint too, each saying where it is. They need Show Links."

    /// The search's field while it's empty.
    static let searchPrompt = "Search by ID or name"

    /// The search's tooltip.
    static let searchHelp = "Show only the cards that match: a task's or a pull request's ID, or words of its name, its "
        + "mission's or story's, its repository's or branch's, or its Copilot sessions'; and, faded, the other pull requests "
        + "for the same work item. ⌘F searches, Return goes to the first card that matches, Escape clears it"

    /// What VoiceOver says the search does.
    static let searchHint = "Shows only the Board's cards that match, by ID or name, repository, branch or session, and the "
        + "pull requests related to them. Return goes to the first that matches, and Escape clears it"

    /// Why moving a card of your work outside the sprint doesn't change its state with no sprint going on: its type's states
    /// come with the sprint, from the team's process.
    static let noSprintState = "With no sprint going on, change its state in Azure DevOps"

    /// How many of your open tasks and bugs aren't in the sprint, by their types: "5 tasks and 1 bug of yours aren't in Sprint
    /// 42.", "1 task of yours isn't in Sprint 42.", "All your open tasks and bugs are in Sprint 42."; with no sprint going on
    /// (nil), how many are open: "5 tasks and 1 bug of yours are open.", "You have no open tasks or bugs."; "At least" before a
    /// count when Azure DevOps listed only some of what's assigned to you.
    static func outside(tasks: Int, bugs: Int, sprint: String?, partial: Bool) -> String {
        guard tasks + bugs > 0 else {
            if partial {
                let found = sprint.map { "is outside \($0)" } ?? "is an open task or bug"
                return "None of the work items Azure DevOps listed as yours \(found): it lists 500 at most."
            }
            return sprint.map { "All your open tasks and bugs are in \($0)." } ?? "You have no open tasks or bugs."
        }
        let counts = [(tasks, "task", "tasks"), (bugs, "bug", "bugs")].filter { $0.0 > 0 }.map { count, one, many in
            "\(count) \(count == 1 ? one : many)"
        }
        let one = tasks + bugs == 1
        let verb = if let sprint { "\(one ? "isn't" : "aren't") in \(sprint)" } else { one ? "is open" : "are open" }
        return "\(partial ? "At least " : "")\(counts.joined(separator: " and ")) of yours \(verb)."
    }

    /// A work item of yours on a pull request's card: "Task 5112"; with where it is, for one outside the sprint, "Task 5181
    /// (Sprint 41)" or "Task 4870 (no sprint)".
    static func mention(_ item: WorkItem, place: String?) -> String {
        let name = "\(item.type) \(item.id)"
        guard let place else { return name }
        return "\(name) (\(place == OutsideWork.noSprint ? "no sprint" : place))"
    }

    /// The same, with the Board's other pull requests for it, as one changed in several repositories has: "Task 5152 with
    /// !4116", "Task 5152 with !4116 and !4117"; as it is with none.
    /// - Parameter ref: the pull request whose card names it, beside which the others are named.
    static func mention(_ name: String, with others: [ItemRef], near ref: ItemRef) -> String {
        others.isEmpty ? name : "\(name) with \(OrderText.list(others, near: ref))"
    }

    /// While your work outside the sprint is read for the first time: "Looking for your tasks and bugs outside Sprint 42…".
    static func lookingOutside(sprint: String?) -> String {
        sprint.map { "Looking for your tasks and bugs outside \($0)…" } ?? "Looking for your open tasks and bugs…"
    }

    /// Why your work outside the sprint couldn't be read: "Couldn't look for your tasks and bugs outside Sprint 42. Azure
    /// DevOps answered with HTTP 500."
    static func outsideProblem(_ problem: String, sprint: String?) -> String {
        let what = sprint.map { "your tasks and bugs outside \($0)" } ?? "your open tasks and bugs"
        return "Couldn't look for \(what). \(problem)"
    }
}

/// A work item's card on My Work's Board: its type and number, its title, on two lines at most, why it's where it is, where it
/// is when it's outside the sprint, which can be a menu that moves it to another sprint, and the task you sent to Copilot on
/// it.
struct MyWorkTaskCard: View {
    let item: WorkItem
    let task: BoardTask
    /// Its iteration, such as "Sprint 38", or "No sprint", for one of yours outside the sprint (`OutsideWork.place`).
    var place: String? = nil
    /// What its place's menu offers, which moves it to another sprint (`SprintMoves`); nil where it can't move.
    var moveMenu: AnyView? = nil
    /// Its place's tooltip: where it's a menu, where it is and what the menu does; otherwise how to turn on what moves it.
    var placeHelp: String? = nil

    @EnvironmentObject private var copilot: CopilotTasksStore
    @Environment(\.textScale) private var textScale

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Image(systemName: item.typeSymbol)
                    .foregroundStyle(item.typeColor)
                Text(verbatim: "\(item.type) \(item.id)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .font(size: 11.5, weight: .semibold)
            Text(item.title)
                .font(size: 13, weight: .semibold)
                .lineLimit(2)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
            Text(BoardText.why(task, state: item.state, type: item.type))
                .font(size: 11.5)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let place {
                if let moveMenu {
                    // Rounded as a capsule is on one line; a long iteration's name wraps in it, which keeps its number, rather
                    // than widening the card.
                    let shape = RoundedRectangle(cornerRadius: 8.5 * textScale, style: .continuous)
                    Menu {
                        moveMenu
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Image(systemName: "calendar")
                            Text(place)
                                .fixedSize(horizontal: false, vertical: true)
                            MenuChevron()
                        }
                        .font(size: 11.5)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(shape.fill(Color.secondary.opacity(0.12)))
                        .overlay(shape.strokeBorder(Color.secondary.opacity(0.45), lineWidth: 1))
                        .contentShape(shape)
                    }
                    .labelMenuStyle()
                    .fixedSize(horizontal: false, vertical: true)
                    .help(placeHelp ?? "")
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Image(systemName: "calendar")
                        Text(place)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(size: 11.5)
                    .foregroundStyle(.secondary)
                    .help(placeHelp ?? "")
                }
            }
            // The send that works on it, which its why line names, else the latest.
            if copilot.isOn, let entry = copilot.working(on: item) ?? copilot.latest(for: item) {
                CopilotRunBadge(entry: entry)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
