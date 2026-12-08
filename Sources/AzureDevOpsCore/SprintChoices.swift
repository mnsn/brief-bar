import BriefBarCore
import Foundation

// What the Sprint page shows besides the team's current sprint: another of its sprints, chosen from its title's menu or with
// its ‹ ›, and All My Open Work, your open tasks and bugs in every sprint of the team's project, by where they are. Only that
// page's: the sidebar, the widgets, the menu bar, My Work and the command line keep to the current sprint. The engine reads
// them only while a window shows the page (`SprintEngine.setPage`).

/// A team's sprints, past, current and future, as Azure DevOps lists them for it, in the order they come: those with dates by
/// their first day, those without as Azure DevOps lists them, any it says the team is past first, the others last. For the
/// Sprint page's menu and its ‹ ›, read with one GET (`ADOEndpoint.teamIterations`) while a window shows the page.
public struct TeamSprintList: Sendable, Equatable {
    public var sprints: [Sprint]
    /// When it was read.
    public var readAt: Date
    /// Where those without dates that Azure DevOps doesn't say the team is past begin, after those with dates: sprints the
    /// team hasn't reached, though their days aren't known.
    public var laterFrom: Int

    /// - Parameter laterFrom: where those without dates that the team hasn't reached begin; by default, right after the last
    ///   with dates, or after all of them when none has dates.
    public init(sprints: [Sprint], readAt: Date, laterFrom: Int? = nil) {
        self.sprints = sprints
        self.readAt = readAt
        self.laterFrom = min(laterFrom ?? sprints.lastIndex(where: { $0.start != nil }).map { $0 + 1 } ?? sprints.count, sprints.count)
    }

    public init(_ iterations: [ADOIteration], readAt: Date) {
        var past: [Sprint] = []
        var dated: [(sprint: Sprint, day: Int)] = []
        var later: [Sprint] = []
        var seen: Set<String> = []
        for iteration in iterations where seen.insert(iteration.id).inserted {
            let sprint = Sprint(iteration)
            if let day = SprintDay.number(sprint.start) {
                dated.append((sprint, day))
            } else if iteration.attributes?.timeFrame?.lowercased() == "past" {
                past.append(sprint)
            } else {
                later.append(sprint)
            }
        }
        // By their first day; two that start the same day as Azure DevOps lists them.
        let ordered = dated.enumerated().sorted { ($0.element.day, $0.offset) < ($1.element.day, $1.offset) }.map(\.element.sprint)
        self.init(sprints: past + ordered + later, readAt: readAt, laterFrom: past.count + ordered.count)
    }

    /// Where a sprint is among them: by its ID, else by its path, whatever the case of its letters.
    public func index(of sprint: Sprint) -> Int? {
        sprints.firstIndex { $0.id == sprint.id } ?? sprints.firstIndex { OutsideWork.isSamePath($0.path, sprint.path) }
    }

    /// The sprint at an iteration's path, whatever the case of its letters; nil for one it doesn't have.
    public func sprint(at path: String?) -> Sprint? {
        guard let path else { return nil }
        return sprints.first { OutsideWork.isSamePath($0.path, path) }
    }

    /// The sprint before `sprint`, as ‹ goes to it; with none (nil), as when no sprint is going on, the last that's over or
    /// started before today, of those with dates, else of those without that Azure DevOps says the team is past. Nil when
    /// there's none before, or for a sprint it doesn't have.
    public func before(_ sprint: Sprint?, now: Date, calendar: Calendar = .current) -> Sprint? {
        guard let sprint else {
            let today = SprintDay.today(now, calendar: calendar)
            return sprints.prefix(laterFrom).last { SprintDay.number($0.start).map { $0 <= today } ?? true }
        }
        guard let index = index(of: sprint), index > 0 else { return nil }
        return sprints[index - 1]
    }

    /// The sprint after `sprint`, as › goes to it; with none (nil), the first that starts after today, or else the first
    /// without dates that the team hasn't reached (`laterFrom`). Nil when there's none after, or for a sprint it doesn't have.
    public func after(_ sprint: Sprint?, now: Date, calendar: Calendar = .current) -> Sprint? {
        guard let sprint else {
            let today = SprintDay.today(now, calendar: calendar)
            if let next = sprints.first(where: { SprintDay.number($0.start).map { $0 > today } ?? false }) { return next }
            return laterFrom < sprints.count ? sprints[laterFrom] : nil
        }
        guard let index = index(of: sprint), index + 1 < sprints.count else { return nil }
        return sprints[index + 1]
    }

    /// The menu's sprints around the one going on today, `current`, as the Sprint page's title lists them, the latest at the
    /// top: those to come, the `upcoming` soonest of them; then it; then those before it, the `recent` latest of them, and
    /// the rest of them, the latest first, for Earlier Sprints. With none going on, those to come start after today, and
    /// those before started before it.
    public func sections(
        around current: Sprint?, now: Date, calendar: Calendar = .current, upcoming: Int = 3, recent: Int = 4
    ) -> SprintMenuSections {
        let split: Int
        var shown = current
        if let current, let index = index(of: current) {
            split = index
            shown = sprints[index]
        } else if let next = after(nil, now: now, calendar: calendar), let index = index(of: next) {
            split = index
            shown = nil
        } else {
            split = sprints.count
            shown = nil
        }
        let afterStart = shown == nil ? split : split + 1
        let coming = Array(sprints[min(afterStart, sprints.count)...].prefix(upcoming))
        let gone = Array(sprints[..<min(split, sprints.count)].reversed())
        return SprintMenuSections(
            upcoming: Array(coming.reversed()), current: shown ?? current, recent: Array(gone.prefix(recent)),
            earlier: Array(gone.dropFirst(recent))
        )
    }
}

/// The Sprint page's menu of sprints, the latest at the top (`TeamSprintList.sections`).
public struct SprintMenuSections: Sendable, Equatable {
    /// Those to come, the latest first.
    public var upcoming: [Sprint]
    /// The one going on today, when there is one.
    public var current: Sprint?
    /// The latest few before it, the latest first.
    public var recent: [Sprint]
    /// The rest before them, the latest first: Earlier Sprints.
    public var earlier: [Sprint]

    public init(upcoming: [Sprint] = [], current: Sprint? = nil, recent: [Sprint] = [], earlier: [Sprint] = []) {
        self.upcoming = upcoming
        self.current = current
        self.recent = recent
        self.earlier = earlier
    }
}

extension Sprint {
    /// Where a sprint is in time today, by its days.
    public enum Timing: Sendable, Equatable {
        case ended
        case current
        case upcoming
    }

    /// Where it is in time today: over, going on, or yet to come; nil without dates.
    public func timing(now: Date, calendar: Calendar = .current) -> Timing? {
        guard let first = SprintDay.number(start), let last = SprintDay.number(finish) else { return nil }
        let today = SprintDay.today(now, calendar: calendar)
        if today < first { return .upcoming }
        return today > max(first, last) ? .ended : .current
    }

    /// How many days until it starts: 1 when it starts tomorrow; nil once it started, or without dates.
    public func daysUntilStart(now: Date, calendar: Calendar = .current) -> Int? {
        guard let first = SprintDay.number(start) else { return nil }
        let days = first - SprintDay.today(now, calendar: calendar)
        return days > 0 ? days : nil
    }
}

/// The stories of your open work, each with every task under it, wherever they are, as All My Open Work reads them
/// (`SprintEngine`): for a story card's title, and for which closed tasks a card lists, crossed out, once yours are all that's
/// left of a story (`AllMyWork`). Read with the sprint while a window shows All My Open Work, in memory only.
public struct StoryTasks: Sendable, Equatable {
    /// The stories, and the bugs your tasks are under, by key.
    public var stories: [WorkItemKey: WorkItem]
    /// Each one's tasks, in backlog order: every work item under it, but those removed.
    public var tasks: [WorkItemKey: [WorkItem]]
    /// When they were read; nil until a read got them.
    public var readAt: Date?
    /// Why the last read failed, over what was read before; nil once one didn't.
    public var problem: String?

    public init(
        stories: [WorkItemKey: WorkItem] = [:], tasks: [WorkItemKey: [WorkItem]] = [:], readAt: Date? = nil, problem: String? = nil
    ) {
        self.stories = stories
        self.tasks = tasks
        self.readAt = readAt
        self.problem = problem
    }

    /// Every work item it has, once: the stories, then their tasks.
    public var items: [WorkItem] {
        var seen: Set<WorkItemKey> = []
        let stories = self.stories.keys.sorted().compactMap { self.stories[$0] }
        let tasks = self.tasks.keys.sorted().flatMap { self.tasks[$0] ?? [] }
        return (stories + tasks).filter { seen.insert($0.key).inserted }
    }

    /// A story or a task it has.
    public func item(_ key: WorkItemKey) -> WorkItem? {
        if let story = stories[key] { return story }
        for tasks in tasks.values {
            if let task = tasks.first(where: { $0.key == key }) { return task }
        }
        return nil
    }

    /// As it is once BriefBar changed the state of one of its work items, as Azure DevOps answered: that one in its new state
    /// (`WorkItem.takingState(of:)`), out of it once it's removed, until they're read again. Unchanged when it doesn't have it.
    public func changingState(_ item: WorkItem) -> StoryTasks {
        guard self.item(item.key) != nil else { return self }
        var changed = self
        if let story = stories[item.key] { changed.stories[item.key] = story.takingState(of: item) }
        changed.tasks = tasks.mapValues { tasks in
            tasks.compactMap { task in
                guard task.key == item.key else { return task }
                return item.category == .removed ? nil : task.takingState(of: item)
            }
        }
        return changed
    }

    /// The stories to read for your open work: those your tasks are under, by their IDs, in order.
    public static func parents(of work: [WorkItem]) -> [Int] {
        Set(work.compactMap(\.parentId)).sorted()
    }
}

/// A work item with all its fields and its relations, from `_apis/wit/workitems?ids=…&$expand=relations`, which brings every
/// field with them: a story of your open work, with the tasks under it.
public struct ADOWorkItemAndRelations: Decodable, Sendable {
    public var item: ADOWorkItem
    public var relations: ADOWorkItemRelations

    public init(from decoder: Decoder) throws {
        item = try ADOWorkItem(from: decoder)
        relations = try ADOWorkItemRelations(from: decoder)
    }
}

extension ADOWorkItemRelations {
    /// The work items under it in its organization, its children, by their IDs, as Azure DevOps lists them.
    public func children(in organization: String) -> [Int] {
        var seen: Set<Int> = []
        return relations.compactMap { relation -> Int? in
            guard relation.rel == "System.LinkTypes.Hierarchy-Forward", let url = relation.url,
                  let target = ADOWorkItemDetails.Relation.workItem(at: url),
                  target.organization.caseInsensitiveCompare(organization) == .orderedSame, target.id != id
            else { return nil }
            return seen.insert(target.id).inserted ? target.id : nil
        }
    }
}

/// Your open tasks and bugs in every sprint of the team's project, and in none, for the Sprint page's All My Open Work, by
/// where they are: the sprint going on first, then those that are over, the latest first, as what's left of yours there was
/// left behind, then those to come, the soonest first, then iterations whose dates aren't known, then no sprint. In each, a
/// card for each story or bug your tasks are under, with them, in backlog order, and one for each bug of yours, as the
/// Sprint page has them, the tasks under no story known together last. What's open is what the sprint and Azure DevOps'
/// Assigned to me query have: your tasks, stories and bugs on the sprint's board that aren't done (`SprintBoard.myWork`), and
/// your open tasks and bugs outside it (`OutsideWork`). A story none of whose open tasks is anyone else's lists its closed
/// tasks too, crossed out, as yours are all that's left of it.
public struct AllMyWork: Sendable, Equatable {
    /// Where a group's work is.
    public enum Place: Sendable, Equatable {
        /// The team's sprint going on today.
        case current
        /// A sprint that's over: what's left of yours there was left behind.
        case ended
        /// A sprint to come.
        case upcoming
        /// An iteration whose days aren't known, such as another team's.
        case other
        /// No sprint: the project's own iteration, its root.
        case none
    }

    /// Your open work in one iteration, as cards.
    public struct Group: Sendable, Equatable, Identifiable {
        /// Its iteration's path, such as `Storefront\Sprint 41`; the project's own for no sprint.
        public var path: String
        /// What it's called: "Sprint 41", or "No sprint".
        public var name: String
        /// The team's sprint it is, with its days, when it's one of the team's.
        public var sprint: Sprint?
        public var place: Place
        /// Its cards: a story or bug with your tasks under it, a bug of yours, or the tasks under no story known (no parent).
        public var rows: [SprintBoard.Row]
        /// Your open work in it: how many of your tasks, stories and bugs.
        public var count: Int

        public init(path: String, name: String, sprint: Sprint?, place: Place, rows: [SprintBoard.Row], count: Int) {
            self.path = path
            self.name = name
            self.sprint = sprint
            self.place = place
            self.rows = rows
            self.count = count
        }

        public var id: String { path.lowercased() }
    }

    public var groups: [Group]
    /// Your open work, once each, as the groups have it.
    public var items: [WorkItem]

    public init(groups: [Group] = [], items: [WorkItem] = []) {
        self.groups = groups
        self.items = items
    }

    /// How many of your work items are in progress, and to do.
    public func count(in column: SprintBoard.Column) -> Int {
        items.filter { $0.category.column == column }.count
    }

    /// Hours left on your open work.
    public var remainingWork: Double {
        items.compactMap(\.remainingWork).reduce(0, +)
    }

    /// How many of your work items are in sprints that are over.
    public var leftBehind: Int {
        groups.filter { $0.place == .ended }.map(\.count).reduce(0, +)
    }

    /// Sorts your open work into groups.
    /// - Parameters:
    ///   - board: the sprint going on, nil when there's none; its open work of yours is the first group.
    ///   - outside: your open tasks and bugs it doesn't have.
    ///   - stories: the stories your tasks are under, with all their tasks, as read.
    ///   - sprints: the team's sprints, for each iteration's days, and for those without, where it comes.
    public static func make(
        board: SprintBoard?, outside: OutsideWork?, stories: StoryTasks?, sprints: TeamSprintList?, now: Date,
        calendar: Calendar = .current
    ) -> AllMyWork {
        let taskTypes = Set((board?.taskTypes ?? outside?.taskTypes ?? ["Task"]).map { $0.lowercased() })
        // Each of your open work items once, with where it is, and whether it's a card of its own: the board's in its sprint,
        // the others where they were read, each with its iteration.
        var mine: [(item: WorkItem, path: String, isOwn: Bool)] = []
        var seen: Set<WorkItemKey> = []
        if let board {
            let parents = Set(board.rows.compactMap(\.parent?.key))
            for item in board.myWork where seen.insert(item.key).inserted {
                mine.append((item, board.sprint.path, parents.contains(item.key)))
            }
        }
        // Those that are open, as a read of them has them (`OutsideWork.yours`): one BriefBar closed or resolved since stays among
        // your work outside the sprint until it's read again, for Undo, but it isn't open work.
        for item in outside?.items ?? [] where item.category == .proposed || item.category == .inProgress {
            guard seen.insert(item.key).inserted else { continue }
            mine.append((item, item.iteration ?? "", !taskTypes.contains(item.type.lowercased())))
        }
        let yours = Set(mine.map(\.item.key))

        var paths: [String] = []
        var byPath: [String: [(item: WorkItem, isOwn: Bool)]] = [:]
        for (item, path, isOwn) in mine {
            let key = path.lowercased()
            if byPath[key] == nil { paths.append(path) }
            byPath[key, default: []].append((item, isOwn))
        }

        let groups = paths.map { path -> Group in
            let entries = byPath[path.lowercased()] ?? []
            let sprint = sprints?.sprint(at: path) ?? (OutsideWork.isSamePath(path, board?.sprint.path) ? board?.sprint : nil)
            return Group(
                path: path, name: sprint?.name ?? OutsideWork.place(path), sprint: sprint,
                place: place(of: path, sprint: sprint, board: board, sprints: sprints, now: now, calendar: calendar),
                rows: rows(entries, board: board, stories: stories, yours: yours), count: entries.count
            )
        }
        let ordered = groups.sorted { lhs, rhs in
            let order: [Place] = [.current, .ended, .upcoming, .other, .none]
            let left = order.firstIndex(of: lhs.place) ?? order.count
            let right = order.firstIndex(of: rhs.place) ?? order.count
            if left != right { return left < right }
            return comesFirst(lhs, rhs, sprints: sprints)
        }
        let items = ordered.flatMap { group in
            group.rows.flatMap { row in ((row.parent.map { [$0] } ?? []) + row.tasks).filter { yours.contains($0.key) } }
        }
        var counted: Set<WorkItemKey> = []
        return AllMyWork(groups: ordered, items: items.filter { counted.insert($0.key).inserted })
    }

    /// Where an iteration is: the sprint's board's going on; the project's own, no sprint; one of the team's sprints by its
    /// days, or, without them, by where it comes among them; else by its name, as the Board orders them, later or earlier
    /// than the sprint going on (`OutsideWork.isLater`); else not known.
    private static func place(
        of path: String, sprint: Sprint?, board: SprintBoard?, sprints: TeamSprintList?, now: Date, calendar: Calendar
    ) -> Place {
        if let board, OutsideWork.isSamePath(path, board.sprint.path) { return .current }
        if OutsideWork.place(path) == OutsideWork.noSprint { return .none }
        if let sprint {
            switch sprint.timing(now: now, calendar: calendar) {
            case .ended?: return .ended
            case .current?: return .current
            case .upcoming?: return .upcoming
            case nil:
                if let sprints, let index = sprints.index(of: sprint), let board, let going = sprints.index(of: board.sprint) {
                    return index < going ? .ended : .upcoming
                }
            }
        }
        guard let current = board?.sprint.path else { return .other }
        let order = path.compare(current, options: [.numeric, .caseInsensitive])
        return order == .orderedDescending ? .upcoming : .ended
    }

    /// Two groups of the same place, as they come: those that are over, the latest first; those to come, the soonest first;
    /// by the team's sprints' order, else by their names.
    private static func comesFirst(_ lhs: Group, _ rhs: Group, sprints: TeamSprintList?) -> Bool {
        let left = lhs.sprint.flatMap { sprints?.index(of: $0) }
        let right = rhs.sprint.flatMap { sprints?.index(of: $0) }
        let ascending = lhs.place == .upcoming
        if let left, let right, left != right { return ascending ? left < right : left > right }
        if (left == nil) != (right == nil) { return left != nil }
        let order = lhs.path.compare(rhs.path, options: [.numeric, .caseInsensitive])
        if order == .orderedSame { return false }
        return ascending ? order == .orderedAscending : order == .orderedDescending
    }

    /// A group's cards: a story's, or a bug's, that your tasks are under, as the sprint's board, else what was read of the
    /// stories, has it, with them; one for each story or bug of yours that's its own card; then the tasks under no story
    /// known, together. A story none of whose open tasks is anyone else's, as what was read of its tasks and the sprint's board
    /// have them (`newest`), lists its closed tasks too.
    private static func rows(
        _ entries: [(item: WorkItem, isOwn: Bool)], board: SprintBoard?, stories: StoryTasks?, yours: Set<WorkItemKey>
    ) -> [SprintBoard.Row] {
        var order: [WorkItemKey] = []
        var cards: [WorkItemKey: SprintBoard.Row] = [:]
        var loose: [WorkItem] = []
        for (item, isOwn) in entries {
            if isOwn {
                if cards[item.key] == nil { order.append(item.key) }
                cards[item.key] = SprintBoard.Row(parent: item, tasks: cards[item.key]?.tasks ?? [])
                continue
            }
            let storyKey = item.parentId.map { WorkItemKey(item.organization, $0) }
            guard let storyKey, let story = cards[storyKey]?.parent ?? storyItem(storyKey, board: board, stories: stories) else {
                loose.append(item)
                continue
            }
            if cards[storyKey] == nil { order.append(storyKey) }
            var row = cards[storyKey] ?? SprintBoard.Row(parent: story, tasks: [])
            row.tasks.append(item)
            cards[storyKey] = row
        }
        var rows = order.compactMap { key -> SprintBoard.Row? in
            guard var row = cards[key], let story = row.parent else { return nil }
            let known = newest(stories?.tasks[key] ?? [], board?.rows.first { $0.parent?.key == key }?.tasks ?? [])
            let others = known.filter { !yours.contains($0.key) && $0.category != .removed }
            if !others.isEmpty, others.allSatisfy(\.isDone) {
                let shown = Set(row.tasks.map(\.key))
                row.tasks += others.filter { !shown.contains($0.key) }
            }
            row.tasks.sort(by: WorkItem.ordered)
            row.parent = story
            return row
        }
        rows.sort { WorkItem.ordered($0.parent!, $1.parent!) }
        if !loose.isEmpty {
            rows.append(SprintBoard.Row(parent: nil, tasks: loose.sorted(by: WorkItem.ordered)))
        }
        return rows
    }

    /// A story's tasks as what was read of them and the sprint's board have them, which a refresh reads too: of one both have,
    /// whichever changed last, the board's if neither did, as a read of the stories that failed keeps what it read before, and
    /// the board may have it reopened, or closed, since; then those only the board has.
    private static func newest(_ read: [WorkItem], _ onBoard: [WorkItem]) -> [WorkItem] {
        var tasks = read
        for task in onBoard {
            guard let index = tasks.firstIndex(where: { $0.key == task.key }) else {
                tasks.append(task)
                continue
            }
            if (task.changedAt ?? .distantPast) >= (tasks[index].changedAt ?? .distantPast) { tasks[index] = task }
        }
        return tasks
    }

    /// A story or bug as the sprint's board has it, the freshest, else as what was read of the stories has it; not one that
    /// was removed, which the board leaves out too, its tasks going with those under no story known.
    private static func storyItem(_ key: WorkItemKey, board: SprintBoard?, stories: StoryTasks?) -> WorkItem? {
        if let onBoard = board?.rows.first(where: { $0.parent?.key == key })?.parent { return onBoard }
        guard let story = stories?.stories[key], story.category != .removed else { return nil }
        return story
    }
}
