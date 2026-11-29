import AppKit
import BriefBarCore
import SwiftUI

// By Mission's Map: each mission a band, a graph from left to right in merge waves, as GitHub Actions' visualization graph
// and Airflow's grid lay runs out. Columns are what merged, then what can merge now, then what comes after; lanes are the
// sessions that opened its pull requests. Only lines from a pull request to one that comes right after it join them.

/// A mission's band in the Map: its header, the task or work item most of its pull requests go with, and the graph,
/// which scrolls sideways when it's wide. Above `OrderMap.mostPullRequests` pull requests, its list instead, with why.
package struct MissionBand: View {
    let mission: OrderMission
    let place: String?
    /// Its badge is the work item most of its pull requests are linked to, "5101 Save items for later", as Show Links has
    /// them now.
    @ObservedObject var links: Links
    let isSelected: (ItemRef) -> Bool
    /// What clicking a node does: what clicking its row does, or opening it where it lives.
    let select: (ItemRef) -> Void
    /// Its list, for a mission too big to draw.
    let list: () -> AnyView
    @ObservedObject var order: PullRequestOrder
    /// Its lane on the Board, for its next steps under its header; nil where its pull requests have no stages.
    let lane: BoardLane?

    package init(
        mission: OrderMission, place: String?, links: Links, order: PullRequestOrder, lane: BoardLane? = nil,
        isSelected: @escaping (ItemRef) -> Bool, select: @escaping (ItemRef) -> Void, list: @escaping () -> AnyView
    ) {
        self.mission = mission
        self.place = place
        self.links = links
        self.order = order
        self.lane = lane
        self.isSelected = isSelected
        self.select = select
        self.list = list
    }

    package var body: some View {
        if let map = OrderMap(mission) {
            VStack(alignment: .leading, spacing: 6) {
                // A mission's story shows in its header already.
                let badge = mission.story == nil ? OrderBadge.workItem(of: mission, links: links) : nil
                MissionHeader(mission: mission, order: order, place: [place, badge].compactMap { $0 }.joined(separator: " · "))
                SplitSuggestionView(mission: mission, order: order, select: select)
                if let lane {
                    MissionNextStepsLine(lane: lane, order: order, select: select)
                        .padding(.horizontal, 4)
                }
                ScrollView(.horizontal) {
                    OrderMapGrid(map: map, mission: mission, order: order, isSelected: isSelected, select: select)
                        .padding(12)
                }
                .scrollBounceBehavior(.basedOnSize)
                .background(GlassCard(cornerRadius: 18))
                if order.said.contains(where: { $0.mission == mission.key }) {
                    OrderUndoLine(order: order, in: mission.key)
                        .padding(.horizontal, 12)
                }
            }
            .id(mission.key)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Label(OrderText.tooManyToDraw(mission.pullRequestCount), systemImage: "list.bullet")
                    .font(size: 11.5)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                list()
            }
        }
    }
}

/// The Map's Reviews band, first, as the Board's Reviews lane is (`BoardLane.Kind.reviews`): others' pull requests in none
/// of your missions, which you review or someone sent you, in the order of the Board's columns. One that waits for its
/// author's changes is gray, then those that wait for your review, then those you approved, faded with Approved's seal.
/// They go in no order of yours, so no line joins them, and it never folds, as no band of the Map does.
package struct ReviewsBand: View {
    let lane: BoardLane
    @ObservedObject var order: PullRequestOrder
    let isSelected: (ItemRef) -> Bool
    /// What clicking a node does: what clicking its row does, or opening it where it lives.
    let select: (ItemRef) -> Void

    @Environment(\.textScale) private var textScale

    package init(
        lane: BoardLane, order: PullRequestOrder, isSelected: @escaping (ItemRef) -> Bool, select: @escaping (ItemRef) -> Void
    ) {
        self.lane = lane
        self.order = order
        self.isSelected = isSelected
        self.select = select
    }

    package var body: some View {
        let names = order.names
        VStack(alignment: .leading, spacing: 6) {
            Text(BoardText.reviews)
                .font(size: 15, weight: .semibold)
                .padding(.horizontal, 4)
                .help(BoardText.reviewsHelp)
                .accessibilityAddTraits(.isHeader)
            FlowLayout(spacing: 10 * textScale, lineSpacing: 10 * textScale) {
                ForEach(lane.cards, id: \.ref) { card in
                    OrderMapNode(
                        ref: card.ref, item: order.describe(card.ref), isSelected: isSelected(card.ref), isDimmed: false,
                        width: OrderMapNode.width * textScale, height: OrderMapNode.height * textScale,
                        workers: order.sessionsWorking(on: card.ref).compactMap(order.describe), names: names,
                        menu: MissionMenuContext.of(card.ref, order: order),
                        stageColor: card.reading.color, youApprovedIt: card.reading.youApprovedIt,
                        stageWords: .of(card.reading, order: order)
                    ) {
                        select(card.ref)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GlassCard(cornerRadius: 18))
            .accessibilityElement(children: .contain)
        }
    }
}

/// The graph of a mission's band: column titles, its sessions' lanes with their names, the lines between its pull requests
/// and their nodes, each a button in merge order, as VoiceOver reads them.
struct OrderMapGrid: View {
    let map: OrderMap
    let mission: OrderMission
    @ObservedObject var order: PullRequestOrder
    let isSelected: (ItemRef) -> Bool
    let select: (ItemRef) -> Void

    @LocalState private var hovered: ItemRef?
    @Environment(\.textScale) private var textScale

    private struct Metrics {
        let scale: CGFloat
        var label: CGFloat { 112 * scale }
        var title: CGFloat { 20 * scale }
        var nodeWidth: CGFloat { OrderMapNode.width * scale }
        var nodeHeight: CGFloat { OrderMapNode.height * scale }
        var columnGap: CGFloat { 36 * scale }
        var rowGap: CGFloat { 10 * scale }

        func x(_ column: Int) -> CGFloat { label + CGFloat(column) * (nodeWidth + columnGap) }
        func y(_ row: Int) -> CGFloat { title + CGFloat(row) * (nodeHeight + rowGap) }
    }

    var body: some View {
        let metrics = Metrics(scale: textScale)
        let rows = map.lanes.map { $0.row + $0.height }.max() ?? 1
        let width = metrics.x(map.columns.count) - metrics.columnGap
        let height = metrics.y(rows) - metrics.rowGap
        let lit = hovered.map { OrderLine.related(to: $0, by: map.lines) }
        let steps = Dictionary(mission.steps.map { ($0.ref, $0) }, uniquingKeysWith: { first, _ in first })
        let names = order.names
        ZStack(alignment: .topLeading) {
            lanes(metrics, width: width)
            columnTitles(metrics)
            Canvas { context, _ in
                for line in map.lines {
                    draw(line, in: &context, metrics: metrics, lit: lit)
                }
            }
            .frame(width: width, height: height)
            .accessibilityHidden(true)
            ForEach(Array(map.nodes.enumerated()), id: \.element.ref) { index, node in
                if let step = steps[node.ref] {
                    OrderMapNode(
                        ref: node.ref, step: step, item: order.describe(node.ref), isSelected: isSelected(node.ref),
                        isDimmed: lit.map { !$0.contains(node.ref) } ?? false, width: metrics.nodeWidth, height: metrics.nodeHeight,
                        workers: order.sessionsWorking(on: node.ref).compactMap(order.describe), names: names,
                        elsewhere: OrderText.elsewhere(step, in: mission, missions: order.missions, names: names),
                        menu: MissionMenuContext.of(node.ref, order: order, mission: mission.key),
                        stageColor: order.drawnColor(of: step),
                        youApprovedIt: order.stage(of: node.ref)?.youApprovedIt == true,
                        stageWords: order.stage(of: node.ref).map { .of($0, order: order) }
                    ) {
                        select(node.ref)
                    }
                    .onHover { inside in
                        if inside {
                            hovered = node.ref
                        } else if hovered == node.ref {
                            hovered = nil
                        }
                    }
                    .offset(x: metrics.x(node.column), y: metrics.y(node.row))
                    .accessibilitySortPriority(Double(map.nodes.count - index))
                }
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .accessibilityElement(children: .contain)
    }

    /// The sessions' lanes: each one's name on the left, with what it told BriefBar it's working on now, a quiet line
    /// between them.
    private func lanes(_ metrics: Metrics, width: CGFloat) -> some View {
        ForEach(Array(map.lanes.enumerated()), id: \.offset) { index, lane in
            let top = metrics.y(lane.row)
            let laneHeight = CGFloat(lane.height) * (metrics.nodeHeight + metrics.rowGap) - metrics.rowGap
            let name = lane.session.flatMap(order.name(of:)).map { "‘\($0)’" } ?? "No session"
            let working = lane.session.flatMap { Self.working(of: $0, order: order) }
            ZStack(alignment: .topLeading) {
                if index > 0 {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.15))
                        .frame(width: width, height: 1)
                        .offset(y: -metrics.rowGap / 2)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(name)
                        .font(size: 11, weight: .medium)
                        .foregroundStyle(.secondary)
                        .lineLimit(working == nil ? 2 : 1)
                    if let working {
                        Text(working.text)
                            .font(size: 10, weight: .medium)
                            .foregroundStyle(working.color)
                            .lineLimit(2)
                            .truncationMode(.tail)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(width: metrics.label - 12 * textScale, height: laneHeight, alignment: .leading)
                .help(working.map { "\(name): \($0.text)" } ?? "")
                .accessibilityElement(children: .combine)
                .accessibilityHidden(working == nil)
            }
            .offset(y: top)
        }
    }

    /// What a lane's session told BriefBar it's working on now (`SessionUpdates`), with where it stands, in the color of
    /// its capsule: "Working on 5124", "Needs you · on 5124 and !4102", "Done · on 5124 and 2 more". Nil when it told
    /// nothing, or that doesn't show.
    static func working(of session: ItemRef, order: PullRequestOrder) -> (text: String, color: Color)? {
        let refs = order.workingOn(session)
        guard !refs.isEmpty else { return nil }
        let item = order.describe(session)
        let labels = refs.map(\.shortOrderLabel)
        let what = labels.count <= 2 ? labels.joined(separator: " and ") : "\(labels[0]) and \(labels.count - 1) more"
        let text = if item?.state == .running {
            "Working on \(what)"
        } else if let word = item?.stateWord {
            "\(word) · on \(what)"
        } else {
            "On \(what)"
        }
        return (text, item?.textColor ?? .secondary)
    }

    private func columnTitles(_ metrics: Metrics) -> some View {
        ForEach(Array(map.columns.enumerated()), id: \.offset) { index, column in
            if let title = OrderText.title(of: column) {
                Text(title)
                    .font(size: 11, weight: .semibold)
                    .foregroundStyle(.secondary)
                    .offset(x: metrics.x(index))
                    .accessibilityHidden(true)
            }
        }
    }

    private func draw(_ line: OrderLine, in context: inout GraphicsContext, metrics: Metrics, lit: Set<ItemRef>?) {
        guard let from = map.nodes.first(where: { $0.ref == line.edge.before }),
              let to = map.nodes.first(where: { $0.ref == line.edge.after })
        else { return }
        let start = CGPoint(x: metrics.x(from.column) + metrics.nodeWidth, y: metrics.y(from.row) + metrics.nodeHeight / 2)
        let end = CGPoint(x: metrics.x(to.column), y: metrics.y(to.row) + metrics.nodeHeight / 2)
        let reach = max(12 * metrics.scale, (end.x - start.x) / 2)
        var path = Path()
        path.move(to: start)
        path.addCurve(to: end, control1: CGPoint(x: start.x + reach, y: start.y), control2: CGPoint(x: end.x - reach, y: end.y))
        let isLit = lit.map { $0.contains(line.edge.before) && $0.contains(line.edge.after) }
        let color: Color = switch isLit {
        case nil: .secondary.opacity(0.6)
        case true?: .accentColor
        case false?: .secondary.opacity(0.18)
        }
        let width = 1.5 * metrics.scale
        let style = line.style == .solid
            ? StrokeStyle(lineWidth: width, lineCap: .round)
            : StrokeStyle(lineWidth: width, lineCap: .round, dash: [3 * metrics.scale, 3 * metrics.scale])
        context.stroke(path, with: .color(color), style: style)
        // Its arrowhead.
        let size = 4.5 * metrics.scale
        var head = Path()
        head.move(to: end)
        head.addLine(to: CGPoint(x: end.x - size, y: end.y - size * 0.6))
        head.addLine(to: CGPoint(x: end.x - size, y: end.y + size * 0.6))
        head.closeSubpath()
        context.fill(head, with: .color(color))
    }
}

/// A pull request's node in the Map: its mark, its number, with its author's avatar and first name where it isn't yours,
/// and a short title, in its stage's color, or its status's without one: gray for someone else's that waits for its
/// author's changes, and faded, with Approved's seal, for someone else's you approved. A click does what clicking its row
/// does.
struct OrderMapNode: View {
    let ref: ItemRef
    /// Where it stands in its mission's order; nil in the Reviews band, which is in no mission: no mark, and nothing said of
    /// an order.
    var step: OrderStep?
    /// How its source shows it, when one that's on lists it.
    let item: LinkedItem?
    let isSelected: Bool
    let isDimmed: Bool
    let width: CGFloat
    let height: CGFloat
    /// The sessions that told BriefBar they're working on it now (`SessionUpdates`).
    var workers: [LinkedItem] = []
    /// What names sessions and missions in what it says.
    var names: OrderNames = .none
    /// What it waits for that the Map doesn't show, with no line there, and where that is (`OrderText.elsewhere`).
    var elsewhere: String? = nil
    /// Its Mission menu, on its right-click and as VoiceOver's actions; nil for one you can't change, such as GitHub's.
    var menu: MissionMenuContext? = nil
    /// Its stage's color, which it takes (`PullRequestOrder.drawnColor(of:)`); nil for one with no stage.
    var stageColor: Color?
    /// It's someone else's you approved (`StageReading.youApprovedIt`): faded, with Approved's seal, as its card is.
    var youApprovedIt = false
    /// Its stage, why and who set it, as VoiceOver says it and its tooltip shows it.
    var stageWords: StageDescription?
    let action: () -> Void

    struct StageDescription {
        let spoken: String
        let shown: String

        /// What a node says of its stage: aloud, "Stage: Your review, Cart finished, worked out by BriefBar", and in its
        /// tooltip, "Your review: ‘Cart’ finished. Worked out by BriefBar."
        @MainActor
        static func of(_ reading: StageReading, order: PullRequestOrder) -> StageDescription {
            StageDescription(
                spoken: "Stage: " + StageWords.spoken(reading, order: order, now: order.currentDate),
                shown: StageText.sentence(reading, now: order.currentDate, name: order.name(of:))
            )
        }
    }

    /// Its size, before the text size scales it.
    static let width: CGFloat = 172
    static let height: CGFloat = 40

    /// How faded someone else's node you approved is, as its card on the Board is.
    static let approvedOpacity = 0.6

    var body: some View {
        let color = stageColor ?? item?.color ?? .secondary
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        Button(action: action) {
            HStack(spacing: 7) {
                OrderNodeMark(step?.standing.marker ?? .none, color: stageColor)
                VStack(alignment: .leading, spacing: 1) {
                    // Its author's first name gives way where it doesn't fit; never its number or their avatar.
                    ViewThatFits(in: .horizontal) {
                        label(named: true)
                        label(named: false)
                    }
                    Text(item?.title ?? step.flatMap(OrderText.capsule) ?? "")
                        .font(size: 10.5)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                Spacer(minLength: 0)
                if youApprovedIt {
                    Image(systemName: PullRequestStage.approved.symbol)
                        .font(size: 10, weight: .bold)
                        .foregroundStyle(PullRequestStage.approved.color)
                        .accessibilityHidden(true)
                }
                if let worker = workers.first {
                    Image(systemName: "waveform.path.ecg")
                        .font(size: 9, weight: .semibold)
                        .foregroundStyle(worker.color)
                }
            }
            .padding(.horizontal, 8)
            .frame(width: width, height: height)
            .background(shape.fill(color.opacity(0.12)))
            .overlay(shape.strokeBorder(isSelected ? Color.clear : color.opacity(0.35), lineWidth: 1))
            // Faded where it's someone else's you approved; the ring of the one you selected isn't.
            .opacity(youApprovedIt ? Self.approvedOpacity : 1)
            .overlay {
                if isSelected { shape.strokeBorder(Color.accentColor, lineWidth: 2) }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .disabled(!canOpen)
        .opacity(isDimmed ? 0.45 : 1)
        .help(help)
        .contextMenu {
            if let menu { MissionMenu(ref, context: menu) }
        }
        .accessibilityLabel([ref.shortOrderLabel, item?.title].compactMap { $0 }.joined(separator: " "))
        .accessibilityValue(([by, item?.status, stageWords?.spoken, sentence, elsewhere].compactMap { $0 } + workerLines).joined(separator: ", "))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .missionActions(ref, context: menu)
    }

    /// Its number, ✎ where your change decides where it stands, and, where it isn't yours, its author's avatar, with their
    /// first name where `named`.
    private func label(named: Bool) -> some View {
        HStack(spacing: 3) {
            Text(ref.shortOrderLabel)
                .font(size: 11, weight: .semibold)
                .monospacedDigit()
                .fixedSize()
            if step?.isYours == true {
                Image(systemName: "pencil")
                    .font(size: 9, weight: .semibold)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            if let author = item?.author {
                AuthorTag(author, size: 10.5, showsName: named)
                    .padding(.leading, 1)
            }
        }
    }

    /// Whose it is, where it isn't yours: "By Jordan Lee".
    private var by: String? {
        item?.author.map(AuthorTag.spoken)
    }

    /// Whether clicking it can show it or open it, as its placeholder row's click can: a source that's on lists it, or it's
    /// on GitHub. One BriefBar can't see, such as an Azure DevOps pull request no list has, does nothing.
    private var canOpen: Bool {
        item?.open != nil || item?.show != nil || ref.kind == .gitHubPullRequest
    }

    private var help: String {
        ([[ref.fullOrderLabel, item?.title].compactMap { $0 }.joined(separator: " "), by, item?.status, stageWords?.shown, sentence,
          elsewhere]
            .compactMap { $0 } + workerLines)
            .joined(separator: "\n")
    }

    /// Where it stands in its mission's order, in words; nil in the Reviews band.
    private var sentence: String? {
        step.flatMap { OrderText.sentence(of: $0, names: names) }
    }

    /// "‘Fix the review comments’ works on it: Working", for each session that told BriefBar so.
    private var workerLines: [String] {
        workers.map { worker in
            "‘\(worker.label)’ works on it" + (worker.stateWord.map { ": \($0)" } ?? "")
        }
    }
}

/// Under the Map: the pull requests it doesn't draw, as they're in no mission, and the way to List.
package struct NotInAMissionLine: View {
    let inNoMission: Int
    /// Those stacked with a mission's pull requests but not in its order.
    let notInOrder: Int
    let showList: () -> Void

    package init(inNoMission: Int, notInOrder: Int = 0, showList: @escaping () -> Void) {
        self.inNoMission = inNoMission
        self.notInOrder = notInOrder
        self.showList = showList
    }

    package var body: some View {
        if let text = OrderText.notOnTheMap(inNoMission: inNoMission, notInOrder: notInOrder) {
            HStack(spacing: 6) {
                Text(text)
                    .foregroundStyle(.secondary)
                Button("Show List", action: showList)
                    .buttonStyle(.borderless)
            }
            .font(size: 12)
            .padding(.horizontal, 4)
        }
    }
}

/// The badge of a mission's band: the work item most of its pull requests are linked to, through Show Links or Azure
/// DevOps, "5101 Save items for later"; nil while Show Links is off, or when none is.
@MainActor
package enum OrderBadge {
    package static func workItem(of mission: OrderMission, links: Links) -> String? {
        var counts: [ItemRef: Int] = [:]
        for step in mission.steps {
            for connection in links.connections(of: step.ref) where connection.item.ref.kind == .workItem {
                counts[connection.item.ref, default: 0] += 1
            }
        }
        guard let best = counts.max(by: { ($0.value, $1.key) < ($1.value, $0.key) })?.key else { return nil }
        let item = links.describe(best)
        return item.label == item.title ? item.title : "\(item.label) \(item.title)"
    }
}
