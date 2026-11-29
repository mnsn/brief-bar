import AppKit
import BriefBarCore
import SwiftUI

// MARK: How a stage looks

extension PullRequestStage {
    /// Its color, as the group or state it's closest to reads: Copilot's pink while its work goes on, Needs You's orange for
    /// your review, Waiting's blue for a teammate's, mint once approved, on its way to Ready to Complete's green, grey while
    /// it waits, Done's purple.
    package var nsColor: NSColor {
        switch self {
        case .inProgress: .systemPink
        case .yourReview: .systemOrange
        case .teammateReview: .systemBlue
        case .approved: .systemMint
        case .canMerge: .systemGreen
        case .waits: .systemGray
        case .merged: .systemPurple
        }
    }

    package var color: Color { Color(nsColor: nsColor) }

    /// Its color for words, such as its pill's name: `color` is for symbols and fills (`TextTint`).
    package var textColor: Color {
        switch self {
        case .inProgress: TextTint.pink.color
        case .yourReview: TextTint.orange.color
        case .teammateReview: TextTint.blue.color
        case .approved: TextTint.mint.color
        case .canMerge: TextTint.green.color
        case .waits: TextTint.gray.color
        case .merged: TextTint.purple.color
        }
    }
}

extension StageReading {
    /// Its stage's color, but Waits' gray for someone else's that waits for its author's changes (`waitsForItsAuthor`),
    /// which isn't your work in progress.
    package var nsColor: NSColor {
        waitsForItsAuthor ? PullRequestStage.waits.nsColor : stage.nsColor
    }

    package var color: Color { Color(nsColor: nsColor) }

    /// Its color for words, gray where `color` is.
    package var textColor: Color {
        waitsForItsAuthor ? PullRequestStage.waits.textColor : stage.textColor
    }
}

extension PullRequestOrder {
    /// The color a mission's graph draws a pull request in, on By Mission and the Map: its stage's, gray for someone else's
    /// that waits for its author's changes (`StageReading.color`), as `drawnStage(of:)` tells it; nil for one with none.
    package func drawnColor(of step: OrderStep) -> Color? {
        stage(of: step.ref)?.color ?? drawnStage(of: step)?.color
    }
}

/// A stage, as a pill: its symbol and name in its color, on its color, with ⌄ where a click opens its menu; a pull
/// request's in its reading's color, gray for someone else's that waits for its author's changes. Only how it looks:
/// `PullRequestStagePill` opens the menu, and a row that's a button puts the menu over it (`stageControls`).
package struct StagePillLabel: View {
    private let stage: PullRequestStage
    private let color: Color
    private let textColor: Color
    private let opensMenu: Bool

    package init(_ stage: PullRequestStage, opensMenu: Bool = true) {
        self.stage = stage
        color = stage.color
        textColor = stage.textColor
        self.opensMenu = opensMenu
    }

    package init(_ reading: StageReading, opensMenu: Bool = true) {
        stage = reading.stage
        color = reading.color
        textColor = reading.textColor
        self.opensMenu = opensMenu
    }

    package var body: some View {
        HStack(spacing: 3) {
            Image(systemName: stage.symbol)
                .font(size: 9, weight: .bold)
            Text(stage.title)
            if opensMenu {
                Image(systemName: "chevron.down")
                    .font(size: 7, weight: .bold)
                    .opacity(0.7)
            }
        }
        .font(size: 10.5, weight: .semibold)
        .lineLimit(1)
        .foregroundStyle(textColor)
        .padding(.leading, 5)
        .padding(.trailing, opensMenu ? 5 : 6)
        .padding(.vertical, 1.5)
        .background(Capsule().fill(color.opacity(0.17)))
        .overlay(Capsule().strokeBorder(color.opacity(0.7), lineWidth: 1))
        .fixedSize()
    }
}

/// A pull request's stage, where its pill can open its own menu, because what it's on isn't a button, such as its details.
/// (AzureDevOpsUI's `StagePill` is a pipeline's stage's.)
/// Merged's doesn't open: nothing changes it.
package struct PullRequestStagePill: View {
    private let ref: ItemRef
    private let reading: StageReading
    @ObservedObject private var order: PullRequestOrder
    private let now: Date

    package init(ref: ItemRef, reading: StageReading, order: PullRequestOrder, now: Date = Date()) {
        self.ref = ref
        self.reading = reading
        self.order = order
        self.now = now
    }

    package var body: some View {
        if reading.stage == .merged {
            StagePillLabel(.merged, opensMenu: false)
                .help(StageText.sentence(reading, now: now, name: order.name(of:)))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Stage: Merged")
        } else {
            Menu {
                StageMenuItems(ref: ref, order: order, now: now)
            } label: {
                StagePillLabel(reading)
            }
            .labelMenuStyle()
            .fixedSize()
            .help(StageText.sentence(reading, now: now, name: order.name(of:)) + "\nClick to change it")
            .stageAccessibility(reading, order: order, now: now)
        }
    }
}

extension View {
    /// What VoiceOver says of a stage's pill, a menu button: its stage, then why and who set it.
    fileprivate func stageAccessibility(_ reading: StageReading, order: PullRequestOrder, now: Date) -> some View {
        accessibilityLabel("Stage: \(reading.stage.title)")
            .accessibilityValue(StageWords.spokenWhy(reading, order: order, now: now))
            .accessibilityHint("Opens a menu to change it")
    }
}

/// What a stage says, as VoiceOver hears it.
package enum StageWords {
    /// "‘Cart’ finished, worked out by BriefBar", without the quotes VoiceOver would read.
    @MainActor
    package static func spokenWhy(_ reading: StageReading, order: PullRequestOrder, now: Date) -> String {
        SpokenText.unquoted(StageText.why(reading, name: order.name(of:), then: ", ") + ", " + StageText.spokenWho(reading, now: now, name: order.name(of:)))
    }

    /// For a row's or a card's value: "Your review, ‘Cart’ finished, worked out by BriefBar".
    @MainActor
    package static func spoken(_ reading: StageReading, order: PullRequestOrder, now: Date) -> String {
        reading.stage.title + ", " + spokenWhy(reading, order: order, now: now)
    }
}

// MARK: Its menu

/// A pull request's stage's menu, its pill's and Stage ▸ in its row's menus: what it is and why, the three stages you can
/// set, checked as it's in one, which choosing sets as yours, the checked one too; the two only BriefBar sets, dimmed with
/// why; then Finished My Review, Put Yours Back and Let BriefBar Decide, as they apply; once it merged, only what it is.
/// Undo heads it while your last change was to it, even once it has no stage left to show.
package struct StageMenuItems: View {
    private let ref: ItemRef
    @ObservedObject private var order: PullRequestOrder
    private let now: Date

    @Environment(\.stageUndoPlace) private var undoPlace

    package init(ref: ItemRef, order: PullRequestOrder, now: Date = Date()) {
        self.ref = ref
        self.order = order
        self.now = now
    }

    package var body: some View {
        let reading = order.stage(of: ref)
        if let change = order.lastStageChange, change.ref == ref {
            Button("Undo: \(change.words)") { StageCommand.undo(order) }
            if reading != nil { Divider() }
        }
        if let reading {
            Text(StageText.sentence(reading, now: now, name: order.name(of:)))
            if reading.stage != .merged { changes(reading) }
        }
    }

    @ViewBuilder
    private func changes(_ reading: StageReading) -> some View {
        // Someone else's asks for its own reviews: Finished My Review takes it off your board instead.
        let othersReviews = order.whyNotTeammateReview(ref)
        Divider()
        ForEach(PullRequestStage.settable, id: \.self) { stage in
            if stage == .teammateReview, let othersReviews, reading.stage != stage {
                Button {} label: {
                    Label(stage.title, systemImage: stage.symbol)
                    Text(othersReviews)
                }
                .disabled(true)
            } else {
                Toggle(isOn: Self.choice(stage, of: ref, reading: reading, order: order, undo: undoPlace)) {
                    Label(stage.title, systemImage: stage.symbol)
                }
                .disabled(stage == .teammateReview && othersReviews != nil)
            }
        }
        ForEach([PullRequestStage.approved, .canMerge, .waits], id: \.self) { stage in
            Button {} label: {
                Label(stage.title, systemImage: stage.symbol)
                if let why = StageText.whyNotSettable(stage) { Text(why) }
            }
            .disabled(true)
        }
        if reading.stage == .yourReview || reading.replaced != nil || reading.canLetBriefBarDecide {
            Divider()
        }
        if reading.stage == .yourReview {
            if othersReviews == nil {
                Button("Finished My Review → Teammate's Review") { StageCommand.finishedReview(ref, order: order, undo: undoPlace) }
            } else {
                Button {
                    StageCommand.finishedReview(ref, order: order, undo: undoPlace)
                } label: {
                    Text("Finished My Review")
                    Text(StageText.finishedOthersReview)
                }
            }
        }
        if let yours = reading.replaced {
            Button(StageText.putBack(yours, now: now)) { StageCommand.putYoursBack(ref, order: order, undo: undoPlace) }
        }
        if reading.canLetBriefBarDecide {
            Button("Let BriefBar Decide") { StageCommand.letBriefBarDecide(ref, order: order, undo: undoPlace) }
        }
    }

    /// A stage you can set, checked while it's in it. Choosing it sets it as yours, the one it's in too, so that one
    /// BriefBar decided stays there until you change it, as someone else's you review does once you've voted; one you set
    /// already is unchanged.
    /// - Parameter undo: where Undo is, for what VoiceOver hears once it's set.
    package static func choice(
        _ stage: PullRequestStage, of ref: ItemRef, reading: StageReading, order: PullRequestOrder,
        undo: StageUndoPlace = .stageMenu
    ) -> Binding<Bool> {
        Binding(get: { reading.stage == stage }, set: { _ in StageCommand.set(stage, of: ref, order: order, undo: undo) })
    }
}

/// Stage ▸, in a pull request's row's menus, while it has something: its stage, until it merged, or Undo of your last
/// change, which was to it, even once it has no stage left to show. A group of its own, as its order's is.
package struct StageSubmenu: View {
    private let ref: ItemRef
    @ObservedObject private var order: PullRequestOrder

    package init(ref: ItemRef, order: PullRequestOrder) {
        self.ref = ref
        self.order = order
    }

    package var body: some View {
        if order.isOn, order.offersStageMenu(for: ref) {
            Divider()
            Menu("Stage") {
                StageMenuItems(ref: ref, order: order)
            }
        }
    }
}

/// What VoiceOver offers on a row or a card to change its stage, in its rotor: Finished My Review, each stage you can move
/// it to, Put Yours Back and Let BriefBar Decide, as they apply; and Undo while your last change was to it, even once it has
/// no stage left to show.
package struct StageAccessibilityActions: View {
    private let ref: ItemRef
    @ObservedObject private var order: PullRequestOrder

    @Environment(\.stageUndoPlace) private var undoPlace

    package init(ref: ItemRef, order: PullRequestOrder) {
        self.ref = ref
        self.order = order
    }

    package var body: some View {
        let change = order.lastStageChange.flatMap { $0.ref == ref ? $0 : nil }
        let offered = StageAction.offered(for: order.stage(of: ref), canUndo: change != nil, isYours: order.isYours(ref))
        ForEach(offered, id: \.self) { action in
            Button(action == .undo ? "Undo: \(change?.words ?? "")" : action.title) {
                StageCommand.perform(action, on: ref, order: order, undo: undoPlace)
            }
        }
    }
}

/// Changes a stage as you ask, and says what became of it to VoiceOver: where it is now and where Undo is, or why it
/// couldn't be, with a beep.
@MainActor
package enum StageCommand {
    /// - Parameter undo: where you changed it, for where VoiceOver says Undo is.
    package static func perform(_ action: StageAction, on ref: ItemRef, order: PullRequestOrder, undo: StageUndoPlace = .stageMenu) {
        switch action {
        case .finishedReview: finishedReview(ref, order: order, undo: undo)
        case .move(let stage): set(stage, of: ref, order: order, undo: undo)
        case .putYoursBack: putYoursBack(ref, order: order, undo: undo)
        case .letBriefBarDecide: letBriefBarDecide(ref, order: order, undo: undo)
        case .undo: self.undo(order)
        }
    }

    package static func set(_ stage: PullRequestStage, of ref: ItemRef, order: PullRequestOrder, undo: StageUndoPlace = .stageMenu) {
        tell(order.setStage(stage, of: ref), ref: ref, order: order, undo: undo)
    }

    package static func finishedReview(_ ref: ItemRef, order: PullRequestOrder, undo: StageUndoPlace = .stageMenu) {
        tell(order.finishedReview(ref), ref: ref, order: order, undo: undo)
    }

    package static func putYoursBack(_ ref: ItemRef, order: PullRequestOrder, undo: StageUndoPlace = .stageMenu) {
        tell(order.putYoursBack(ref), ref: ref, order: order, undo: undo)
    }

    package static func letBriefBarDecide(_ ref: ItemRef, order: PullRequestOrder, undo: StageUndoPlace = .stageMenu) {
        tell(order.letBriefBarDecide(ref), ref: ref, order: order, undo: undo)
    }

    package static func undo(_ order: PullRequestOrder) {
        guard let ref = order.lastStageChange?.ref, order.undo() else { return }
        SpokenText.announce(StageText.undone(ref, to: order.stage(of: ref)))
    }

    private static func tell(_ outcome: StageChange.Outcome, ref: ItemRef, order: PullRequestOrder, undo: StageUndoPlace) {
        switch outcome {
        case .done:
            SpokenText.announce(StageText.changed(ref, to: order.stage(of: ref), undo: undo))
        case .unchanged:
            break
        case .refused(let why):
            ThisMac.beep()
            SpokenText.announce(why)
        }
    }
}

// MARK: Finished My Review

/// Finished My Review, as a button follows the pill of a pull request in Your review: only how it looks, for a row that's
/// a button, which puts the button over it (`stageControls`).
package struct FinishedReviewLabel: View {
    package init() {}

    package var body: some View {
        HStack(spacing: 3) {
            Text("Finished My Review")
            Image(systemName: "arrow.right")
                .font(size: 8.5, weight: .bold)
        }
        .font(size: 10.5, weight: .semibold)
        .lineLimit(1)
        .foregroundStyle(PullRequestStage.teammateReview.textColor)
        .padding(.horizontal, 6)
        .padding(.vertical, 1.5)
        .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(PullRequestStage.teammateReview.color.opacity(0.12)))
        .overlay(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .strokeBorder(PullRequestStage.teammateReview.color.opacity(0.55), lineWidth: 1)
        )
        .fixedSize()
    }
}

/// Finished My Review, where what it's on isn't a button: it's your teammates' turn now, or, on someone else's, it leaves your
/// board.
package struct FinishedReviewButton: View {
    private let ref: ItemRef
    private let order: PullRequestOrder

    @Environment(\.stageUndoPlace) private var undoPlace

    package init(ref: ItemRef, order: PullRequestOrder) {
        self.ref = ref
        self.order = order
    }

    package var body: some View {
        Button {
            StageCommand.finishedReview(ref, order: order, undo: undoPlace)
        } label: {
            FinishedReviewLabel()
        }
        .buttonStyle(.plain)
        .help(Self.help(for: ref, order: order))
    }

    package static let help = "You reviewed it: it's your teammates' turn. Moves it to Teammate's review"

    /// What it does to this one: on someone else's, it leaves your board, and your vote stays yours to cast.
    @MainActor
    package static func help(for ref: ItemRef, order: PullRequestOrder) -> String {
        order.whyNotTeammateReview(ref) == nil ? help : StageText.finishedOthersReview
    }
}

private struct StageUndoPlaceKey: EnvironmentKey {
    static let defaultValue = StageUndoPlace.stageMenu
}

extension EnvironmentValues {
    /// Where Undo is after you change a stage in these views, as VoiceOver tells it: in its stage's menu, or, on the Board,
    /// at the top of its lane once its card left the board.
    package var stageUndoPlace: StageUndoPlace {
        get { self[StageUndoPlaceKey.self] }
        set { self[StageUndoPlaceKey.self] = newValue }
    }
}

// MARK: Over a row that's a button

/// The parts of a stage line that are controls of their own.
package enum StageSpot: Hashable, Sendable {
    case pill
    case finishedReview
}

/// Where a row's stage pill and Finished My Review are, for their own controls over a row that's a button, which takes
/// every click on its label, as `ParentTag` does.
package struct StageSpots: PreferenceKey {
    package static var defaultValue: [StageSpot: Anchor<CGRect>] { [:] }

    package static func reduce(value: inout [StageSpot: Anchor<CGRect>], nextValue: () -> [StageSpot: Anchor<CGRect>]) {
        value.merge(nextValue()) { first, _ in first }
    }
}

extension View {
    /// Marks where a stage line's control is, inside a row that's a button: `stageControls` on the row puts the control there.
    package func stageSpot(_ spot: StageSpot) -> some View {
        anchorPreference(key: StageSpots.self, value: .bounds) { [spot: $0] }
    }

    /// Over a row that's a button: the stage pill's menu and Finished My Review, each where its spot is in the row; nothing
    /// without Pull Request Order. With the row's `activity`, focus on either is the row's too, so its actions show.
    package func stageControls(ref: ItemRef, order: PullRequestOrder?, now: Date, activity: RowActivity? = nil) -> some View {
        overlayPreferenceValue(StageSpots.self) { spots in
            if let order, !spots.isEmpty {
                StageControlsOverRow(spots: spots, ref: ref, order: order, now: now, activity: activity)
            }
        }
    }
}

private struct StageControlsOverRow: View {
    let spots: [StageSpot: Anchor<CGRect>]
    let ref: ItemRef
    @ObservedObject var order: PullRequestOrder
    let now: Date
    let activity: RowActivity?

    var body: some View {
        if let reading = order.stage(of: ref) {
            GeometryReader { proxy in
                if let pill = spots[.pill], reading.stage != .merged {
                    let frame = proxy[pill]
                    Menu {
                        StageMenuItems(ref: ref, order: order, now: now)
                    } label: {
                        Color.clear.contentShape(Capsule())
                            .frame(width: frame.width, height: frame.height)
                    }
                    .labelMenuStyle()
                    .frame(width: frame.width, height: frame.height)
                    .rowFocus(activity, .pill)
                    .offset(x: frame.minX, y: frame.minY)
                    .help(StageText.sentence(reading, now: now, name: order.name(of:)) + "\nClick to change it")
                    .stageAccessibility(reading, order: order, now: now)
                }
                if let finished = spots[.finishedReview], reading.stage == .yourReview {
                    let frame = proxy[finished]
                    Button {
                        StageCommand.finishedReview(ref, order: order)
                    } label: {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .frame(width: frame.width, height: frame.height)
                    .rowFocus(activity, .finishedReview)
                    .offset(x: frame.minX, y: frame.minY)
                    .help(FinishedReviewButton.help(for: ref, order: order))
                    .accessibilityLabel("Finished My Review")
                }
            }
        }
    }
}

// MARK: Undo

/// What your last change to a stage was, with Undo and ✕, under what shows the pull requests it's about: a mission's card
/// or its details. Nothing once you change something else, dismiss it, or Undo.
package struct StageUndoLine: View {
    private let refs: Set<ItemRef>
    @ObservedObject private var order: PullRequestOrder

    /// - Parameter refs: the pull requests it's under.
    package init(refs: Set<ItemRef>, order: PullRequestOrder) {
        self.refs = refs
        self.order = order
    }

    package var body: some View {
        if let change = order.lastStageChange, refs.contains(change.ref) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.uturn.backward.circle")
                    .foregroundStyle(.secondary)
                Text(change.words + ".")
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    StageCommand.undo(order)
                } label: {
                    Text("Undo").foregroundStyle(.tint)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 4)
                Button {
                    order.dismissLastChange()
                } label: {
                    Image(systemName: "xmark")
                        .font(size: 9, weight: .bold)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Dismiss")
                .accessibilityLabel("Dismiss")
            }
            .font(size: 11)
            .accessibilityElement(children: .contain)
        }
    }
}
