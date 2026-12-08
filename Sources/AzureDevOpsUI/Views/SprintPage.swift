import AzureDevOpsCore
import BriefBarCore
import BriefBarUI
import SwiftUI

/// The Sprint section's page, in a window: your team's current sprint at a glance, how far along it is, then its stories
/// and bugs, each with its tasks, by where they stand. A click on one shows its details beside the board, as wide as you
/// drag them, or over it when the window is narrow. Its title is a menu of the team's other sprints, past and to come, which
/// ‹ › step through, and of All My Open Work, your open tasks and bugs in every sprint, by where they are.
struct SprintPage: View {
    @EnvironmentObject private var sprint: SprintStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var store: PRStore
    @EnvironmentObject private var details: WorkItemDetailsStore
    @EnvironmentObject private var stateChanges: StateChanges
    @EnvironmentObject private var moves: SprintMoves
    @Environment(\.textScale) private var textScale

    @LocalState private var showDone = false
    /// A move of a work item of yours to another sprint that waits for you to confirm it, in this window only.
    @LocalState private var proposal: SprintMoves.Proposal?

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(
                title: title, subtitle: subtitle, titleMenu: AnyView(SprintTitleMenu(now: store.now)),
                titleAccessory: sprint.pageShows == .allMyWork || team == nil ? nil : AnyView(stepper),
                titleHelp: SprintPageText.titleHelp(title)
            ) {
                controls
            }
            // What a move to another sprint is doing, or did, under the header, as on My Work.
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
            // What a change of a work item's state is doing, or did, under the header: in sight wherever the page is
            // scrolled, and beside the details too.
            if stateChanges.line != nil {
                StateChangeLine(changes: stateChanges)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 14)
                    .padding(.trailing, 20)
                    .padding(.bottom, 10)
            }
            DetailsSplit(showsDetails: details.selected != nil, preferredWidth: $settings.sprintDetailsWidth) {
                content
            } details: {
                WorkItemDetailsPanel()
            }
        }
        .confirmationDialog(
            proposal.map(SprintMoveText.title) ?? "", isPresented: Binding(get: { proposal != nil }, set: { if !$0 { proposal = nil } }),
            presenting: proposal
        ) { proposal in
            Button(SprintMoveText.confirm(proposal)) { Task { await moves.move(proposal) } }
            Button("Cancel", role: .cancel) {}
        } message: { proposal in
            Text(SprintMoveText.message(proposal, undoOn: "the Sprint page"))
        }
    }

    /// Shows a work item's details.
    private func select(_ item: WorkItem) {
        withAnimation(.easeOut(duration: 0.2)) { details.show(item) }
    }

    /// Shows a pull request linked to a work item over its details, as its row under Where It Stands does.
    private func showPage(_ ref: ItemRef, over item: WorkItem) -> Bool {
        withAnimation(.easeOut(duration: 0.2)) { details.show(page: ref, over: item) }
    }

    /// Asks you to confirm a move of a work item of yours to another sprint.
    private func propose(_ found: SprintMoves.Proposal) {
        proposal = found
    }

    /// The team whose sprints the page shows: the one whose sprint goes on, or the one you chose; nil before one's known.
    private var team: TeamRef? {
        sprint.board?.team ?? settings.sprintTeam
    }

    /// The sprint the page shows, or the one going on; nil for All My Open Work, and with none going on.
    private var shownSprint: Sprint? {
        sprint.browsedSprint ?? (sprint.pageShows == .current ? sprint.board?.sprint : nil)
    }

    private var title: String {
        switch sprint.pageShows {
        case .current: sprint.board?.sprint.name ?? "Sprint"
        case .sprint(let shown): shown.name
        case .allMyWork: SprintPageText.allMyWork
        }
    }

    private var subtitle: String {
        if sprint.pageShows == .allMyWork {
            return [team?.name, SprintPageText.allMyWorkAbout].compactMap { $0 }.joined(separator: " · ")
        }
        guard let shown = shownSprint else { return "Your team's current sprint" }
        var parts = [team?.name].compactMap { $0 }
        if let start = shown.start, let finish = shown.finish {
            parts.append(SprintDates.range(start, finish))
        }
        return parts.isEmpty ? shown.name : parts.joined(separator: " · ")
    }

    /// ‹ ›, after the title: the team's sprint before the one shown, and after it; with none going on, around today. ⌥⌘← and
    /// ⌥⌘→ too.
    private var stepper: some View {
        let list = sprint.sprints
        let previous = list?.before(shownSprint, now: store.now)
        let next = list?.after(shownSprint, now: store.now)
        let unknown = list == nil ? SprintPageText.sprintsUnknown(sprint.sprintsProblem) : nil
        return SprintStepper(previous: previous, next: next, unknown: unknown) { target in
            withAnimation(.easeOut(duration: 0.2)) { sprint.show(.sprint(target)) }
        }
    }

    @ViewBuilder
    private var controls: some View {
        PageRefreshStatus(page: .sprint)

        if sprint.pageShows != .current, let current = sprint.board?.sprint {
            Button {
                withAnimation(.easeOut(duration: 0.2)) { sprint.showCurrentSprint() }
            } label: {
                ControlLabel("Back to \(current.name)", systemImage: "arrow.uturn.backward")
            }
            .glassButtonStyle()
            .help("Show \(current.name), the sprint going on")
        }

        if sprint.pageShows != .allMyWork {
            SegmentedPicker("Show", selection: $settings.sprintJustMine, segments: [
                .init(false, title: "Everyone"),
                .init(true, title: "Just Mine"),
            ])
            .fixedSize()
            .help("Just Mine: your stories and bugs with all their tasks, and your tasks in anyone else's")
        }

        if !sprint.teams.isEmpty {
            Menu {
                ForEach(sprint.teams) { team in
                    Button {
                        sprint.choose(team)
                    } label: {
                        if team.id == sprint.board?.team.id {
                            Label("\(team.name) (\(team.projectName))", systemImage: "checkmark")
                        } else {
                            Text("\(team.name) (\(team.projectName))")
                        }
                    }
                }
            } label: {
                ControlLabel(sprint.board?.team.name ?? "Choose a Team", systemImage: "person.3.fill")
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 190 * textScale)
            }
            .menuStyle(.button)
            .glassButtonStyle()
            .fixedSize()
            .help(sprint.board.map { "\($0.team.name): choose the team whose sprint to show" } ?? "Choose the team whose sprint to show")
        }

        CopilotRunsMenu()

        Button {
            sprint.openPage()
        } label: {
            ControlLabel(nil, systemImage: "arrow.up.forward.app")
        }
        .glassButtonStyle()
        .help(SprintPageText.openHelp(sprint.pageShows))
        .disabled(sprint.pageURL == nil)
    }

    @ViewBuilder
    private var content: some View {
        switch sprint.pageShows {
        case .current:
            currentContent
        case .sprint(let shown):
            if let board = sprint.pageBoard, let visible = sprint.shownBoard {
                boardContent(board, shown: visible)
            } else if let problem = sprint.pageProblem {
                // Why it couldn't be read, or why the refresh that would read it stopped before it, as when you're signed out.
                PageScroll {
                    ProblemView(problem: problem) { store.signIn(for: problem) }
                }
            } else {
                loading("Loading \(shown.name)…")
            }
        case .allMyWork:
            allMyWorkContent
        }
    }

    @ViewBuilder
    private var currentContent: some View {
        if let board = sprint.board, let shown = sprint.shownBoard {
            boardContent(board, shown: shown)
        } else if let problem = sprint.problem {
            PageScroll {
                ProblemView(problem: problem) { store.signIn(for: problem) }
            }
        } else if sprint.isRefreshing || !sprint.hasLoaded {
            loading("Loading your sprint…")
        } else {
            EmptyPage(symbol: "calendar.badge.exclamationmark", title: sprint.teams.isEmpty ? "No team to show" : "No current sprint",
                      message: sprint.teams.isEmpty ? "You're not on a team in the organizations BriefBar watches."
                        : team == nil ? SprintPageText.noTeam
                        : "This team has no sprint with today's date. Choose one of its sprints, or All My Open Work, from the "
                            + "title, or choose another team.") {
                EmptyView()
            }
        }
    }

    private func loading(_ text: String) -> some View {
        VStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text(text).font(style: .body).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// A sprint's board: how it went or goes, then its stories and bugs by where they stand. `board` is the whole board, for
    /// your own counts; `shown`, everyone's or just yours.
    private func boardContent(_ board: SprintBoard, shown: SprintBoard) -> some View {
        PageScroll {
            VStack(alignment: .leading, spacing: 22) {
                if let problem = sprint.pageProblem {
                    ProblemView(problem: problem) { store.signIn(for: problem) }
                }
                SprintHero(board: shown, mine: board, sprint: board.sprint, now: store.now)
                if board.rows.isEmpty {
                    EmptyPage(symbol: "tray", title: SprintPageText.emptySprint(board.sprint, now: store.now),
                              message: "It has no stories, bugs or tasks in Azure DevOps.") {
                        EmptyView()
                    }
                } else if shown.rows.isEmpty {
                    EmptyPage(symbol: "person.crop.circle.badge.checkmark", title: "Nothing of yours in this sprint",
                              message: "None of its stories, bugs or tasks are assigned to you.") {
                        Button("Show Everyone's") { settings.sprintJustMine = false }
                    }
                } else {
                    sections(shown)
                }
            }
        }
    }

    @ViewBuilder
    private func sections(_ board: SprintBoard) -> some View {
        let stories = board.rows.filter { $0.parent != nil }
        ForEach([SprintBoard.Column.inProgress, .toDo]) { column in
            let rows = stories.filter { $0.progress == column }
            if !rows.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(column: column, title: column == .inProgress ? "In Progress" : "Not Started", count: rows.count)
                    MasonryLayout(minColumnWidth: 330, spacing: 14) {
                        ForEach(rows) { row in
                            card(row, me: board.me)
                        }
                    }
                }
            }
        }
        if let loose = board.rows.first(where: { $0.parent == nil }) {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(symbol: "tray.full.fill", color: .secondary, title: "Not in a Story", count: loose.tasks.count)
                MasonryLayout(minColumnWidth: 330, spacing: 14) {
                    card(loose, me: board.me)
                }
            }
        }
        let done = stories.filter { $0.progress == .done }
        if !done.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { showDone.toggle() }
                } label: {
                    HStack(spacing: 6) {
                        SectionTitle(column: .done, title: "Done", count: done.count)
                        Image(systemName: "chevron.right")
                            .font(size: 10, weight: .bold)
                            .foregroundStyle(.secondary)
                            .rotationEffect(.degrees(showDone ? 90 : 0))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(showDone ? "Hide the stories that are done" : "Show the stories that are done")
                if showDone {
                    MasonryLayout(minColumnWidth: 330, spacing: 14) {
                        ForEach(done) { row in
                            card(row, me: board.me)
                        }
                    }
                } else {
                    DoneStrip(rows: done, selected: details.selected?.key) { select($0) }
                }
            }
        }
    }

    /// A story's or bug's card, or the tasks' under no story: on All My Open Work (`allMyWork`), they say they have no story
    /// rather than none in the sprint, a bug of yours without tasks says nothing of them, and how far along they are shows
    /// once some are done.
    private func card(_ row: SprintBoard.Row, me: String, allMyWork: Bool = false) -> some View {
        StoryCard(
            row: row, me: me, selected: details.selected?.key, showPage: { showPage($0, over: $1) },
            looseAbout: allMyWork ? StoryCard.noStoryAbout : StoryCard.looseAbout, noTasks: allMyWork ? nil : StoryCard.noTasks,
            progressOnceDone: allMyWork, propose: propose
        ) { select($0) }
    }

    // MARK: All My Open Work

    /// Your open work in every sprint, by where it is, once your work outside the sprint and the stories it's under are read:
    /// how much there is, then a section for each sprint, and for no sprint, with a card for each story or bug.
    @ViewBuilder
    private var allMyWorkContent: some View {
        if let work = sprint.allMyWork(now: store.now) {
            PageScroll {
                VStack(alignment: .leading, spacing: 22) {
                    if let problem = sprint.problem {
                        ProblemView(problem: problem) { store.signIn(for: problem) }
                    }
                    ForEach(SprintPageText.notes(outside: sprint.outside, stories: sprint.stories), id: \.self) { note in
                        Label(note, systemImage: "exclamationmark.triangle")
                            .font(size: 12)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    AllMyWorkHero(work: work, name: sprint.myName, now: store.now)
                    if work.groups.isEmpty {
                        EmptyPage(symbol: "checkmark.circle", title: "No open work",
                                  message: "None of the tasks and bugs assigned to you in your team's project is open.") {
                            EmptyView()
                        }
                    } else {
                        ForEach(work.groups) { group in
                            VStack(alignment: .leading, spacing: 10) {
                                SectionTitle(group: group, now: store.now)
                                MasonryLayout(minColumnWidth: 330, spacing: 14) {
                                    ForEach(group.rows) { row in
                                        card(row, me: sprint.me, allMyWork: true)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        } else if let problem = sprint.problem {
            PageScroll {
                ProblemView(problem: problem) { store.signIn(for: problem) }
            }
        } else if team == nil && sprint.hasLoaded && !sprint.isRefreshing {
            EmptyPage(symbol: "person.3", title: "Choose a team", message: SprintPageText.noTeam) {
                EmptyView()
            }
        } else {
            loading("Looking for your open work…")
        }
    }
}

/// What the Sprint page says of the sprints it shows, and of All My Open Work.
enum SprintPageText {
    /// What All My Open Work is called, in the title's menu and as the page's title.
    static let allMyWork = "All My Open Work"

    /// What the page says while no team is known: none of yours has a sprint going on, and you haven't chosen one.
    static let noTeam = "None of your teams has a sprint going on today. Choose one from the team menu to see its sprints, "
        + "and All My Open Work in its project."

    /// What it's about, after the team's name.
    static let allMyWorkAbout = "your open tasks and bugs in every sprint"

    /// The title's tooltip: what clicking it shows.
    static func titleHelp(_ title: String) -> String {
        "\(title): click to show another of your team's sprints, or All My Open Work"
    }

    /// ↗'s tooltip, for what the page shows.
    static func openHelp(_ shows: SprintStore.PageShows) -> String {
        switch shows {
        case .current: "Open the sprint's task board in Azure DevOps"
        case .sprint(let sprint): "Open \(sprint.name)'s task board in Azure DevOps"
        case .allMyWork: "Open the work items assigned to you in Azure DevOps"
        }
    }

    /// What the title's menu, and ‹ ›, say while the team's sprints aren't known: that they're being read, or why they couldn't
    /// be, until a read gets them.
    static func sprintsUnknown(_ problem: String?) -> String {
        problem.map { "Couldn't read your team's sprints. \($0)" } ?? "Reading your team's sprints…"
    }

    /// How many of your open work items are where, as All My Open Work's summary says it: "4 in Sprint 42", "3 left in sprints
    /// that are over", "1 in sprints to come", "2 in other sprints", in iterations whose days aren't known, "2 in no sprint".
    static func places(_ work: AllMyWork) -> [(place: AllMyWork.Place, text: String)] {
        func count(_ place: AllMyWork.Place) -> Int {
            work.groups.filter { $0.place == place }.map(\.count).reduce(0, +)
        }
        var lines: [(place: AllMyWork.Place, text: String)] = []
        if let current = work.groups.first(where: { $0.place == .current }) {
            lines.append((.current, "\(current.count) in \(current.name)"))
        }
        for (place, words) in [(AllMyWork.Place.ended, "left in sprints that are over"), (.upcoming, "in sprints to come"),
                               (.other, "in other sprints"), (.none, "in no sprint")] {
            let count = count(place)
            if count > 0 { lines.append((place, "\(count) \(words)")) }
        }
        return lines
    }

    /// A sprint in the title's menu: "Sprint 41 · Oct 24 – Nov 6"; its name alone without dates.
    static func menuItem(_ sprint: Sprint) -> String {
        guard let start = sprint.start, let finish = sprint.finish else { return sprint.name }
        return "\(sprint.name) · \(SprintDates.range(start, finish))"
    }

    /// What the summary says of a sprint's days: "5 days left", "Last day", "Sprint is over" once it's over, "Starts in 5
    /// days", "Starts tomorrow", or "No dates".
    static func timeHeadline(_ sprint: Sprint, now: Date, calendar: Calendar = .current) -> String {
        switch sprint.timing(now: now, calendar: calendar) {
        case nil: return "No dates"
        case .ended?: return "Sprint is over"
        case .upcoming?:
            let days = sprint.daysUntilStart(now: now, calendar: calendar) ?? 0
            return days == 1 ? "Starts tomorrow" : "Starts in \(days) days"
        case .current?:
            switch sprint.daysLeft(now: now, calendar: calendar) ?? 0 {
            case 0: return "Sprint is over"
            case 1: return "Last day"
            case let days: return "\(days) days left"
            }
        }
    }

    /// What the summary says under it: "Day 10 of 14" while it goes on; how long it is, "14 days", before or after.
    static func timeDetail(_ sprint: Sprint, now: Date, calendar: Calendar = .current) -> String? {
        guard let length = sprint.length else { return nil }
        if sprint.timing(now: now, calendar: calendar) == .current, let day = sprint.day(now: now, calendar: calendar) {
            return "Day \(day) of \(length)"
        }
        return length == 1 ? "1 day" : "\(length) days"
    }

    /// What a sprint with no work items is: "Nothing planned yet" for one to come; "Nothing in this sprint" otherwise.
    static func emptySprint(_ sprint: Sprint, now: Date) -> String {
        sprint.timing(now: now) == .upcoming ? "Nothing planned yet" : "Nothing in this sprint"
    }

    /// What a group of All My Open Work says after its name: "Current · 5 days left", "Ended Nov 6", "Starts Nov 21"; nil
    /// for no sprint, and one whose days aren't known.
    static func groupDetail(_ group: AllMyWork.Group, now: Date, calendar: Calendar = .current) -> String? {
        switch group.place {
        case .current:
            let left = group.sprint.map { timeHeadline($0, now: now, calendar: calendar) }
            return ["Current", left == "No dates" ? nil : left?.lowercased()].compactMap { $0 }.joined(separator: " · ")
        case .ended:
            return group.sprint?.finish.map { "Ended \(SprintDates.day($0))" } ?? "Over"
        case .upcoming:
            return group.sprint?.start.map { "Starts \(SprintDates.day($0))" } ?? "To come"
        case .other, .none:
            return nil
        }
    }

    /// What All My Open Work says above its summary: that your work outside the sprint couldn't be read again, or that Azure
    /// DevOps listed only some of it; that the stories it's under couldn't be.
    static func notes(outside: OutsideWork?, stories: StoryTasks?) -> [String] {
        var notes: [String] = []
        if let problem = outside?.problem { notes.append(MyWorkText.outsideProblem(problem, sprint: nil)) }
        if outside?.isPartial == true {
            notes.append("Azure DevOps lists 500 of the work items assigned to you at most: there may be more.")
        }
        if let problem = stories?.problem { notes.append("Couldn't read the stories your tasks are under. \(problem)") }
        return notes
    }
}

enum SprintDates {
    /// "Oct 12 – Oct 25", in UTC, where Azure DevOps keeps a sprint's days.
    static func range(_ start: Date, _ finish: Date) -> String {
        "\(day(start)) – \(day(finish))"
    }

    /// "Oct 12", in UTC.
    static func day(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(timeZone: TimeZone(identifier: "UTC")!).month(.abbreviated).day())
    }
}

/// The team's sprint before the one the page shows, and after it, as ‹ › after its title, with ⌥⌘← and ⌥⌘→.
private struct SprintStepper: View {
    let previous: Sprint?
    let next: Sprint?
    /// Why neither is known, while the team's sprints aren't: being read, or why they couldn't be.
    let unknown: String?
    let show: (Sprint) -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button {
                if let previous { show(previous) }
            } label: {
                ControlLabel(nil, systemImage: "chevron.left")
            }
            .glassButtonStyle()
            .disabled(previous == nil)
            .keyboardShortcut(.leftArrow, modifiers: [.option, .command])
            .help(previous.map { "Show \($0.name), the sprint before (⌥⌘←)" } ?? unknown ?? "There's no sprint before this one")
            .accessibilityLabel(previous.map { "Show \($0.name)" } ?? "Previous sprint")
            Button {
                if let next { show(next) }
            } label: {
                ControlLabel(nil, systemImage: "chevron.right")
            }
            .glassButtonStyle()
            .disabled(next == nil)
            .keyboardShortcut(.rightArrow, modifiers: [.option, .command])
            .help(next.map { "Show \($0.name), the sprint after (⌥⌘→)" } ?? unknown ?? "There's no sprint after this one")
            .accessibilityLabel(next.map { "Show \($0.name)" } ?? "Next sprint")
        }
        .controlSize(.small)
    }
}

/// The page's title's menu: All My Open Work, then the team's sprints, the latest at the top: those to come, the one going
/// on, the latest before it, and the rest under Earlier Sprints (`TeamSprintList.sections`). Until the team's sprints are
/// read, the one going on alone; until there's a team, as when none of yours has a sprint going on and you chose none, only
/// that you choose one first.
private struct SprintTitleMenu: View {
    let now: Date

    @EnvironmentObject private var sprint: SprintStore
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        if sprint.board == nil && settings.sprintTeam == nil {
            // Neither the team's sprints nor your work in its project can be read before there's a team.
            Text("Choose a team from the team menu first")
        } else {
            items
        }
    }

    @ViewBuilder
    private var items: some View {
        Button {
            sprint.show(.allMyWork)
        } label: {
            CheckedMenuLabel(title: SprintPageText.allMyWork, isChecked: sprint.pageShows == .allMyWork)
        }
        Divider()
        if let list = sprint.sprints {
            let sections = list.sections(around: sprint.board?.sprint, now: now)
            if !sections.upcoming.isEmpty {
                Section("Upcoming") {
                    ForEach(sections.upcoming) { item($0) }
                }
            }
            if let current = sections.current {
                Section("Current") {
                    item(current)
                }
            }
            if !sections.recent.isEmpty {
                Section("Past") {
                    ForEach(sections.recent) { item($0) }
                    if !sections.earlier.isEmpty {
                        Menu("Earlier Sprints") {
                            ForEach(sections.earlier) { item($0) }
                        }
                    }
                }
            }
        } else {
            if let current = sprint.board?.sprint {
                Section("Current") {
                    item(current)
                }
            }
            Text(SprintPageText.sprintsUnknown(sprint.sprintsProblem))
        }
    }

    private func item(_ shown: Sprint) -> some View {
        Button {
            sprint.show(.sprint(shown))
        } label: {
            CheckedMenuLabel(title: SprintPageText.menuItem(shown), isChecked: isShown(shown))
        }
    }

    private func isShown(_ shown: Sprint) -> Bool {
        switch sprint.pageShows {
        case .current: shown.id == sprint.board?.sprint.id
        case .sprint(let chosen): shown.id == chosen.id
        case .allMyWork: false
        }
    }
}

/// All My Open Work at a glance: how much of your work is open, in progress and to do, with the hours left; and where it is,
/// in the sprint going on, left in sprints that are over, in those to come and in none.
private struct AllMyWorkHero: View {
    let work: AllMyWork
    /// Your name, for your avatar.
    let name: String?
    let now: Date

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                yours
                    .frame(maxWidth: .infinity, alignment: .leading)
                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 1, height: 52)
                    .padding(.horizontal, 18)
                places
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 14) {
                yours
                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                    .frame(height: 1)
                places
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .background(GlassCard(cornerRadius: 20))
    }

    private var yours: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Avatar(name: name, size: 18, isMe: true)
                Text("Your open work")
                    .font(size: 13, weight: .semibold)
            }
            HStack(spacing: 14) {
                stat(.inProgress, work.count(in: .inProgress))
                stat(.toDo, work.count(in: .toDo))
            }
            if work.remainingWork > 0 {
                Text("\(Hours.text(work.remainingWork)) left for you")
                    .font(size: 11.5)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func stat(_ column: SprintBoard.Column, _ count: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: column.symbol)
                .font(size: 12, weight: .semibold)
                .foregroundStyle(column.color)
            Text("\(count)")
                .font(size: 15, weight: .bold, design: .rounded).monospacedDigit()
        }
        .help("\(count) \(column.title.lowercased())")
    }

    private var places: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(SprintPageText.places(work), id: \.text) { line in
                HStack(spacing: 6) {
                    Image(systemName: SectionTitle.symbol(of: line.place))
                        .font(size: 11.5, weight: .semibold)
                        .foregroundStyle(SectionTitle.color(of: line.place))
                        .frame(width: 16)
                    Text(line.text)
                        .font(size: 12.5, weight: line.place == .ended ? .semibold : .regular)
                        .foregroundStyle(line.place == .ended ? TextTint.orange.color : .primary)
                }
            }
        }
    }
}

private struct SectionTitle: View {
    var symbol: String
    var color: Color
    let title: String
    var detail: String? = nil
    var detailColor: Color = .secondary
    let count: Int

    init(column: SprintBoard.Column, title: String, count: Int) {
        symbol = column.symbol
        color = column.color
        self.title = title
        self.count = count
    }

    init(symbol: String, color: Color, title: String, count: Int) {
        self.symbol = symbol
        self.color = color
        self.title = title
        self.count = count
    }

    /// A group of All My Open Work: its sprint, when it ends or starts, and how many of yours are in it.
    init(group: AllMyWork.Group, now: Date) {
        symbol = Self.symbol(of: group.place)
        color = Self.color(of: group.place)
        title = group.place == .none ? "No Sprint" : group.name
        detail = SprintPageText.groupDetail(group, now: now)
        detailColor = group.place == .ended ? TextTint.orange.color : .secondary
        count = group.count
    }

    static func symbol(of place: AllMyWork.Place) -> String {
        switch place {
        case .current: "calendar"
        case .ended: "clock.badge.exclamationmark"
        case .upcoming: "calendar.badge.clock"
        case .other: "calendar"
        case .none: "tray"
        }
    }

    static func color(of place: AllMyWork.Place) -> Color {
        switch place {
        case .current: .blue
        case .ended: .orange
        case .upcoming: .indigo
        case .other, .none: .secondary
        }
    }

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(size: 13, weight: .semibold)
                .foregroundStyle(color)
            Text(title)
                .font(size: 15, weight: .semibold)
            if let detail {
                Text(detail)
                    .font(size: 12.5)
                    .foregroundStyle(detailColor)
            }
            Text("\(count)")
                .font(size: 12, weight: .semibold).monospacedDigit()
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 1.5)
                .background(Capsule().fill(Color.primary.opacity(0.07)))
        }
        .padding(.leading, 2)
    }
}

/// The sprint at a glance: how much is done, how much time is left, and where your own work stands.
private struct SprintHero: View {
    let board: SprintBoard
    /// The whole board, for your own counts whatever's shown.
    let mine: SprintBoard
    let sprint: Sprint
    let now: Date

    var body: some View {
        // Side by side when there's room; on two lines, or three, beside a work item's details or in a narrow window.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                done
                    .frame(maxWidth: .infinity, alignment: .leading)
                divider
                time
                    .frame(maxWidth: .infinity, alignment: .leading)
                divider
                yours
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 0) {
                    done
                        .frame(maxWidth: .infinity, alignment: .leading)
                    divider
                    time
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                rule
                yours
            }
            VStack(alignment: .leading, spacing: 14) {
                done
                rule
                time
                rule
                yours
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 20)
        .background(GlassCard(cornerRadius: 20))
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(width: 1, height: 52)
            .padding(.horizontal, 18)
    }

    private var rule: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.08))
            .frame(height: 1)
    }

    private var done: some View {
        let total = board.tasks.count
        let doneCount = board.count(in: .done)
        let fraction = total == 0 ? 0 : Double(doneCount) / Double(total)
        return HStack(spacing: 14) {
            ProgressRing(value: fraction, colors: [Color(red: 0.20, green: 0.78, blue: 0.55), Color(red: 0.15, green: 0.68, blue: 0.35)]) {
                Text("\(Int((fraction * 100).rounded()))%")
                    .font(size: 14, weight: .bold, design: .rounded).monospacedDigit()
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(total == 0 ? "No tasks" : "\(doneCount) of \(total) \(total == 1 ? "task" : "tasks") done")
                    .font(size: 13, weight: .semibold)
                Text("\(board.count(in: .inProgress)) in progress · \(board.count(in: .toDo)) to do")
                    .font(size: 11.5)
                    .foregroundStyle(.secondary)
                if board.remainingWork > 0 {
                    Text("\(Hours.text(board.remainingWork)) of work left")
                        .font(size: 11.5)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var time: some View {
        let timing = sprint.timing(now: now)
        let left = sprint.daysLeft(now: now)
        let urgent = timing == .current && (left ?? 99) <= 2
        let colors: [Color] = switch timing {
        case .ended?: [Color.secondary.opacity(0.55), Color.secondary.opacity(0.4)]
        case .current? where urgent: [.orange, Color(red: 0.95, green: 0.35, blue: 0.25)]
        default: [Color(red: 0.45, green: 0.50, blue: 1.0), Color(red: 0.30, green: 0.40, blue: 0.95)]
        }
        return HStack(spacing: 14) {
            ProgressRing(value: timing == .upcoming ? 0 : sprint.elapsed(now: now) ?? 0, colors: colors) {
                switch timing {
                case .ended?:
                    Image(systemName: "flag.checkered")
                        .font(size: 16, weight: .semibold)
                        .foregroundStyle(.secondary)
                case .upcoming?:
                    // How many days until it starts.
                    VStack(spacing: -2) {
                        Text("\(sprint.daysUntilStart(now: now) ?? 0)")
                            .font(size: 17, weight: .bold, design: .rounded).monospacedDigit()
                        Text("to go")
                            .font(size: 9, weight: .medium)
                            .foregroundStyle(.secondary)
                    }
                default:
                    VStack(spacing: -2) {
                        Text(left.map(String.init) ?? "–")
                            .font(size: 17, weight: .bold, design: .rounded).monospacedDigit()
                        Text(left == 1 ? "day" : "days")
                            .font(size: 9, weight: .medium)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(SprintPageText.timeHeadline(sprint, now: now))
                    .font(size: 13, weight: .semibold)
                    .foregroundStyle(urgent ? TextTint.orange.color : .primary)
                if let detail = SprintPageText.timeDetail(sprint, now: now) {
                    Text(detail)
                        .font(size: 11.5)
                        .foregroundStyle(.secondary)
                }
                if let start = sprint.start, let finish = sprint.finish {
                    Text(SprintDates.range(start, finish))
                        .font(size: 11.5)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var yours: some View {
        let work = mine.myWork
        let inProgress = work.filter { $0.category.column == .inProgress }.count
        let toDo = work.filter { $0.category.column == .toDo }.count
        let hours = work.compactMap(\.remainingWork).reduce(0, +)
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Avatar(name: DisplayName.me(in: mine), size: 18, isMe: true)
                Text("Your work")
                    .font(size: 13, weight: .semibold)
            }
            HStack(spacing: 14) {
                stat(.inProgress, inProgress)
                stat(.toDo, toDo)
                stat(.done, mine.myDoneCount)
            }
            if hours > 0 {
                Text("\(Hours.text(hours)) left for you")
                    .font(size: 11.5)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func stat(_ column: SprintBoard.Column, _ count: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: column.symbol)
                .font(size: 12, weight: .semibold)
                .foregroundStyle(column.color)
            Text("\(count)")
                .font(size: 15, weight: .bold, design: .rounded).monospacedDigit()
        }
        .help("\(count) \(column.title.lowercased())")
    }

}

enum DisplayName {
    /// Your name, from the work assigned to you.
    static func me(in board: SprintBoard) -> String? {
        (board.tasks + board.rows.compactMap(\.parent)).first { $0.isAssigned(to: board.me) }?.assignedTo?.name
    }
}

/// A story or bug: what it is, where it stands, which, with Make Changes in Azure DevOps on, is a menu of the states it can
/// be put in, and who has it, how far along its tasks are, and the tasks. A click on it, or on one of its tasks, shows its
/// details; its menus, and each task's, open its Copilot session and its pull request, and move one of yours outside the
/// sprint to it, or to the next (`SprintMoveMenuItems`).
private struct StoryCard: View {
    let row: SprintBoard.Row
    let me: String
    /// The work item whose details show.
    let selected: WorkItemKey?
    /// Shows a pull request linked to one of its work items over that work item's details (`SprintPage.showPage`).
    let showPage: (ItemRef, WorkItem) -> Bool
    /// What the card of the tasks under no story says of them.
    var looseAbout: String = StoryCard.looseAbout
    /// What a story's card without tasks says; nil for nothing, as for a bug of yours that's its own work.
    var noTasks: String? = StoryCard.noTasks
    /// How far along its tasks are shows only once it lists some that are done, as on All My Open Work, whose cards list
    /// your open tasks, and a story's closed ones too only once yours are all that's left of it.
    var progressOnceDone = false
    /// Asks you to confirm a move of one of its work items to another sprint (`SprintPage.propose`).
    var propose: ((SprintMoves.Proposal) -> Void)? = nil
    let open: (WorkItem) -> Void

    @EnvironmentObject private var sprint: SprintStore
    @EnvironmentObject private var moves: SprintMoves
    @LocalState private var isHovered = false
    @LocalState private var showAll = false

    private static let shownTasks = 6

    /// What the sprint's card of the tasks under no story in it says of them.
    static let looseAbout = "Their story isn't in this sprint, or they don't have one"
    /// What All My Open Work's card of your tasks under no story known says of them.
    static let noStoryAbout = "They have no story, or it couldn't be read"
    /// What a story's card says before it has tasks.
    static let noTasks = "No tasks yet"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            if !row.tasks.isEmpty {
                if !progressOnceDone || row.doneCount > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        SegmentedProgress(
                            done: row.tasks(in: .done).count, inProgress: row.tasks(in: .inProgress).count, toDo: row.tasks(in: .toDo).count
                        )
                        HStack {
                            Text("\(row.doneCount) of \(row.tasks.count) \(row.tasks.count == 1 ? "task" : "tasks") done")
                            Spacer()
                            let hours = row.tasks.filter { !$0.isDone }.compactMap(\.remainingWork).reduce(0, +)
                            if hours > 0 {
                                Label(Hours.text(hours), systemImage: "clock")
                                    .labelStyle(.titleAndIcon)
                            }
                        }
                        .font(size: 11)
                        .foregroundStyle(.secondary)
                    }
                }
                VStack(spacing: 1) {
                    let ordered = row.tasksInWorkOrder
                    let shown = showAll ? ordered : Array(ordered.prefix(Self.shownTasks))
                    ForEach(shown) { task in
                        TaskLine(
                            task: task, isMine: task.isAssigned(to: me), isSelected: task.key == selected, showPage: { showPage($0, task) },
                            propose: propose
                        ) { open(task) }
                    }
                    if ordered.count > Self.shownTasks {
                        Button(showAll ? "Show Fewer" : "Show \(ordered.count - Self.shownTasks) More") {
                            withAnimation(.easeOut(duration: 0.15)) { showAll.toggle() }
                        }
                        .buttonStyle(.borderless)
                        .font(size: 11)
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, -6)
            } else if row.parent != nil, let noTasks {
                Text(noTasks)
                    .font(size: 11.5)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(GlassCard(cornerRadius: 18, isHovered: isHovered))
        .overlay {
            if let parent = row.parent, parent.key == selected {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.accentColor.opacity(0.75), lineWidth: 1.5)
            }
        }
        .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private var header: some View {
        if let parent = row.parent {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    TypeBadge(item: parent, size: 20)
                    Text(String(parent.id))
                        .font(size: 11.5, weight: .medium).monospacedDigit()
                        .foregroundStyle(.secondary)
                        // Whole, however little room its links leave, as with bigger text.
                        .fixedSize()
                    Spacer(minLength: 6)
                    WorkItemLinks(item: parent)
                    CopilotTaskControl(item: parent, isHovered: isHovered)
                    StateChip(item: parent)
                }
                Button { open(parent) } label: {
                    Text(parent.title)
                        .font(size: 14.5, weight: .semibold)
                        .foregroundStyle(parent.isDone ? .secondary : .primary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("\(parent.type) \(parent.id): \(parent.title)\nClick to see its details")
                .contextMenu {
                    Button("Show Details") { open(parent) }
                    Button("Open in Azure DevOps") { sprint.open(parent) }
                    WorkItemOpenItems(item: parent)
                    StateMenuItems(item: parent)
                    CopilotSendMenuItems(item: parent)
                    moveItems(parent)
                    LinkMenuItems(parent.linkRef)
                }
                .rowActions(for: parent.title, openTitle: "Show Details", open: { open(parent) }) {
                    Button("Open in Azure DevOps") { sprint.open(parent) }
                    WorkItemOpenItems(item: parent)
                    StateMenuItems(item: parent)
                    CopilotSendMenuItems(item: parent)
                    moveItems(parent)
                    LinkMenuItems(parent.linkRef)
                }
                HStack(spacing: 6) {
                    Avatar(name: parent.assignedTo?.name, size: 18, isMe: parent.isAssigned(to: me))
                    Text(parent.assignedTo?.name ?? "Unassigned")
                        .font(size: 11.5)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            // A pull request in its links shows over its details, as from Where It Stands.
            .environment(\.itemNavigation, ItemNavigation(trail: [parent.linkRef]) { showPage($0, parent) })
        } else {
            VStack(alignment: .leading, spacing: 3) {
                Text("Tasks without a story")
                    .font(size: 14.5, weight: .semibold)
                Text(looseAbout)
                    .font(size: 11.5)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// What moves a work item of yours to another sprint, after a divider, where it can move.
    @ViewBuilder
    private func moveItems(_ item: WorkItem) -> some View {
        if let propose, moves.canMove(item) || moves.undoable?.key == item.key {
            Divider()
            SprintMoveMenuItems(item: item, propose: propose)
        }
    }
}

/// A task in its story's card: where it stands, which, with Make Changes in Azure DevOps on, is a menu of the states it can
/// be put in, what it is, the hours left and who has it; and, with Send Work to Copilot on, a button that sends it to
/// Copilot, or how its send stands. A click shows its details; its menus open its Copilot session and its pull request.
private struct TaskLine: View {
    let task: WorkItem
    let isMine: Bool
    /// Its details show.
    let isSelected: Bool
    /// Shows a pull request linked to it over its details.
    let showPage: (ItemRef) -> Bool
    /// Asks you to confirm a move of it to another sprint, for one of yours outside the sprint.
    var propose: ((SprintMoves.Proposal) -> Void)? = nil
    let open: () -> Void

    @EnvironmentObject private var copilot: CopilotTasksStore
    @EnvironmentObject private var sprint: SprintStore
    @EnvironmentObject private var moves: SprintMoves
    @LocalState private var isHovered = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            StateSymbol(item: task, open: open)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
            Button(action: open) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if task.type.lowercased() != "task" {
                        Image(systemName: task.typeSymbol)
                            .font(size: 10)
                            .foregroundStyle(task.typeColor)
                            .help(task.type)
                    }
                    Text(task.title)
                        .font(size: 12.5, weight: task.category.column == .inProgress ? .medium : .regular)
                        .foregroundStyle(task.isDone ? .secondary : .primary)
                        .strikethrough(task.isDone, color: .secondary.opacity(0.6))
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let remaining = task.remainingText {
                        Text(remaining)
                            .font(size: 11, weight: .medium).monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("\(task.type) \(task.id): \(task.title)\n\(task.state) · \(task.assignedTo?.name ?? "Unassigned")\nClick to see its details")
            .accessibilityLabel("\(task.title), \(task.state), \(task.assignedTo?.name ?? "unassigned")")
            let entry = copilot.isOn ? copilot.latest(for: task) : nil
            WorkItemLinks(item: task)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
            if let entry {
                CopilotRunBadge(entry: entry)
                    .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
            }
            // The send button takes the avatar's place while you point at the row, so nothing moves.
            let showsSend = copilot.isOn && entry == nil && isHovered
            ZStack {
                Avatar(name: task.assignedTo?.name, size: 18, isMe: isMine)
                    .opacity(showsSend ? 0 : 1)
                    .onTapGesture(perform: open)
                if showsSend {
                    CopilotSendButton(item: task)
                }
            }
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(isHovered ? 0.22 : 0.16) : Color.primary.opacity(isHovered ? 0.07 : 0))
        )
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .contextMenu {
            Button("Show Details", action: open)
            Button("Open in Azure DevOps") { sprint.open(task) }
            WorkItemOpenItems(item: task)
            StateMenuItems(item: task)
            CopilotSendMenuItems(item: task)
            moveItems
            LinkMenuItems(task.linkRef)
        }
        .rowActions(for: task.title, openTitle: "Show Details", open: open) {
            Button("Open in Azure DevOps") { sprint.open(task) }
            WorkItemOpenItems(item: task)
            StateMenuItems(item: task)
            CopilotSendMenuItems(item: task)
            moveItems
            LinkMenuItems(task.linkRef)
        }
        // A pull request in its links shows over its details, as from Where It Stands.
        .environment(\.itemNavigation, ItemNavigation(trail: [task.linkRef]) { showPage($0) })
    }

    /// What moves it to another sprint, after a divider, for one of yours outside the sprint.
    @ViewBuilder
    private var moveItems: some View {
        if let propose, moves.canMove(task) || moves.undoable?.key == task.key {
            Divider()
            SprintMoveMenuItems(item: task, propose: propose)
        }
    }
}

/// The stories that are done, while they're folded away: one line each, which shows its details.
private struct DoneStrip: View {
    let rows: [SprintBoard.Row]
    let selected: WorkItemKey?
    let open: (WorkItem) -> Void

    @EnvironmentObject private var sprint: SprintStore

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if let parent = row.parent {
                    if index > 0 {
                        Divider().padding(.leading, 40)
                    }
                    Button { open(parent) } label: {
                        HStack(spacing: 9) {
                            TypeBadge(item: parent, size: 18)
                            Text(parent.title)
                                .font(size: 12.5)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            if !row.tasks.isEmpty {
                                Text("\(row.tasks.count) \(row.tasks.count == 1 ? "task" : "tasks")")
                                    .font(size: 11)
                                    .foregroundStyle(.tertiary)
                            }
                            Avatar(name: parent.assignedTo?.name, size: 18)
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.accentColor.opacity(parent.key == selected ? 0.14 : 0))
                                .padding(3)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("\(parent.type) \(parent.id): \(parent.title)\nClick to see its details")
                    .contextMenu {
                        Button("Show Details") { open(parent) }
                        Button("Open in Azure DevOps") { sprint.open(parent) }
                        StateMenuItems(item: parent)
                    }
                }
            }
        }
        .background(GlassCard(cornerRadius: 16))
    }
}

/// Cards in columns, each going in the shortest column so far: no gaps under short cards.
struct MasonryLayout: Layout {
    var minColumnWidth: CGFloat = 320
    var spacing: CGFloat = 14

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // Asked for its ideal size, or as wide as it likes: two columns.
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? minColumnWidth * 2 + spacing
        return CGSize(width: width, height: arrange(width: width, subviews: subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = arrange(width: bounds.width, subviews: subviews).frames
        for (subview, frame) in zip(subviews, frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (frames: [CGRect], height: CGFloat) {
        let count = max(1, Int((width + spacing) / (minColumnWidth + spacing)))
        let columnWidth = (width - CGFloat(count - 1) * spacing) / CGFloat(count)
        var heights = Array(repeating: CGFloat(0), count: count)
        var frames: [CGRect] = []
        for subview in subviews {
            let column = heights.indices.min { heights[$0] < heights[$1] } ?? 0
            let height = subview.sizeThatFits(ProposedViewSize(width: columnWidth, height: nil)).height
            frames.append(CGRect(x: CGFloat(column) * (columnWidth + spacing), y: heights[column], width: columnWidth, height: height))
            heights[column] += height + spacing
        }
        return (frames, max(0, (heights.max() ?? 0) - spacing))
    }
}
