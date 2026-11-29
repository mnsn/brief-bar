import BriefBarCore
import BriefBarUI
import Combine
import Foundation
import SwiftUI
import Testing

/// The time, as a test moves it on.
@MainActor
private final class Clock {
    var now = Date(timeIntervalSince1970: 1_792_000_000)

    func advance(days: Double) {
        now = now.addingTimeInterval(days * 86_400)
    }
}

@MainActor
@Suite struct OrderServiceTests {
    private static let planID = UUID(uuidString: "11111111-2222-4333-8444-555555555555")!
    private static let repository = "contoso/7d3f9a12/shop-web"

    private static func ref(_ number: Int) -> ItemRef {
        .pullRequest(organization: "contoso", number: number)
    }

    private static func link(_ number: Int) -> String {
        "https://dev.azure.com/contoso/shop/_git/shop-web/pullrequest/\(number)"
    }

    /// An Azure DevOps pull request from a branch, into another.
    private static func ado(_ number: Int, from source: String, into target: String = "main", state: PullRequestState = .open)
        -> OrderPullRequest {
        OrderPullRequest(
            ref: ref(number), repository: repository, sourceBranch: source, targetBranch: target, author: "robin", state: state,
            createdAt: Date(timeIntervalSince1970: 1_791_000_000 + Double(number))
        )
    }

    /// The preferences, with an order a session told, of !4101, then !4102 after it.
    private static func defaults(on: Bool, order: [OrderRequest.Entry]? = nil) throws -> MemoryDefaults {
        let defaults = MemoryDefaults()
        if on { defaults.set(true, forKey: PullRequestOrderSetting.defaultsKey) }
        var orders = DeclaredOrders()
        try orders.apply(
            OrderRequest(entries: order ?? [.init(link: link(4101)), .init(link: link(4102), after: ["4101"])]),
            now: Date(timeIntervalSince1970: 1_791_900_000), newID: planID
        )
        orders.save(to: defaults)
        return defaults
    }

    private static func service(_ defaults: MemoryDefaults, isDemo: Bool = false, clock: Clock = Clock()) -> PullRequestOrder {
        PullRequestOrder(defaults: defaults, isDemo: isDemo, now: { clock.now })
    }

    @Test func itsOffUntilTurnedOnAndReadsNothingMeanwhile() throws {
        let defaults = try Self.defaults(on: false)
        let order = Self.service(defaults)

        #expect(!order.isOn)
        #expect(order.orders.plans.isEmpty)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding")])
        #expect(order.missions.isEmpty)

        order.setOn(true)

        #expect(order.isOn && PullRequestOrderSetting.isOn(in: defaults))
        #expect(order.orders.plans.map(\.id) == [Self.planID])
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")])
        let mission = try #require(order.missions.first)
        #expect(mission.key == .plan(Self.planID))
        #expect(mission.steps.map(\.standing) == [.next, .waiting(open: [Self.ref(4101)], unknown: [])])
    }

    /// Off again, it shows nothing and forgets what the sources told, but keeps the orders in the preferences.
    @Test func turnedOffItKeepsTheOrdersUnused() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding")])
        order.setFocus(.plan(Self.planID))
        #expect(!order.missions.isEmpty)

        order.setOn(false)

        #expect(order.missions.isEmpty && order.orders.plans.isEmpty && order.focus == nil)
        #expect(!PullRequestOrderSetting.isOn(in: defaults))
        #expect(DeclaredOrders.load(from: defaults).plans.map(\.id) == [Self.planID])
        #expect(OrderFocus.load(from: defaults) == .plan(Self.planID))
        order.setOn(true)
        #expect(order.focus == .plan(Self.planID))
        // Each source tells it again, as it sees it on.
        #expect(order.missions.first?.steps.first?.status == .unknown(.sourceOff))
    }

    /// What a source shows: a pull request that targets another's branch goes after it, and a source that stopped can't
    /// be seen.
    @Test func missionsFollowWhatTheSourcesShow() throws {
        let order = Self.service(try Self.defaults(on: true, order: [.init(link: Self.link(4110))]))
        order.publish(.azureDevOps, pullRequests: [
            Self.ado(4103, from: "robin/totals"), Self.ado(4104, from: "robin/totals-ui", into: "robin/totals"),
        ])

        let chain = try #require(order.missions.first { $0.key == .chain(Self.ref(4103)) })
        #expect(chain.steps.map(\.ref) == [Self.ref(4103), Self.ref(4104)])
        #expect(order.missions.first { $0.key == .plan(Self.planID) }?.steps.first?.status == .unknown(.notListed))

        order.withdraw(.azureDevOps)

        #expect(order.missions.first { $0.key == .plan(Self.planID) }?.steps.first?.status == .unknown(.sourceOff))
        #expect(!order.missions.contains { $0.key == .chain(Self.ref(4103)) })
    }

    /// Once BriefBar saw a pull request an order names merge, it keeps that after Done stops listing it; of others, it
    /// keeps nothing.
    @Test func whatMergedIsKeptForWhatOrdersName() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        order.publish(.azureDevOps, pullRequests: [
            Self.ado(4101, from: "robin/rounding", state: .merged), Self.ado(4102, from: "robin/cart"),
            Self.ado(4090, from: "robin/other", state: .merged),
        ])
        let merged = clock.now

        clock.advance(days: 1)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4102, from: "robin/cart")])

        let mission = try #require(order.missions.first { $0.key == .plan(Self.planID) })
        #expect(mission.steps.map(\.status) == [.merged, .open])
        #expect(mission.steps.last?.standing == .next)
        let evidence = OrderEvidence.load(from: defaults)
        #expect(evidence.records == [Self.ref(4101): .init(outcome: .merged, observedAt: merged, witness: .list)])
    }

    /// An order whose every pull request merged or closed goes two weeks after the last, with what was kept of them, and
    /// Focus on it.
    @Test func anOrderThatFinishedGoesTwoWeeksLater() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        order.setFocus(.plan(Self.planID))
        order.publish(.azureDevOps, pullRequests: [
            Self.ado(4101, from: "robin/rounding", state: .merged), Self.ado(4102, from: "robin/cart", state: .closed),
        ])
        #expect(order.missions.first?.isFinished == true)

        clock.advance(days: 15)
        order.publish(.azureDevOps, pullRequests: [])

        #expect(order.orders.plans.isEmpty && order.missions.isEmpty && order.focus == nil)
        #expect(DeclaredOrders.load(from: defaults).plans.isEmpty)
        #expect(OrderEvidence.load(from: defaults).records.isEmpty)
        #expect(OrderFocus.load(from: defaults) == nil)
    }

    /// Time alone changes missions, which its hourly clock looks at: a quiet order shows as stale after 30 days, and a
    /// finished one goes two weeks later, though the sources show nothing new.
    @Test func timeAloneMarksAQuietOrderStaleAndAFinishedOneGoes() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")])
        #expect(order.missions.first?.isStale == false)

        clock.advance(days: 31)
        order.timePassed()

        #expect(order.missions.first?.isStale == true)
        order.publish(.azureDevOps, pullRequests: [
            Self.ado(4101, from: "robin/rounding", state: .merged), Self.ado(4102, from: "robin/cart", state: .closed),
        ])
        #expect(order.missions.first?.isFinished == true)
        clock.advance(days: 15)
        order.timePassed()
        #expect(order.orders.plans.isEmpty && order.missions.isEmpty)
    }

    /// A mission's bar stays within its width, however many pull requests it has: its parts narrow, then it's one bar.
    @Test func aMissionsBarFitsItsWidthWhateverItsCount() throws {
        #expect(try #require(OrderProgressBar.parts(5)) == (width: 9, gap: 2))
        for count in 1...DeclaredOrders.mostPullRequests {
            guard let parts = OrderProgressBar.parts(count) else {
                #expect(count > 30)
                continue
            }
            let total = CGFloat(count) * parts.width + CGFloat(count - 1) * parts.gap
            #expect(total <= OrderProgressBar.widest + 0.001, "\(count) parts: \(total)")
        }
        #expect(OrderProgressBar.parts(DeclaredOrders.mostPullRequests) == nil)
    }

    @Test func theMissionYouFocusOnComesFirstUntilItsOrderIsForgotten() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [
            Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart"),
            Self.ado(4103, from: "robin/totals"), Self.ado(4104, from: "robin/totals-ui", into: "robin/totals"),
        ])

        order.setFocus(.chain(Self.ref(4103)))

        #expect(order.missions.first?.key == .chain(Self.ref(4103)) && order.missions.first?.isFocused == true)
        #expect(OrderFocus.load(from: defaults) == .chain(Self.ref(4103)))
        order.setFocus(.plan(Self.planID))
        #expect(order.missions.first?.key == .plan(Self.planID))

        order.forget(order: Self.planID)

        #expect(order.focus == nil && OrderFocus.load(from: defaults) == nil)
        #expect(!order.missions.contains { $0.key == .plan(Self.planID) })
        #expect(DeclaredOrders.load(from: defaults).plans.isEmpty)
    }

    /// Turning a source off forgets its pull requests everywhere, though Pull Request Order is off.
    @Test func turningASourceOffForgetsItsPullRequestsEvenWhileOff() throws {
        let gitHub = "https://github.com/octo/storefront/pull/7"
        let defaults = try Self.defaults(on: false, order: [.init(link: Self.link(4101)), .init(link: gitHub, after: ["4101"])])
        OrderEvidence(records: [Self.ref(4101): .init(outcome: .merged, observedAt: Date(), witness: .list)]).save(to: defaults)
        OrderFocus.save(.chain(Self.ref(4101)), to: defaults)
        let order = Self.service(defaults)

        order.forget(.azureDevOps)

        let plan = try #require(DeclaredOrders.load(from: defaults).plans.first)
        #expect(plan.refs == [.gitHubPullRequest(repository: "octo/storefront", number: 7)] && plan.revision == 2)
        #expect(OrderEvidence.load(from: defaults).records.isEmpty)
        #expect(OrderFocus.load(from: defaults) == nil)
        #expect(!order.isOn && order.orders.plans.isEmpty)
    }

    /// Turning Copilot off forgets which sessions told the orders, and the pull requests opened under a session, when
    /// that's what you focus on.
    @Test func turningCopilotOffForgetsItsSessions() throws {
        let coordinator = try #require(ItemRef.session("3c1d7e52-9a40-4b6f-8e21-5f0b2c7d9a10"))
        let defaults = MemoryDefaults()
        defaults.set(true, forKey: PullRequestOrderSetting.defaultsKey)
        var orders = DeclaredOrders()
        try orders.apply(OrderRequest(session: coordinator.id, entries: [.init(link: Self.link(4101))]), newID: Self.planID)
        orders.save(to: defaults)
        let order = Self.service(defaults)
        order.setFocus(.family(coordinator))
        order.publish(.copilot, sessions: [OrderSession(ref: coordinator, pullRequests: [Self.ref(4101)])])

        order.forget(.copilot)

        #expect(order.orders.plans.map(\.declaredBy) == [nil] && order.focus == nil)
        #expect(DeclaredOrders.load(from: defaults).plans.map(\.declaredBy) == [nil])
        #expect(OrderFocus.load(from: defaults) == nil)
        #expect(order.describe(coordinator) == nil)
    }

    @Test func forgetAllForgetsEveryOrderAndWhatWasKeptOfThem() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding", state: .merged)])
        order.setFocus(.plan(Self.planID))

        order.forgetAll()

        #expect(order.orders.plans.isEmpty && order.focus == nil && order.missions.isEmpty)
        for key in [DeclaredOrders.defaultsKey, OrderEvidence.defaultsKey, OrderFocus.defaultsKey] {
            #expect(defaults.object(forKey: key) == nil, "\(key)")
        }
    }

    /// What an agent tells through `--mcp` shows once the app reads the orders again, as it does when told they changed.
    @Test func anOrderAnAgentToldShowsOnceReadAgain() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        var orders = DeclaredOrders.load(from: defaults)
        let told = try orders.apply(OrderRequest(entries: [.init(link: Self.link(4120))]))
        orders.save(to: defaults)

        order.reloadOrders()

        #expect(order.orders.plans.map(\.id) == [Self.planID, told.id])
        #expect(order.missions.contains { $0.key == .plan(told.id) })
    }

    @Test func itSaysHowTheSourcesThingsLook() throws {
        let order = Self.service(try Self.defaults(on: true))
        let item = LinkedItem(
            ref: Self.ref(4101), label: "!4101", title: "Round coupon totals", symbol: "arrow.triangle.pull", color: .blue
        )

        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding")], items: [item])

        #expect(order.describe(Self.ref(4101)) == item)
        #expect(order.describe(Self.ref(4102)) == nil)
        order.withdraw(.azureDevOps)
        #expect(order.describe(Self.ref(4101)) == nil)
    }

    /// A teammate's new name shows on their pull request at once, even when it's all that changed, as when they change
    /// their name in Azure DevOps.
    @Test func aNewNameForAPullRequestsAuthorShowsAtOnce() throws {
        let order = Self.service(try Self.defaults(on: true))
        let pullRequests = [Self.ado(4101, from: "robin/rounding")]
        var item = LinkedItem(
            ref: Self.ref(4101), label: "!4101", title: "Round coupon totals", symbol: "arrow.triangle.pull", color: .blue,
            author: "Sam Rivera"
        )
        order.publish(.azureDevOps, pullRequests: pullRequests, items: [item])
        var changes = 0
        let watching = order.objectWillChange.sink { changes += 1 }

        item.author = "Sam Ortega"
        order.publish(.azureDevOps, pullRequests: pullRequests, items: [item])

        #expect(order.describe(Self.ref(4101))?.author == "Sam Ortega")
        #expect(changes > 0)
        withExtendedLifetime(watching) {}
    }

    @Test func theDemoHasItOnWithItsOwnOrders() throws {
        let defaults = MemoryDefaults()
        let order = Self.service(defaults, isDemo: true)
        var demo = DeclaredOrders()
        try demo.apply(OrderRequest(entries: [.init(link: Self.link(4101))]), newID: Self.planID)

        order.tellDemo(demo)
        order.tellDemo(demo)

        #expect(order.isOn && !PullRequestOrderSetting.isOn(in: defaults))
        #expect(order.orders.plans.map(\.id) == [Self.planID])
        // Never outside the demo.
        let real = Self.service(try Self.defaults(on: true, order: [.init(link: Self.link(4120))]))
        real.tellDemo(demo)
        #expect(real.orders.plans.map(\.refs) == [[Self.ref(4120)]])
    }

    // MARK: The pages

    @Test func listOrMapIsOneChoiceBothPagesRemember() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        #expect(order.view == .list)

        order.setView(.map)

        #expect(order.view == .map)
        #expect(defaults.string(forKey: OrderView.defaultsKey) == "map")
        #expect(Self.service(defaults).view == .map)
    }

    @Test func aRowsCapsuleAsksByMissionToShowItsMission() throws {
        let order = Self.service(try Self.defaults(on: true))
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")])
        var shown: [MissionKey] = []
        let context = try #require(OrderRowContext.of(Self.ref(4102), in: order.missions, isReady: true) { key in
            shown.append(key)
            order.reveal(key, kinds: [.pullRequest])
        })

        #expect(context.mission == .plan(Self.planID))
        #expect(context.sentence == "Merge after !4101 · completing it now would go against its order")
        context.open?()
        #expect(shown == [.plan(Self.planID)] && order.revealed == .plan(Self.planID))
        // Where it shows already, it has nothing to open, and one in no mission has no capsule.
        #expect(OrderRowContext.of(Self.ref(4102), in: order.missions, isReady: false)?.open == nil)
        #expect(OrderRowContext.of(Self.ref(4999), in: order.missions, isReady: false) == nil)
    }

    @Test func itSaysWhetherItKeepsAnythingWhileOffAndForgettingRedrawsWhatAsks() throws {
        #expect(!Self.service(MemoryDefaults()).keepsAnything)
        let defaults = try Self.defaults(on: false)
        let order = Self.service(defaults)
        #expect(order.keepsAnything && order.orders.plans.isEmpty)
        var changes = 0
        let watching = order.objectWillChange.sink { changes += 1 }

        order.forgetAll()

        #expect(!order.keepsAnything && changes > 0)
        withExtendedLifetime(watching) {}
        order.setOn(true)
        order.setFocus(.plan(Self.planID))
        #expect(order.keepsAnything)
    }

    /// The order you put your work in on My Work is something it keeps too, on or off: Forget All Orders… forgets it.
    @Test func forgetAllOrdersForgetsYourOrderOnMyWork() {
        let defaults = MemoryDefaults()
        LaneOrders([(.notInAMission, [Self.ref(4101), .workItem(organization: "contoso", id: 5104)])]).save(to: defaults)
        let order = Self.service(defaults)
        #expect(order.keepsAnything && order.laneOrders[.notInAMission] != nil)

        order.forgetAll()

        #expect(order.laneOrders.isEmpty && defaults.object(forKey: LaneOrders.defaultsKey) == nil)
        #expect(!order.keepsAnything)
    }

    /// My Work's Board or Map, and how the Map groups, are remembered; the cards you hid on the Map are kept too, on or off,
    /// by reference, until you show them again, their source goes, or Forget All Orders… forgets them.
    @Test func itKeepsWhatYouChoseAndHidOnMyWorksMap() {
        let defaults = MemoryDefaults()
        let task = MapNodeID.card(.workItem(organization: "contoso", id: 5104))
        let (first, second) = (MapNodeID.card(Self.ref(4101)), MapNodeID.card(Self.ref(4102)))
        let order = Self.service(defaults)
        #expect(order.myWorkView == .board && order.mapGrouping == .byMission && order.mapHidden.isEmpty)
        order.setMyWorkView(.map)
        order.setMapGrouping(.all)
        order.hideOnMap(first, undo: "You hid !4101 on the Map.")
        order.hideOnMap(second, undo: "You hid !4102 on the Map.")
        order.hideOnMap(task, undo: "You hid Task 5104 on the Map.")
        #expect(order.keepsAnything)
        // Undo shows the last one again.
        #expect(order.mapUndo?.text == "You hid Task 5104 on the Map.")
        order.undoMapChange()
        #expect(order.mapHidden.nodes == [second, first] && order.mapUndo == nil)
        order.hideOnMap(task, undo: "You hid Task 5104 on the Map.")

        let again = Self.service(defaults)
        #expect(again.myWorkView == .map && again.mapGrouping == .all)
        #expect(again.mapHidden.nodes == [task, second, first])
        again.showOnMap([first])
        #expect(Self.service(defaults).mapHidden.nodes == [task, second])

        // As Azure DevOps goes, so do its cards.
        again.forget(.azureDevOps)
        #expect(again.mapHidden.isEmpty && defaults.object(forKey: MapHidden.defaultsKey) == nil)

        again.hideOnMap(task, undo: "")
        again.forgetAll()
        #expect(again.mapHidden.isEmpty && defaults.object(forKey: MapHidden.defaultsKey) == nil)
        #expect(!again.keepsAnything)
    }

    /// What you change of My Work's Map, lines and steps, is kept, by reference and the names you typed, each change with an
    /// Undo; what sessions told through `--mcp` is read again as an agent changes something, and what you said later wins;
    /// steps done two weeks ago go; and all of it goes with Forget All Orders… or as its source does. Nothing else changes:
    /// no order, no mission.
    @Test func itKeepsYourLinesAndStepsOnTheMapAndReadsWhatSessionsTold() throws {
        let defaults = MemoryDefaults()
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        let (first, second) = (MapNodeID.card(Self.ref(4101)), MapNodeID.card(Self.ref(4102)))
        order.setMapLine(from: first, to: second, on: true, undo: "You drew a line: !4102 waits for !4101.")
        let step = try #require(order.addMapStep(named: "  Enable in\nproduction ", home: .notInAMission, after: second, undo: "Added."))
        #expect(order.mapState.steps.map(\.name) == ["Enable in production"])
        #expect(order.mapState.lines[MapEdits.Line(second, .step(step))]?.isOn == true)
        #expect(order.addMapStep(named: "   ", home: nil, undo: "") == nil)
        order.renameMapStep(step, to: "Enable it in production", undo: "Renamed.")
        order.setMapStep(step, done: true, undo: "Done.")
        #expect(order.mapState.step(step)?.isDone == true)
        order.undoMapChange()
        #expect(order.mapState.step(step)?.isDone == false && order.mapState.step(step)?.name == "Enable it in production")
        #expect(order.keepsAnything && defaults.data(forKey: MapEdits.yoursKey) != nil)
        #expect(order.orders.plans.isEmpty && order.changes.isEmpty)

        // What a session tells, as `--mcp` keeps it, shows once an agent says something changed; what you say after wins.
        var told = MapEdits()
        told.set(MapEdits.Line(first, second), on: false, by: .session(nil), at: clock.now + 1)
        told.save(to: defaults, key: MapEdits.toldKey)
        #expect(order.mapState.lines[MapEdits.Line(first, second)]?.isOn == true)
        order.agentChanged()
        #expect(order.mapState.lines[MapEdits.Line(first, second)]?.isOn == false)
        clock.now += 2
        order.setMapLine(from: first, to: second, on: true, undo: "")
        #expect(order.mapState.lines[MapEdits.Line(first, second)]?.isOn == true)

        // Deleted, it's gone, with what you hid of it; done two weeks ago, it goes, once the clock looks.
        order.hideOnMap(.step(step), undo: "")
        order.deleteMapStep(step, undo: "You deleted the step.")
        #expect(order.mapState.steps.isEmpty && order.mapHidden.isEmpty)
        order.undoMapChange()
        #expect(order.mapState.steps.map(\.id) == [step] && order.mapHidden.nodes == [MapNodeID.step(step)])
        order.setMapStep(step, done: true, undo: "")
        clock.advance(days: 15)
        order.setOn(true)
        order.timePassed()
        #expect(order.mapState.steps.isEmpty && order.mapEdits.steps.isEmpty && order.mapHidden.isEmpty)

        // Shown again after a change, a card stays shown through its Undo; once that would put back nothing, it goes.
        order.hideOnMap(first, undo: "")
        order.setMapLine(from: second, to: first, on: true, undo: "You drew a line.")
        order.showOnMap([first])
        order.undoMapChange()
        #expect(order.mapHidden.isEmpty && order.mapState.lines[MapEdits.Line(second, first)] == nil)
        order.hideOnMap(second, undo: "You hid !4102 on the Map.")
        order.showOnMap([second])
        #expect(order.mapUndo == nil)

        // As Azure DevOps goes, all of the Map goes, what sessions told too; Forget All Orders… forgets what's added since.
        _ = try #require(order.addMapStep(named: "Announce it", home: nil, after: first, undo: ""))
        order.forget(.azureDevOps)
        #expect(order.mapEdits.isEmpty && order.mapTold.isEmpty && order.mapState.steps.isEmpty)
        _ = try #require(order.addMapStep(named: "Announce it", home: nil, undo: ""))
        order.forgetAll()
        #expect(order.mapEdits.isEmpty && order.mapTold.isEmpty && order.mapUndo == nil)
        #expect(defaults.data(forKey: MapEdits.yoursKey) == nil && defaults.data(forKey: MapEdits.toldKey) == nil)
        #expect(!order.keepsAnything)
    }

    /// A work item you add to My Work's Map is kept with your lines and steps, by reference, with the line from it to what
    /// waits for it, each with an Undo; Remove from Map takes it away with that line. Others' work stays off until you turn
    /// it on, and is remembered then; Parents shows stories until you choose another level, and is remembered then.
    @Test func itKeepsTheWorkItemsYouAddToTheMapAndWhetherItShowsOthersWorkAndParents() {
        let defaults = MemoryDefaults()
        let order = Self.service(defaults)
        let teammates = ItemRef.workItem(organization: "contoso", id: 5122)
        let yours = MapNodeID.card(.workItem(organization: "contoso", id: 5150))
        order.addMapItem(teammates, home: .notInAMission, before: yours, undo: "You added Task 5122 to the Map: Task 5150 waits for it.")
        #expect(order.mapState.items[teammates]?.home == .notInAMission)
        #expect(order.mapState.lines[MapEdits.Line(.card(teammates), yours)]?.isOn == true)
        #expect(order.mapUndo?.text == "You added Task 5122 to the Map: Task 5150 waits for it.")
        #expect(Self.service(defaults).mapState.items[teammates] != nil)
        order.removeMapItem(teammates, undo: "You took Task 5122 off the Map.")
        #expect(order.mapState.items.isEmpty && order.mapState.lines.isEmpty)
        order.undoMapChange()
        #expect(order.mapState.items[teammates] != nil && order.mapState.lines.count == 1)

        #expect(!order.mapShowsOthers)
        order.setMapShowsOthers(true)
        #expect(Self.service(defaults).mapShowsOthers)
        order.setMapShowsOthers(false)
        #expect(!Self.service(defaults).mapShowsOthers)

        #expect(order.mapParentLevel == MapParentLevel.stories)
        order.setMapParentLevel(MapParentLevel.none)
        #expect(Self.service(defaults).mapParentLevel == MapParentLevel.none)
        order.setMapParentLevel(MapParentLevel.all)
        #expect(Self.service(defaults).mapParentLevel == MapParentLevel.all)
        order.setMapParentLevel(MapParentLevel.stories)
        #expect(Self.service(defaults).mapParentLevel == MapParentLevel.stories)
    }

    @Test func itNamesWhatTheSourcesDescribe() throws {
        let order = Self.service(try Self.defaults(on: true))
        let item = LinkedItem(
            ref: Self.ref(4101), label: "!4101", title: "Round coupon totals", symbol: "arrow.triangle.pull", color: .blue
        )
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding")], items: [item])

        #expect(order.name(of: Self.ref(4101)) == "Round coupon totals")
        #expect(order.name(of: Self.ref(4102)) == nil)
    }

    /// The demo tells what BriefBar saw merge before, and the mission you focus on, once: what's kept stays.
    @Test func theDemoTellsWhatMergedBeforeAndWhatYouFocusOn() throws {
        let clock = Clock()
        let order = Self.service(MemoryDefaults(), isDemo: true, clock: clock)
        var demo = DeclaredOrders()
        try demo.apply(
            OrderRequest(entries: [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])]), newID: Self.planID
        )
        let merged = OrderEvidence(records: [
            Self.ref(4100): OrderEvidence.Record(outcome: .merged, observedAt: clock.now.addingTimeInterval(-3_600), witness: .list),
        ])

        order.tellDemo(demo, evidence: merged, focus: .plan(Self.planID))
        order.tellDemo(demo, evidence: OrderEvidence(), focus: .chain(Self.ref(4101)))
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding")])

        #expect(order.focus == .plan(Self.planID))
        let mission = try #require(order.missions.first)
        #expect(mission.key == .plan(Self.planID) && mission.isFocused)
        #expect(mission.steps.map(\.status) == [.merged, .open])
        #expect(mission.steps.last?.standing == .next)
    }

    // MARK: Your changes

    /// A change from a Mission menu is saved, says what it did, and Undo puts back exactly what it touched.
    @Test func aChangeIsSavedSaysWhatItDidAndUndoPutsItBack() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")])

        let done = try #require(order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true)))

        #expect(done.said == "You set !4102 as next to merge" && done.canUndo && done.mission == .plan(Self.planID))
        #expect(order.lastOrderChange == done)
        #expect(OrderChanges.load(from: defaults)[Self.ref(4102)]?.isFirst == true)
        let mission = try #require(order.missions.first { $0.key == .plan(Self.planID) })
        #expect(mission.steps.map(\.ref) == [Self.ref(4102), Self.ref(4101)] && mission.steps[0].isYours)
        #expect(order.changes(in: mission) == 1)

        #expect(order.undo())
        #expect(order.changes.isEmpty && order.lastOrderChange == nil)
        #expect(defaults.object(forKey: OrderChanges.defaultsKey) == nil)
        #expect(order.missions.first { $0.key == .plan(Self.planID) }?.steps.map(\.ref) == [Self.ref(4101), Self.ref(4102)])
        #expect(!order.undo())
    }

    /// What the menu doesn't offer is refused, with why, and changes nothing.
    @Test func aRefusedChangeSaysWhyAndChangesNothing() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart", into: "robin/rounding")])

        let refused = try #require(order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true)))

        #expect(!refused.canUndo && refused.said == "Stacked on !4101: retarget it in Azure DevOps first")
        #expect(order.changes.isEmpty && defaults.object(forKey: OrderChanges.defaultsKey) == nil)
        #expect(order.refusal == refused && order.lastOrderChange == nil)
        #expect(!order.undo())
        order.dismissRefusal()
        #expect(order.refusal == nil && order.said.isEmpty)
    }

    /// A change BriefBar refuses says why beside your last change's Undo, which stays.
    @Test func aRefusedChangeKeepsYourLastChangesUndo() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")])
        let done = try #require(order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true)))

        let refused = try #require(order.change(.setNext(Self.ref(4130), in: .plan(Self.planID), true)))

        #expect(!refused.canUndo && refused.said == "It isn't in a mission: move it to one first")
        #expect(order.lastOrderChange == done && order.refusal == refused && order.said == [refused, done])
        #expect(order.undo())
        #expect(order.changes.isEmpty && order.lastOrderChange == nil && order.refusal == nil)
    }

    /// A change to your own pull request is saved though its order puts it after one only sent to you in a chat: the order
    /// keeps that one's reference already.
    @Test func aChangeToYourOwnIsSavedThoughItsOrderNamesOneSentInAChat() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4102)), .init(link: Self.link(4079), after: ["4102"])])
        let order = Self.service(defaults)
        order.publish(
            .azureDevOps, pullRequests: [Self.ado(4079, from: "robin/coupons"), Self.ado(4102, from: "priya/cart")], inMemory: [Self.ref(4102)]
        )

        order.change(.setNext(Self.ref(4079), in: .plan(Self.planID), true))

        #expect(OrderChanges.load(from: defaults)[Self.ref(4079)]?.isFirst == true)
        #expect(Self.service(defaults).changes[Self.ref(4079)]?.isFirst == true)
    }

    /// What a change keeps of where an order put its pull request goes with that order, as Forget This Order forgets it: no
    /// reference to one sent to you only in a chat stays in the preferences once no order BriefBar keeps names it.
    @Test func aChangeForgetsWhereAnOrderYouForgotPutIt() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4102)), .init(link: Self.link(4079), after: ["4102"])])
        let order = Self.service(defaults)
        order.publish(
            .azureDevOps, pullRequests: [Self.ado(4079, from: "robin/coupons"), Self.ado(4102, from: "priya/cart")], inMemory: [Self.ref(4102)]
        )
        order.change(.setNext(Self.ref(4079), in: .plan(Self.planID), true))
        // While its order names it, its reference stays: the order keeps it already.
        #expect(OrderChanges.load(from: defaults)[Self.ref(4079)]?.replaced.orders[Self.planID] == [Self.ref(4102)])

        order.forget(order: Self.planID)

        let saved = try #require(OrderChanges.load(from: defaults)[Self.ref(4079)])
        #expect(saved.isFirst && saved.replaced.orders.isEmpty && saved.found.orders.isEmpty)
        let data = try #require(defaults.data(forKey: OrderChanges.defaultsKey))
        #expect(!String(decoding: data, as: UTF8.self).contains("4102"))
    }

    /// And once its session tells its order again without it: what the change kept of where that order put its pull request
    /// before goes, in memory too, though the order agrees with yours.
    @Test func aChangeForgetsAPullRequestSentInAChatOnceNoOrderNamesIt() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4102)), .init(link: Self.link(4079), after: ["4102"])])
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        order.publish(
            .azureDevOps, pullRequests: [Self.ado(4079, from: "robin/coupons"), Self.ado(4102, from: "priya/cart")], inMemory: [Self.ref(4102)]
        )
        order.change(.setNext(Self.ref(4079), in: .plan(Self.planID), true))

        clock.advance(days: 1)
        var orders = DeclaredOrders.load(from: defaults)
        _ = try orders.apply(
            OrderRequest(plan: Self.planID.uuidString, revision: 1, entries: [.init(link: Self.link(4079)), .init(link: Self.link(4103))]),
            now: clock.now
        )
        orders.save(to: defaults)
        order.reloadOrders()

        let change = try #require(order.changes[Self.ref(4079)])
        #expect(change.isFirst && change.holds(in: order.orders))
        #expect(!change.found.orders.values.contains { $0.contains(Self.ref(4102)) })
        #expect(!change.replaced.orders.values.contains { $0.contains(Self.ref(4102)) })
        let data = try #require(defaults.data(forKey: OrderChanges.defaultsKey))
        #expect(!String(decoding: data, as: UTF8.self).contains("4102"))
    }

    /// Put Yours Back's Undo line is in the card you chose it in, where you are, as a Move's is: not in the card its pull
    /// request goes back to, which can be out of sight. So is Undo Your Changes to It's, while that card is there, and at
    /// the top of the list once it's gone.
    @Test func putYoursBackAndUndoYourChangesToItSayItWhereYouChoseThem() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        order.publish(.azureDevOps, pullRequests: [4101, 4102, 4120, 4121, 4130].map { Self.ado($0, from: "robin/part-\($0)") })
        let mine = MissionKey.mine(UUID())
        order.change(.move([Self.ref(4101)], to: .into(mine), from: .plan(Self.planID)))

        // Another session's order puts it after !4120: it goes against your Move, and your mission's card goes.
        clock.advance(days: 1)
        let otherID = UUID(uuidString: "22222222-3333-4444-8555-666666666666")!
        var orders = DeclaredOrders.load(from: defaults)
        try orders.apply(
            OrderRequest(entries: [.init(link: Self.link(4120)), .init(link: Self.link(4121)), .init(link: Self.link(4101), after: ["4120"])]),
            now: clock.now, newID: otherID
        )
        orders.save(to: defaults)
        order.reloadOrders()
        #expect(!order.missions.contains { $0.key == mine })
        #expect(order.choices(for: Self.ref(4101), in: .plan(otherID)).canPutBack)

        // From its Mission menu in that card.
        let context = MissionMenuContext(order: order, mission: .plan(otherID))
        context.change(.putBack(Self.ref(4101)))
        let back = try #require(order.lastOrderChange)

        #expect(order.missions.first { $0.key == mine }?.contains(Self.ref(4101)) == true)
        #expect(back.canUndo && back.mission == .plan(otherID))
        #expect(context.undoPlace(of: .putBack(Self.ref(4101)), in: back.mission) == "in the mission it was in")

        order.change(.move([Self.ref(4130)], to: .into(mine), from: nil))
        let undone = try #require(order.change(.undo(Self.ref(4101)), in: mine))
        #expect(order.missions.first { $0.key == mine }?.contains(Self.ref(4101)) == false)
        #expect(undone.mission == mine)
        let last = try #require(order.change(.undo(Self.ref(4130)), in: mine))
        #expect(!order.missions.contains { $0.key == mine } && last.mission == nil)
    }

    /// Undo Your Changes to It, from the Mission menu of a pull request in two missions, says its Undo is in the card you
    /// chose it in: not the first that has it.
    @Test func undoYourChangesToItInTheSecondOfTwoMissionsSaysItThere() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101]
        )
        let firstHasIt = try #require(OrderBoard.mission(of: Self.ref(4101), in: order.missions)?.key)
        let chosen = try #require(StageOrder.holders(of: Self.ref(4101), in: order.missions).first { $0 != firstHasIt })
        MissionMenuContext.setAsNext(Self.ref(4101), in: chosen, order: order)
        #expect(order.changes[Self.ref(4101)]?.first == chosen)
        #expect(order.missions.first { $0.key == firstHasIt }?.contains(Self.ref(4101)) == true)

        MissionMenuContext(order: order, mission: chosen).change(.undo(Self.ref(4101)))

        #expect(order.changes[Self.ref(4101)] == nil)
        #expect(order.lastOrderChange?.mission == chosen)
    }

    /// An order an agent tells that goes against your change shows instead once BriefBar reads it again, and still does after
    /// BriefBar starts again, with Put Yours Back.
    @Test func anOrderAnAgentToldAgainstYoursShowsInsteadForGood() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        let pullRequests = [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart"), Self.ado(4103, from: "robin/tax")]
        order.publish(.azureDevOps, pullRequests: pullRequests)
        order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true))

        clock.advance(days: 1)
        var orders = DeclaredOrders.load(from: defaults)
        _ = try orders.apply(
            OrderRequest(plan: Self.planID.uuidString, revision: 1, entries: [
                .init(link: Self.link(4101)), .init(link: Self.link(4103)), .init(link: Self.link(4102), after: ["4101", "4103"]),
            ]),
            now: clock.now
        )
        orders.save(to: defaults)
        order.reloadOrders()

        #expect(OrderChanges.load(from: defaults)[Self.ref(4102)]?.overridden?.by == Self.planID)
        let relaunched = Self.service(defaults, clock: clock)
        relaunched.publish(.azureDevOps, pullRequests: pullRequests)
        let step = try #require(relaunched.missions.first { $0.key == .plan(Self.planID) }?.steps.first { $0.ref == Self.ref(4102) })
        #expect(Set(step.prerequisites.map(\.ref)) == [Self.ref(4101), Self.ref(4103)] && !step.isYours)
        #expect(step.notes.contains { if case .orderChangedIt = $0 { return true } else { return false } })
        #expect(relaunched.choices(for: Self.ref(4102)).canPutBack)
    }

    /// What you change of a pull request listed only because someone sent it in a chat stays in memory, until it's listed
    /// otherwise.
    @Test func changesAboutAPullRequestSentInAChatStayInMemory() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        let pullRequests = [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart"), Self.ado(4130, from: "sam/search")]
        order.publish(.azureDevOps, pullRequests: pullRequests, inMemory: [Self.ref(4130)])

        order.change(.move([Self.ref(4130)], to: .into(.plan(Self.planID)), from: nil))
        order.change(.mergeAfter(Self.ref(4101), Self.ref(4130), in: .plan(Self.planID), true))

        #expect(order.changes.count == 2)
        #expect(defaults.object(forKey: OrderChanges.defaultsKey) == nil)
        #expect(order.missions.first { $0.key == .plan(Self.planID) }?.contains(Self.ref(4130)) == true)
        // Off and on again, they're still there: only quitting BriefBar forgets them.
        order.setOn(false)
        order.setOn(true)
        #expect(order.changes.count == 2)
        // Watched now, or yours: they go to the preferences.
        order.publish(.azureDevOps, pullRequests: pullRequests)
        #expect(OrderChanges.load(from: defaults).count == 2)
        // Sent in a chat again only: back to memory.
        order.publish(.azureDevOps, pullRequests: pullRequests, inMemory: [Self.ref(4130)])
        #expect(defaults.object(forKey: OrderChanges.defaultsKey) == nil && order.changes.count == 2)
    }

    /// Off keeps your changes, unused; Forget All Orders forgets them, and says so in its words.
    @Test func turnedOffItKeepsYourChangesAndForgetAllOrdersForgetsThem() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")])
        order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true))

        order.setOn(false)
        #expect(order.changes.isEmpty && order.lastOrderChange == nil && OrderChanges.load(from: defaults).count == 1)
        #expect(order.keepsAnything)
        order.setOn(true)
        #expect(order.changes.count == 1)

        order.forgetAll()
        #expect(order.changes.isEmpty && defaults.object(forKey: OrderChanges.defaultsKey) == nil)
        #expect(PullRequestOrderSettingView.explanation.contains("change a mission yourself"))
    }

    /// Turning a source off forgets your changes to its pull requests, though Pull Request Order is off.
    @Test func turningASourceOffForgetsYourChangesToItsPullRequests() throws {
        let defaults = try Self.defaults(on: false)
        OrderChanges([
            OrderChange(ref: Self.ref(4102), first: .plan(Self.planID), changedAt: Date()),
            OrderChange(ref: .gitHubPullRequest(repository: "octo/storefront", number: 7), placement: .outside, changedAt: Date()),
        ]).save(to: defaults)
        let order = Self.service(defaults)

        order.forget(.azureDevOps)

        #expect(OrderChanges.load(from: defaults).all.map(\.ref) == [.gitHubPullRequest(repository: "octo/storefront", number: 7)])
    }

    /// A change goes two weeks after BriefBar saw its pull requests end, though no order names them; and Focus on a mission
    /// of yours goes with it.
    @Test func aChangeGoesTwoWeeksAfterItsPullRequestsEndAndFocusOnItsMissionWithIt() throws {
        let clock = Clock()
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults, clock: clock)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4140, from: "robin/estimates"), Self.ado(4141, from: "robin/one-click")])
        let mine = MissionKey.mine(UUID(uuidString: "33333333-4444-4555-8666-777777777777")!)
        order.change(.move([Self.ref(4140), Self.ref(4141)], to: .into(mine), from: nil))
        #expect(order.lastOrderChange?.said == "You made a mission of !4140 and !4141")
        order.setFocus(mine)
        #expect(order.missions.first?.key == mine && order.missions.first?.isFocused == true)

        order.publish(.azureDevOps, pullRequests: [
            Self.ado(4140, from: "robin/estimates", state: .merged), Self.ado(4141, from: "robin/one-click", state: .closed),
        ])
        order.withdraw(.azureDevOps)
        clock.advance(days: 13)
        order.timePassed()
        #expect(order.changes.count == 2)
        clock.advance(days: 2)
        order.timePassed()
        #expect(order.changes.isEmpty && defaults.object(forKey: OrderChanges.defaultsKey) == nil)
        #expect(order.focus == nil && OrderFocus.load(from: defaults) == nil)
    }

    /// The demo's changes, once, in its own memory.
    @Test func theDemoTellsYourChangesOnce() throws {
        let order = Self.service(MemoryDefaults(), isDemo: true)
        var demo = DeclaredOrders()
        try demo.apply(OrderRequest(entries: [.init(link: Self.link(4101)), .init(link: Self.link(4102), after: ["4101"])]), newID: Self.planID)
        let changes = OrderChanges([
            OrderChange(ref: Self.ref(4102), first: .plan(Self.planID), changedAt: Date(), replaced: OrderPlace(of: Self.ref(4102), in: demo)),
        ])

        order.tellDemo(demo, changes: changes)
        order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), false))
        order.tellDemo(demo, changes: changes)

        #expect(order.changes.isEmpty)
    }

    /// One sent in a chat that's left the lists, merged say, is still one that was: a change that names it later, or Undo
    /// putting one back, stays in memory.
    @Test func oneSentInAChatThatLeftTheListsStillKeepsItsChangesInMemory() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        let yours = [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")]
        order.publish(.azureDevOps, pullRequests: yours + [Self.ado(4130, from: "sam/search")], inMemory: [Self.ref(4130)])
        order.change(.move([Self.ref(4130)], to: .into(.plan(Self.planID)), from: nil))
        order.change(.undo(Self.ref(4130)))

        order.publish(.azureDevOps, pullRequests: yours)
        #expect(order.undo())
        order.change(.mergeAfter(Self.ref(4101), Self.ref(4130), in: .plan(Self.planID), true))

        #expect(order.changes.count == 2)
        #expect(defaults.object(forKey: OrderChanges.defaultsKey) == nil)
    }

    /// What BriefBar sees become of one sent in a chat that only a change kept in memory names stays in memory too.
    @Test func whatMergedOfOneSentInAChatIsKeptInMemoryOnly() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        let yours = [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")]
        order.publish(.azureDevOps, pullRequests: yours + [Self.ado(4130, from: "sam/search")], inMemory: [Self.ref(4130)])
        order.change(.move([Self.ref(4130)], to: .into(.mine(UUID())), from: nil))

        order.publish(.azureDevOps, pullRequests: yours + [Self.ado(4130, from: "sam/search", state: .merged)], inMemory: [Self.ref(4130)])

        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)] == nil)
        // Off and on again, BriefBar still knows it merged.
        order.setOn(false)
        order.setOn(true)
        order.publish(.azureDevOps, pullRequests: yours)
        #expect(order.missions.first { $0.contains(Self.ref(4130)) }?.steps.first?.status == .merged)
    }

    /// What you did shows in the card you did it from, for a pull request in two missions.
    @Test func theUndoLineIsInTheCardYouChangedItFrom() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4101)), .init(link: Self.link(4102))])
        let otherID = UUID(uuidString: "22222222-3333-4444-8555-666666666666")!
        var orders = DeclaredOrders.load(from: defaults)
        try orders.apply(
            OrderRequest(entries: [.init(link: Self.link(4102)), .init(link: Self.link(4103))]),
            now: Date(timeIntervalSince1970: 1_791_900_100), newID: otherID
        )
        orders.save(to: defaults)
        let order = Self.service(defaults)
        order.publish(.azureDevOps, pullRequests: [4101, 4102, 4103].map { Self.ado($0, from: "robin/part-\($0)") })
        let first = try #require(OrderBoard.mission(of: Self.ref(4102), in: order.missions)?.key)
        let other: MissionKey = first == .plan(Self.planID) ? .plan(otherID) : .plan(Self.planID)

        order.change(.setNext(Self.ref(4102), in: other, true))

        #expect(order.lastOrderChange?.mission == other && order.lastOrderChange?.canUndo == true)

        // A Move's shows in the card you moved it from, where you are, not in the one it went to, which can be out of sight.
        order.change(.move([Self.ref(4103)], to: .into(.mine(UUID())), from: .plan(otherID)))
        #expect(order.lastOrderChange?.mission == .plan(otherID) && order.lastOrderChange?.canUndo == true)
    }

    /// A change is made against the orders as agents last saved them, though BriefBar hasn't heard yet: what it replaced is
    /// the latest, so it holds once BriefBar hears.
    @Test func aChangeIsMadeAgainstTheOrdersAsAgentsLastSavedThem() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        order.publish(.azureDevOps, pullRequests: [4101, 4102, 4103].map { Self.ado($0, from: "robin/part-\($0)") })
        var saved = DeclaredOrders.load(from: defaults)
        try saved.apply(
            OrderRequest(
                plan: Self.planID.uuidString, revision: saved.plan(Self.planID)?.revision,
                entries: [.init(link: Self.link(4101)), .init(link: Self.link(4103)), .init(link: Self.link(4102), after: ["4101", "4103"])]
            ),
            now: clock.now.addingTimeInterval(-1), newID: Self.planID
        )
        saved.save(to: defaults)

        order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true))
        #expect(order.changes[Self.ref(4102)]?.replaced == OrderPlace(orders: [Self.planID: [Self.ref(4101), Self.ref(4103)]]))
        order.reloadOrders()
        #expect(order.changes[Self.ref(4102)]?.holds(in: order.orders) == true)
    }

    /// What BriefBar saw become of a pull request goes with the changes it's kept for: to memory once it's listed only
    /// because someone sent it in a chat, and back to the preferences once it's listed otherwise.
    @Test func whatMergedGoesWithTheChangesItsKeptFor() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        let yours = [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")]
        order.publish(.azureDevOps, pullRequests: yours + [Self.ado(4130, from: "sam/search")])
        order.change(.move([Self.ref(4130)], to: .into(.mine(UUID())), from: nil))
        let merged = yours + [Self.ado(4130, from: "sam/search", state: .merged)]
        order.publish(.azureDevOps, pullRequests: merged)
        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)] != nil)

        order.publish(.azureDevOps, pullRequests: merged, inMemory: [Self.ref(4130)])
        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)] == nil)
        #expect(OrderChanges.load(from: defaults)[Self.ref(4130)] == nil && order.changes[Self.ref(4130)] != nil)

        order.publish(.azureDevOps, pullRequests: merged)
        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)] != nil)
        #expect(OrderChanges.load(from: defaults)[Self.ref(4130)] != nil)
    }

    /// Undo after a chain's anchor moved on puts back what you changed as the chain is named now: the pull request you put
    /// in it stays with the chain's others.
    @Test func undoFollowsAChainNamedByAnotherOfItsPullRequests() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4200))])
        let order = Self.service(defaults)
        let (first, second) = (Self.ado(4101, from: "robin/a"), Self.ado(4102, from: "robin/b", into: "robin/a"))
        let search = Self.ado(4130, from: "sam/search")
        order.publish(.azureDevOps, pullRequests: [first, second, search])
        let chain = MissionKey.chain(Self.ref(4101))
        order.change(.move([Self.ref(4130)], to: .into(chain), from: nil))
        order.change(.setNext(Self.ref(4130), in: chain, true))

        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/a", state: .merged), second, search])
        #expect(order.lastOrderChange?.touched[Self.ref(4130)]??.placement == .into(.chain(Self.ref(4102))))
        order.publish(.azureDevOps, pullRequests: [second, search])
        #expect(order.undo())

        #expect(order.changes[Self.ref(4130)]?.placement == .into(.chain(Self.ref(4102))) && order.changes[Self.ref(4130)]?.first == nil)
        #expect(OrderBoard.mission(of: Self.ref(4130), in: order.missions)?.contains(Self.ref(4102)) == true)
    }

    /// Undo puts back what BriefBar saw become of the pull requests your change was about, with it: one that merged and left
    /// the lists is still merged.
    @Test func undoPutsBackWhatBriefBarSawBecomeOfItsPullRequests() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        let yours = [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")]
        order.publish(.azureDevOps, pullRequests: yours + [Self.ado(4130, from: "sam/search")])
        let mine = MissionKey.mine(UUID())
        order.change(.move([Self.ref(4130)], to: .into(mine), from: nil))
        order.publish(.azureDevOps, pullRequests: yours + [Self.ado(4130, from: "sam/search", state: .merged)])
        order.publish(.azureDevOps, pullRequests: yours)
        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)] != nil)

        order.change(.undoMission(mine))
        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)] == nil)
        #expect(order.undo())

        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)] != nil)
        let step = OrderBoard.mission(of: Self.ref(4130), in: order.missions)?.steps.first { $0.ref == Self.ref(4130) }
        #expect(step?.status == .merged)
    }

    /// Undo follows a chain named by another of its pull requests though no change of yours names it anymore, only what Undo
    /// would put back.
    @Test func undoFollowsAChainOnlyItNames() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4200))])
        let order = Self.service(defaults)
        let second = Self.ado(4102, from: "robin/b", into: "robin/a")
        let search = Self.ado(4130, from: "sam/search")
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/a"), second, search])
        order.change(.move([Self.ref(4130)], to: .into(.chain(Self.ref(4101))), from: nil))
        order.change(.undo(Self.ref(4130)))
        #expect(order.changes.isEmpty)

        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/a", state: .merged), second, search])
        #expect(order.lastOrderChange?.touched[Self.ref(4130)]??.placement == .into(.chain(Self.ref(4102))))
        order.publish(.azureDevOps, pullRequests: [second, search])
        #expect(order.undo())

        #expect(order.changes[Self.ref(4130)]?.placement == .into(.chain(Self.ref(4102))))
        #expect(OrderBoard.mission(of: Self.ref(4130), in: order.missions)?.contains(Self.ref(4102)) == true)
    }

    /// Undo reads the orders agents told since first, and puts back what it touched as the missions they make are named:
    /// one you'd put in a chain goes back to the chain, named by another of its pull requests now that orders name its
    /// first and its last, not to a mission of its own under the name it had.
    @Test func undoPutsBackWhatItTouchedAsTheOrdersItReadsFirstNameTheMissions() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4200))])
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        let chain = [
            Self.ado(4101, from: "robin/a"), Self.ado(4102, from: "robin/b", into: "robin/a"),
            Self.ado(4103, from: "robin/c", into: "robin/b"), Self.ado(4104, from: "robin/d", into: "robin/c"),
        ]
        order.publish(.azureDevOps, pullRequests: chain + [Self.ado(4130, from: "sam/search")])
        order.change(.move([Self.ref(4130)], to: .into(.chain(Self.ref(4101))), from: nil))
        order.change(.move([Self.ref(4130)], to: .into(.mine(UUID())), from: nil))
        #expect(order.lastOrderChange?.touched[Self.ref(4130)]??.placement == .into(.chain(Self.ref(4101))))

        clock.now = clock.now.addingTimeInterval(60)
        var unread = DeclaredOrders.load(from: defaults)
        try unread.apply(OrderRequest(entries: [.init(link: Self.link(4101))]), now: clock.now, newID: UUID())
        try unread.apply(OrderRequest(entries: [.init(link: Self.link(4104))]), now: clock.now, newID: UUID())
        unread.save(to: defaults)
        #expect(order.undo())

        #expect(order.changes[Self.ref(4130)]?.placement == .into(.chain(Self.ref(4102))))
        let mission = try #require(OrderBoard.mission(of: Self.ref(4130), in: order.missions))
        #expect(mission.key == .chain(Self.ref(4102)) && mission.contains(Self.ref(4103)))
    }

    /// Turning a source off forgets your changes to its pull requests, and what BriefBar saw become of them, for good: the
    /// rebuild that follows, though one of those changes finished meanwhile, saves none of them back.
    @Test func aSourceTurnedOffForgetsItsChangesForGoodThoughOneFinishesMeanwhile() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        let gitHub = OrderPullRequest(
            ref: .gitHubPullRequest(repository: "octo/storefront", number: 7), repository: "octo/storefront", sourceBranch: "robin/shelf",
            targetBranch: "main", author: "robin", state: .open, createdAt: Date(timeIntervalSince1970: 1_791_000_007)
        )
        order.publish(.azureDevOps, pullRequests: [
            Self.ado(4101, from: "robin/rounding", state: .merged), Self.ado(4102, from: "robin/cart"),
            Self.ado(4130, from: "sam/search", state: .merged),
        ])
        order.publish(.github, pullRequests: [gitHub])
        order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true))
        order.change(.move([Self.ref(4130)], to: .into(.mine(UUID())), from: nil))
        order.change(.move([gitHub.ref], to: .into(.mine(UUID())), from: nil))
        #expect(OrderChanges.load(from: defaults).all.count == 3 && OrderEvidence.load(from: defaults).records.count == 2)

        clock.advance(days: 15)
        order.forget(.azureDevOps)

        #expect(OrderChanges.load(from: defaults).all.map(\.ref) == [gitHub.ref])
        #expect(OrderEvidence.load(from: defaults).records.isEmpty)
        #expect(order.changes.all.map(\.ref) == [gitHub.ref])
    }

    /// What BriefBar sees become of a pull request only what Undo would put back names goes with it until you click Undo:
    /// abandoned, reactivated, then merged, before it left the lists, it's merged once Undo puts your change back.
    @Test func undoPutsBackWhatBriefBarSawBecomeOfItsPullRequestsMeanwhile() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.service(defaults)
        let yours = [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")]
        let search = { (state: PullRequestState) in Self.ado(4130, from: "sam/search", state: state) }
        order.publish(.azureDevOps, pullRequests: yours + [search(.open)])
        order.change(.move([Self.ref(4130)], to: .into(.mine(UUID())), from: nil))
        order.change(.undo(Self.ref(4130)))
        #expect(order.changes.isEmpty && order.lastOrderChange?.canUndo == true)

        for state in [PullRequestState.closed, .open, .merged] {
            order.publish(.azureDevOps, pullRequests: yours + [search(state)])
        }
        order.publish(.azureDevOps, pullRequests: yours)
        #expect(order.undo())

        let step = OrderBoard.mission(of: Self.ref(4130), in: order.missions)?.steps.first { $0.ref == Self.ref(4130) }
        #expect(step?.status == .merged && step?.standing == .merged)
        #expect(OrderEvidence.load(from: defaults).records[Self.ref(4130)]?.outcome == .merged)
    }

    /// Focus on a chain follows its pull requests as the chain is named by another of them: when you move the one it's named
    /// by out of missions, and back with Undo.
    @Test func focusOnAChainFollowsItAsItsNamedByAnother() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4200))])
        let order = Self.service(defaults)
        let chain = [Self.ado(4101, from: "robin/a"), Self.ado(4102, from: "robin/b", into: "robin/a"), Self.ado(4103, from: "robin/c", into: "robin/b")]
        order.publish(.azureDevOps, pullRequests: chain + [Self.ado(4130, from: "sam/search")])
        order.setFocus(.chain(Self.ref(4101)))
        order.change(.move([Self.ref(4130)], to: .into(.chain(Self.ref(4101))), from: nil))
        order.change(.move([Self.ref(4101)], to: .outside, from: nil))

        #expect(order.focus == .chain(Self.ref(4102)) && OrderFocus.load(from: defaults) == .chain(Self.ref(4102)))
        #expect(order.missions.first?.key == .chain(Self.ref(4102)) && order.missions.first?.isFocused == true)
        #expect(order.missions.first?.contains(Self.ref(4130)) == true)

        #expect(order.undo())
        #expect(order.focus == .chain(Self.ref(4101)) && OrderFocus.load(from: defaults) == .chain(Self.ref(4101)))
        #expect(order.missions.first?.key == .chain(Self.ref(4101)) && order.missions.first?.isFocused == true)
    }

    /// Focus on a chain stays with its own pull requests as you move the one it's named by into another chain, which shows
    /// before them: it never goes along with that one. Undo brings it back.
    @Test func focusOnAChainStaysWithItsOwnAsYouMoveTheOneItsNamedByIntoAnother() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4200))])
        let order = Self.service(defaults)
        let chain = [Self.ado(4101, from: "robin/a"), Self.ado(4102, from: "robin/b", into: "robin/a"), Self.ado(4103, from: "robin/c", into: "robin/b")]
        let other = [Self.ado(4120, from: "sam/x"), Self.ado(4121, from: "sam/y", into: "sam/x")]
        order.publish(.azureDevOps, pullRequests: chain + other)
        order.setFocus(.chain(Self.ref(4101)))
        order.change(.move([Self.ref(4101)], to: .into(.chain(Self.ref(4120))), from: .chain(Self.ref(4101))))

        let date = { (key: MissionKey) in order.missions.first { $0.key == key }?.date ?? .distantPast }
        #expect(date(.chain(Self.ref(4120))) > date(.chain(Self.ref(4102))))
        #expect(order.missions.first { $0.key == .chain(Self.ref(4120)) }?.contains(Self.ref(4101)) == true)
        #expect(order.focus == .chain(Self.ref(4102)) && OrderFocus.load(from: defaults) == .chain(Self.ref(4102)))
        #expect(order.missions.first?.key == .chain(Self.ref(4102)) && order.missions.first?.isFocused == true)

        #expect(order.undo())
        #expect(order.focus == .chain(Self.ref(4101)) && OrderFocus.load(from: defaults) == .chain(Self.ref(4101)))
        #expect(order.missions.first?.key == .chain(Self.ref(4101)) && order.missions.first?.isFocused == true)
    }

    /// A Move's Undo line is in the card you moved it from, where you are: also once the chain that card was named by goes on
    /// by another of its own; and at the top of the list once that card is gone, never in the card it went to, which can be
    /// out of sight. (Moved into an order, the one a chain is named by takes the rest with it, stacked on it: that card's
    /// gone too.)
    @Test func aMovesUndoLineIsWhereYouMovedItFromOrAtTheTop() throws {
        let defaults = try Self.defaults(on: true, order: [.init(link: Self.link(4101)), .init(link: Self.link(4102))])
        let order = Self.service(defaults)
        let chain = [Self.ado(4110, from: "robin/a"), Self.ado(4111, from: "robin/b", into: "robin/a"), Self.ado(4112, from: "robin/c", into: "robin/b")]
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/x"), Self.ado(4102, from: "robin/y")] + chain)

        order.change(.move([Self.ref(4110)], to: .outside, from: .chain(Self.ref(4110))))
        #expect(order.missions.contains { $0.key == .chain(Self.ref(4111)) })
        #expect(order.lastOrderChange?.mission == .chain(Self.ref(4111)) && order.lastOrderChange?.canUndo == true)

        let mine = MissionKey.mine(UUID())
        order.change(.move([Self.ref(4112)], to: .into(mine), from: .chain(Self.ref(4111))))
        #expect(order.missions.first { $0.key == mine }?.steps.map(\.ref) == [Self.ref(4112)])
        order.change(.move([Self.ref(4112)], to: .into(.plan(Self.planID)), from: mine))
        #expect(!order.missions.contains { $0.key == mine })
        #expect(order.lastOrderChange?.mission == nil && order.lastOrderChange?.canUndo == true)
    }

    /// The ages it says go on as the time does, between changes: the names are worked out again only once the sources or the
    /// missions change, the time on every read.
    @Test func theTimeGoesOnInWhatItSaysBetweenChanges() throws {
        let defaults = try Self.defaults(on: true)
        let clock = Clock()
        let order = Self.service(defaults, clock: clock)
        order.publish(.azureDevOps, pullRequests: [Self.ado(4101, from: "robin/a"), Self.ado(4102, from: "robin/b")])
        #expect(order.names.now == clock.now)
        clock.now = clock.now.addingTimeInterval(300)
        #expect(order.names.now == clock.now)
    }

    // MARK: One Undo, for a stage or a mission

    /// The account the stages you set are kept for.
    private static let account = "robin@contoso.com"

    /// !4101, then !4102 after it, as the session's order says, each with its stage's facts: !4102 can complete, so it waits
    /// for !4101.
    private static func staged(_ defaults: MemoryDefaults) -> PullRequestOrder {
        let order = Self.service(defaults)
        order.publish(
            .azureDevOps, pullRequests: [Self.ado(4101, from: "robin/rounding"), Self.ado(4102, from: "robin/cart")],
            stages: [
                Self.ref(4101): StageFacts(role: .author, votes: "0", commit: "a1b2c3d"),
                Self.ref(4102): StageFacts(role: .author, isReady: true, votes: "0", commit: "b2c3d4e"),
            ],
            account: Self.account
        )
        return order
    }

    /// Undo puts back your last change, whichever it was: after a stage, then a mission, the mission's, and the stage
    /// stays; after a mission, then a stage, the stage, and the mission stays. Why BriefBar refused a change keeps your
    /// last change's Undo, whichever it is, until your next change, of either kind, or Undo.
    @Test func undoPutsBackYourLastChangeOfEitherKind() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.staged(defaults)
        let plan = MissionKey.plan(Self.planID)

        #expect(order.setStage(.inProgress, of: Self.ref(4101)) == .done)
        #expect(order.lastStageChange?.ref == Self.ref(4101) && order.said.isEmpty)
        let next = try #require(order.change(.setNext(Self.ref(4102), in: plan, true)))
        #expect(order.lastOrderChange == next && order.lastStageChange == nil)
        #expect(order.undo())
        #expect(order.changes.isEmpty && order.lastChange == nil)
        #expect(order.stage(of: Self.ref(4101))?.stage == .inProgress && order.stage(of: Self.ref(4101))?.mark != nil)
        #expect(!order.undo())

        let again = try #require(order.change(.setNext(Self.ref(4102), in: plan, true)))
        let refusedFirst = try #require(order.change(.setNext(Self.ref(4130), in: plan, true)))
        #expect(order.lastOrderChange == again && order.said == [refusedFirst, again])
        #expect(order.setStage(.yourReview, of: Self.ref(4101)) == .done)
        #expect(order.lastStageChange?.ref == Self.ref(4101) && order.lastOrderChange == nil && order.said.isEmpty)
        let refused = try #require(order.change(.setNext(Self.ref(4130), in: plan, true)))
        #expect(!refused.canUndo && order.refusal == refused && order.lastStageChange?.ref == Self.ref(4101))
        #expect(order.undo())
        #expect(order.stage(of: Self.ref(4101))?.stage == .inProgress && order.refusal == nil && order.lastChange == nil)
        #expect(OrderChanges.load(from: defaults)[Self.ref(4102)]?.isFirst == true)
        #expect(order.missions.first { $0.key == plan }?.steps.map(\.ref) == [Self.ref(4102), Self.ref(4101)])
    }

    /// Forgetting one kind of change forgets Undo of it, not of the other: Forget Stages… keeps Undo of a change to a
    /// mission, and Forget All Orders… Undo of a stage.
    @Test func forgettingOneKindKeepsTheOthersUndo() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.staged(defaults)

        let next = try #require(order.change(.setNext(Self.ref(4102), in: .plan(Self.planID), true)))
        order.forgetStages()
        #expect(order.lastOrderChange == next)

        #expect(order.setStage(.inProgress, of: Self.ref(4101)) == .done)
        order.forgetAll()
        #expect(order.changes.isEmpty && order.lastStageChange?.ref == Self.ref(4101))
        #expect(order.undo())
        #expect(order.stage(of: Self.ref(4101))?.mark == nil && order.lastChange == nil)
    }

    /// On the Board, a card dropped from Waits onto Can merge, or moved there with ⌘←, is set as next to merge in the
    /// mission whose lane it's in, as VoiceOver's action does; one that doesn't wait isn't, and where you can't change
    /// missions, neither is. The mission's lane then has its Undo line, and only what has no lane shows at the top of the
    /// page: with Lanes: None, everything does.
    @Test func aCardThatWaitsDroppedOnCanMergeIsSetAsNextInItsLanesMission() throws {
        let defaults = try Self.defaults(on: true)
        let order = Self.staged(defaults)
        let plan = MissionKey.plan(Self.planID)
        let board = order.board(kinds: [.pullRequest], lanes: .missions)
        let lane = try #require(board.lanes.first { $0.mission == plan })
        let waits = try #require(lane.cards.first { $0.ref == Self.ref(4102) })
        let first = try #require(lane.cards.first { $0.ref == Self.ref(4101) })
        #expect(waits.stage == .waits && waits.mission == plan && first.stage != .waits)
        let missions = order.missions.filter { $0.contains(waits.ref) }
        #expect(BoardRules.move(waits, to: .canMerge, isYours: true, missionChanges: true, missions: missions) == .setAsNext(plan))
        let moves = BoardMoves(board: board, missions: order.missions, order: order, missionChanges: true)
        let drag = BoardDrag(ref: waits.ref)
        let dropped = try #require(moves.drop(drag.payload, of: drag, on: .canMerge, in: .mission(plan)))
        let keyed = try #require(moves.key(waits.ref, in: .mission(plan), forward: false))
        #expect(dropped.move == .setAsNext(plan) && dropped.card.mission == plan)
        #expect(keyed.move == .setAsNext(plan) && keyed.card.mission == plan)
        let unchangeable = BoardMoves(board: board, missions: order.missions, order: order, missionChanges: false)
        #expect(unchangeable.key(waits.ref, in: .mission(plan), forward: false)?.move != .setAsNext(plan))

        var asked: [ItemRef: MissionKey] = [:]
        var places: [MissionMenuContext.UndoPlace] = []
        let tell = { (ref: ItemRef, mission: MissionKey, undo: MissionMenuContext.UndoPlace) in
            asked[ref] = mission
            places.append(undo)
        }
        #expect(OrderBoardView.setAsNext(first, in: .mission(plan), moves: moves, with: tell) == nil)
        #expect(OrderBoardView.setAsNext(waits, in: .mission(plan), moves: moves, with: nil) == nil)
        #expect(OrderBoardView.setAsNext(waits, in: .mission(plan), moves: unchangeable, with: tell) == nil)
        let set = try #require(OrderBoardView.setAsNext(waits, in: .mission(plan), moves: moves, with: tell))
        set()
        #expect(asked == [Self.ref(4102): plan] && places == [.byMission])

        MissionMenuContext.setAsNext(Self.ref(4102), in: plan, order: order)
        #expect(order.lastOrderChange?.said == "You set !4102 as next to merge" && order.lastOrderChange?.mission == plan)
        let after = order.board(kinds: [.pullRequest], lanes: .missions)
        #expect(after.lanes.first { $0.mission == plan }?.cards.first { $0.ref == Self.ref(4102) }?.stage == .canMerge)

        #expect(MissionsBody.showingTheirChanges(order.missions, board: after).contains(plan))
        #expect(MissionsBody.showingTheirChanges(order.missions, board: order.board(kinds: [.pullRequest], lanes: BoardLanes.none)).isEmpty)
        #expect(MissionsBody.showingTheirChanges(order.missions, board: nil) == Set(order.missions.map(\.key)))
    }

    private static let otherID = UUID(uuidString: "22222222-3333-4444-8555-666666666666")!
    private static let thirdID = UUID(uuidString: "33333333-4444-4555-8666-777777777777")!

    /// Two sessions' orders, the first's then the other's, and a third's where there is one, of pull requests you opened,
    /// these ready to complete, and these closed without merging.
    /// - Parameters:
    ///   - third: a third session's order, told after the other's.
    ///   - targets: those stacked on another, by the one whose branch they target.
    ///   - defaults: the preferences they're kept in.
    private static func twoOrders(
        _ first: [OrderRequest.Entry], _ other: [OrderRequest.Entry], third: [OrderRequest.Entry]? = nil, numbers: [Int],
        ready: Set<Int>, closed: Set<Int> = [], targets: [Int: Int] = [:], changes: OrderChanges = OrderChanges(),
        defaults: MemoryDefaults = MemoryDefaults()
    ) throws -> PullRequestOrder {
        defaults.set(true, forKey: PullRequestOrderSetting.defaultsKey)
        changes.save(to: defaults)
        var orders = DeclaredOrders()
        try orders.apply(OrderRequest(entries: first), now: Date(timeIntervalSince1970: 1_791_900_000), newID: planID)
        try orders.apply(OrderRequest(entries: other), now: Date(timeIntervalSince1970: 1_791_900_001), newID: otherID)
        if let third {
            try orders.apply(OrderRequest(entries: third), now: Date(timeIntervalSince1970: 1_791_900_002), newID: thirdID)
        }
        orders.save(to: defaults)
        let order = Self.service(defaults)
        order.publish(
            .azureDevOps,
            pullRequests: numbers.map { number in
                Self.ado(
                    number, from: "robin/\(number)", into: targets[number].map { "robin/\($0)" } ?? "main",
                    state: closed.contains(number) ? .closed : .open
                )
            },
            stages: Dictionary(uniqueKeysWithValues: numbers.map { number in
                (Self.ref(number), StageFacts(role: .author, isReady: ready.contains(number), votes: "0", commit: "c\(number)"))
            }),
            account: Self.account
        )
        return order
    }

    /// Why the Board doesn't set a card as next in its lane's mission, which doesn't hold it: where it waits.
    private static func waitsIn(_ key: MissionKey, _ order: PullRequestOrder) throws -> BoardMove {
        let mission = try #require(order.missions.first { $0.key == key })
        let title = order.names.title(key) ?? OrderText.title(of: mission, name: order.names.name)
        return .refused("It waits in ‘\(title)’: set it as next there")
    }

    /// A pull request in two missions waits where one of their orders holds it. In another's lane, a drop on Can merge, ⌘←
    /// and VoiceOver's action don't set it as next there, where it would still wait: the lane says where it waits. In the
    /// lane of the one that holds it they do, and it can merge. With a lane for every card, its card is that mission's.
    @Test func aCardIsSetAsNextOnlyInAMissionWhoseOrderHoldsIt() throws {
        // !4101 after !4100 in the first order; first, before !4105, in the other.
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4101)), .init(link: Self.link(4105), after: ["4101"])],
            numbers: [4100, 4101, 4105], ready: [4101]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        #expect(order.stage(of: Self.ref(4101))?.stage == .waits)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions) == [first])

        let moves = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        let elsewhere = try #require(moves.card(Self.ref(4101), in: .mission(other)))
        #expect(elsewhere.mission == other && elsewhere.stage == .waits && elsewhere.step?.standing == .next)
        let why = try Self.waitsIn(first, order)
        let drag = BoardDrag(ref: Self.ref(4101))
        #expect(moves.drop(drag.payload, of: drag, on: .canMerge, in: .mission(other))?.move == why)
        #expect(moves.key(Self.ref(4101), in: .mission(other), forward: false)?.move == why)
        #expect(OrderBoardView.setAsNext(elsewhere, in: .mission(other), moves: moves, with: { _, _, _ in }) == nil)

        // With a lane for every card, its card speaks for the first order, which holds it.
        let all = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: BoardLanes.none), missions: order.missions, order: order, missionChanges: true)
        #expect(all.card(Self.ref(4101), in: .all)?.mission == first)
        #expect(all.key(Self.ref(4101), in: .all, forward: false)?.move == .setAsNext(first))
        // Its VoiceOver action there says its Undo is at the top, as that lane shows no mission's.
        var places: [MissionMenuContext.UndoPlace] = []
        let allCard = try #require(all.card(Self.ref(4101), in: .all))
        let setAll = try #require(OrderBoardView.setAsNext(allCard, in: .all, moves: all, with: { _, _, undo in places.append(undo) }))
        setAll()
        #expect(places == [.top])

        let held = try #require(moves.card(Self.ref(4101), in: .mission(first)))
        let set = try #require(OrderBoardView.setAsNext(held, in: .mission(first), moves: moves) { ref, mission, undo in
            MissionMenuContext.setAsNext(ref, in: mission, order: order, undo: undo)
        })
        #expect(moves.drop(drag.payload, of: drag, on: .canMerge, in: .mission(first))?.move == .setAsNext(first))
        set()
        #expect(order.lastOrderChange?.mission == first)
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
    }

    /// Two orders that put !4101 and !4102 the other way round hold each in one of them, "check the order": each is set as
    /// next only in the one that holds it, by a drop in its lane, or with a lane for every card, where its card is that
    /// one's; then it can merge.
    @Test func whereTwoOrdersGoRoundEachIsSetAsNextWhereItsHeld() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4101), after: ["4102"]), .init(link: Self.link(4102))],
            [.init(link: Self.link(4101)), .init(link: Self.link(4102), after: ["4101"])],
            numbers: [4101, 4102], ready: [4101, 4102]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        #expect(order.stage(of: Self.ref(4101))?.stage == .waits && order.stage(of: Self.ref(4102))?.stage == .waits)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions) == [first])
        #expect(StageOrder.holders(of: Self.ref(4102), in: order.missions) == [other])
        // Each one's stage names the order that goes the other way, as its mission's header does.
        let otherTitle = try #require(order.names.title(other)), firstTitle = try #require(order.names.title(first))
        #expect(order.stage(of: Self.ref(4101))?.why == .orderHolds("‘\(otherTitle)’ puts !4102 after it: check the order"))
        #expect(order.stage(of: Self.ref(4102))?.why == .orderHolds("‘\(firstTitle)’ puts !4101 after it: check the order"))

        let moves = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        let inFirst = try Self.waitsIn(first, order), inOther = try Self.waitsIn(other, order)
        #expect(moves.key(Self.ref(4101), in: .mission(other), forward: false)?.move == inFirst)
        #expect(moves.key(Self.ref(4102), in: .mission(first), forward: false)?.move == inOther)
        #expect(moves.key(Self.ref(4101), in: .mission(first), forward: false)?.move == .setAsNext(first))
        let all = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: BoardLanes.none), missions: order.missions, order: order, missionChanges: true)
        #expect(all.key(Self.ref(4101), in: .all, forward: false)?.move == .setAsNext(first))
        #expect(all.key(Self.ref(4102), in: .all, forward: false)?.move == .setAsNext(other))

        MissionMenuContext.setAsNext(Self.ref(4101), in: first, order: order)
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
        #expect(order.stage(of: Self.ref(4102))?.stage == .waits)
    }

    /// A pull request both missions' orders hold waits in each. Set as next to merge in one, it still waits in the other: the
    /// Board and VoiceOver say what for, and where. Only one mission has it as next, so Set as Next there leaves it waiting
    /// in the first again; that one's Merge After takes away what it waits for, and it can merge.
    @Test func setAsNextWhereBothOrdersHoldItSaysWhereItStillWaits() throws {
        // !4101 after !4100 in the first order, and after !4102 in the other.
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        #expect(Set(StageOrder.holders(of: Self.ref(4101), in: order.missions)) == [first, other])
        let title = { (key: MissionKey) throws -> String in
            let mission = try #require(order.missions.first { $0.key == key })
            return order.names.title(key) ?? OrderText.title(of: mission, name: order.names.name)
        }
        let stillInFirst = "It still waits for !4100 in ‘\(try title(first))’: its Mission ▸ Merge After there takes that away"
        let stillInOther = "It still waits for !4102 in ‘\(try title(other))’: its Mission ▸ Merge After there takes that away"
        #expect(BoardText.stillWaits(Self.ref(4101), besides: other, in: order.missions, names: order.names) == stillInFirst)
        #expect(BoardText.stillWaits(Self.ref(4101), besides: first, in: order.missions, names: order.names) == stillInOther)

        let context = try #require(MissionMenuContext.of(Self.ref(4101), order: order, mission: other, undo: .byMission))
        let edit = OrderEdit.setNext(Self.ref(4101), in: other, true)
        let done = try #require(order.change(edit))
        #expect(order.stage(of: Self.ref(4101))?.stage == .waits)
        #expect(BoardText.stillWaits(Self.ref(4101), besides: other, in: order.missions, names: order.names) == stillInFirst)
        #expect(context.spoken(done, of: edit) == OrderText.spoken(done.said, undo: "in its mission") + " "
            + OrderText.spoken(SpokenText.unquoted(stillInFirst), undo: nil) + ".")
        #expect(!context.spoken(done, of: edit).contains("‘") && !context.spoken(done, of: edit).contains("!"))

        #expect(order.change(.setNext(Self.ref(4101), in: first, true)) != nil)
        #expect(order.stage(of: Self.ref(4101))?.stage == .waits)
        #expect(BoardText.stillWaits(Self.ref(4101), besides: first, in: order.missions, names: order.names) == stillInOther)

        let free = OrderEdit.mergeAfter(Self.ref(4101), Self.ref(4102), in: other, false)
        let freed = try #require(order.change(free))
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
        #expect(BoardText.stillWaits(Self.ref(4101), besides: first, in: order.missions, names: order.names) == nil)
        #expect(context.spoken(freed, of: free) == OrderText.spoken(freed.said, undo: freed.canUndo ? "in its mission" : nil))
    }

    /// Where both orders hold it and you set it as next in one, the Board doesn't set it as next in the other, where it
    /// would only wait in the first again, back and forth: it says it's next in the first, and that the other's Merge After
    /// takes away what it waits for there; nor does VoiceOver offer it. That Merge After frees it.
    @Test func whereBothOrdersHoldItTheBoardDoesntMoveWhereItsNextBackAndForth() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101]
        )
        let holders = StageOrder.holders(of: Self.ref(4101), in: order.missions)
        #expect(Set(holders) == [.plan(Self.planID), .plan(Self.otherID)])
        let (one, two) = (holders[0], holders[1])
        let waitsFor = { (key: MissionKey) in key == .plan(Self.planID) ? "!4100" : "!4102" }
        let title = { (key: MissionKey) throws -> String in
            let mission = try #require(order.missions.first { $0.key == key })
            return order.names.title(key) ?? OrderText.title(of: mission, name: order.names.name)
        }
        let all = {
            BoardMoves(board: order.board(kinds: [.pullRequest], lanes: BoardLanes.none), missions: order.missions, order: order, missionChanges: true)
        }
        #expect(all().key(Self.ref(4101), in: .all, forward: false)?.move == .setAsNext(one))
        MissionMenuContext.setAsNext(Self.ref(4101), in: one, order: order, undo: .top)
        #expect(order.stage(of: Self.ref(4101))?.stage == .waits)
        let frees = "its Mission ▸ Merge After there takes that away"
        #expect(order.stillWaits(Self.ref(4101), nextIn: one) == "It still waits for \(waitsFor(two)) in ‘\(try title(two))’: \(frees)")
        #expect(order.stillWaits(Self.ref(4101), nextIn: two) == nil)
        // Nor in a mission it isn't next in, where it never is.
        #expect(order.stillWaits(Self.ref(4101), nextIn: .mine(UUID())) == nil)
        // What VoiceOver hears of a change BriefBar refused is only why, though one of yours has it next there.
        let refused = try #require(order.change(.setNext(Self.ref(4101), in: .mine(UUID()), true)))
        #expect(!refused.canUndo)
        let again = OrderEdit.setNext(Self.ref(4101), in: one, true)
        #expect(
            MissionMenuContext(order: order, mission: one).spoken(refused, of: again) == OrderText.spoken(refused.said, undo: nil)
        )
        order.dismissRefusal()

        // With a lane for every card, its one card is the other's now: ⌘← doesn't set it as next there.
        let why = BoardMove.refused(
            "It's next to merge in ‘\(try title(one))’ and still waits for \(waitsFor(two)) in ‘\(try title(two))’: \(frees)"
        )
        let moves = all()
        let card = try #require(moves.card(Self.ref(4101), in: .all))
        #expect(card.mission == two)
        #expect(moves.key(Self.ref(4101), in: .all, forward: false)?.move == why)
        #expect(OrderBoardView.setAsNext(card, in: .all, moves: moves, with: { _, _, _ in }) == nil)
        // Nor in either mission's lane.
        let lanes = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        let drag = BoardDrag(ref: Self.ref(4101))
        #expect(lanes.drop(drag.payload, of: drag, on: .canMerge, in: .mission(two))?.move == why)
        #expect(lanes.key(Self.ref(4101), in: .mission(one), forward: false)?.move == why)
        #expect(order.changes[Self.ref(4101)]?.first == one)

        let other = Self.ref(two == .plan(Self.planID) ? 4100 : 4102)
        order.change(.mergeAfter(Self.ref(4101), other, in: two, false))
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
    }

    /// Once you moved what the first's order puts it after out of the first, or put that one after it with Merge After, set
    /// as next there, the Board sets it as next in the other, where it doesn't wait in the first again.
    @Test(arguments: [false, true])
    func onceYouFreedItInTheFirstTheBoardSetsItAsNextInTheOther(byMergeAfter: Bool) throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        let moves = {
            BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        }
        let mission = { order.missions.first { $0.key == first } }
        MissionMenuContext.setAsNext(Self.ref(4101), in: first, order: order)
        #expect(order.nextsHeldAgain == [Self.ref(4101): [other: first]])
        let held = moves().key(Self.ref(4101), in: .mission(other), forward: false)?.move
        #expect(held != .setAsNext(other) && held?.isTaken == false)

        if byMergeAfter {
            order.change(.mergeAfter(Self.ref(4100), Self.ref(4101), in: first, true))
        } else {
            order.change(.move([Self.ref(4100)], to: .into(.mine(UUID())), from: first))
            #expect(mission()?.contains(Self.ref(4100)) == false)
        }

        #expect(order.nextsHeldAgain.isEmpty)
        #expect(moves().key(Self.ref(4101), in: .mission(other), forward: false)?.move == .setAsNext(other))
        MissionMenuContext.setAsNext(Self.ref(4101), in: other, order: order)
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions).isEmpty)
    }

    /// Your next in the first keeps a line of the first's order that goes round with what that order puts it after: !4102
    /// after it, while !4100, which it comes after, is stacked on !4102. Set as next in the other instead, that line would be
    /// set aside rather than its own, and it would wait for !4100 in the first again: the Board doesn't, as the Mission
    /// menu's Set as Next to Merge shows.
    @Test func whereYourNextKeepsALineThatWouldGoRoundTheBoardDoesntSetItAsNextInTheOther() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"]), .init(link: Self.link(4102), after: ["4101"])],
            [.init(link: Self.link(4103)), .init(link: Self.link(4101), after: ["4103"])],
            numbers: [4100, 4101, 4102, 4103], ready: [4101], targets: [4100: 4102]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        MissionMenuContext.setAsNext(Self.ref(4101), in: first, order: order)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions) == [other])
        #expect(order.nextsHeldAgain == [Self.ref(4101): [other: first]])
        let moves = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        let move = moves.key(Self.ref(4101), in: .mission(other), forward: false)?.move
        #expect(move != .setAsNext(other) && move?.isTaken == false)

        MissionMenuContext.setAsNext(Self.ref(4101), in: other, order: order)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions) == [first])
        #expect(order.stage(of: Self.ref(4101))?.stage == .waits)
        // And back: set as next in the first again, the other's order would hold it again.
        #expect(order.nextsHeldAgain == [Self.ref(4101): [first: other]])
        // None while Pull Request Order is off.
        order.setOn(false)
        #expect(order.nextsHeldAgain.isEmpty)
    }

    /// A next an order went against since is no next of yours: where both orders hold it then, nothing says it's next in the
    /// first.
    @Test func aNextAnOrderWentAgainstIsntOneTheFirstWouldHoldAgain() throws {
        let defaults = MemoryDefaults()
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101], defaults: defaults
        )
        let first = MissionKey.plan(Self.planID)
        MissionMenuContext.setAsNext(Self.ref(4101), in: first, order: order)
        #expect(order.nextsHeldAgain == [Self.ref(4101): [.plan(Self.otherID): first]])

        // The first's session tells its order again, a day later, with !4101 after !4102 too.
        var orders = DeclaredOrders.load(from: defaults)
        _ = try orders.apply(
            OrderRequest(plan: Self.planID.uuidString, revision: 1, entries: [
                .init(link: Self.link(4100)), .init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4100", "4102"]),
            ]),
            now: Date(timeIntervalSince1970: 1_792_086_400)
        )
        orders.save(to: defaults)
        order.reloadOrders()

        #expect(order.changes[Self.ref(4101)]?.holds(in: order.orders) == false)
        #expect(Set(StageOrder.holders(of: Self.ref(4101), in: order.missions)) == [first, .plan(Self.otherID)])
        #expect(order.nextsHeldAgain.isEmpty)
    }

    /// Where its next in the other would set aside the first's line, as yours goes before a session's order, the Board sets
    /// it as next there: !4100, which the first puts it after, is in the other too, where it would wait for it.
    @Test func whereItsNextInTheOtherWouldSetAsideTheFirstsLineTheBoardSetsItAsNextThere() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        MissionMenuContext.setAsNext(Self.ref(4101), in: first, order: order)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions) == [other])
        #expect(order.nextsHeldAgain.isEmpty)
        let moves = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        #expect(moves.key(Self.ref(4101), in: .mission(other), forward: false)?.move == .setAsNext(other))

        MissionMenuContext.setAsNext(Self.ref(4101), in: other, order: order)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions).isEmpty)
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
    }

    /// With three missions, whether the first's order would hold it again depends on the one it's set as next in: in the
    /// second, which hasn't !4100, the first's line after !4100 comes back. Where the third has !4100 and !4102, its next
    /// there sets aside both the first's line and the second's: the Board sets it as next there, where it can merge, and
    /// says where it still waits only in the second's lane. Where the third hasn't them, it says so in both lanes, each
    /// naming its own mission.
    @Test(arguments: [true, false])
    func withThreeMissionsTheBoardSetsItAsNextInTheOneWhoseNextFreesIt(thirdHasThem: Bool) throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            third: (thirdHasThem ? [.init(link: Self.link(4100)), .init(link: Self.link(4102))] : [])
                + [.init(link: Self.link(4103)), .init(link: Self.link(4101), after: ["4103"])],
            numbers: [4100, 4101, 4102, 4103], ready: [4101]
        )
        let first = MissionKey.plan(Self.planID), second = MissionKey.plan(Self.otherID), third = MissionKey.plan(Self.thirdID)
        MissionMenuContext.setAsNext(Self.ref(4101), in: first, order: order)
        #expect(Set(StageOrder.holders(of: Self.ref(4101), in: order.missions)) == [second, third])
        #expect(order.nextsHeldAgain == [Self.ref(4101): thirdHasThem ? [second: first] : [second: first, third: first]])

        let title = { (key: MissionKey) throws -> String in
            let mission = try #require(order.missions.first { $0.key == key })
            return order.names.title(key) ?? OrderText.title(of: mission, name: order.names.name)
        }
        let stillWaits = { (key: MissionKey, number: Int) throws -> BoardMove in
            let (next, waits) = (try title(first), try title(key))
            return .refused(
                "It's next to merge in ‘\(next)’ and still waits for !\(number) in ‘\(waits)’: its Mission ▸ Merge After there takes that away"
            )
        }
        let moves = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        let (inSecond, inThird) = (try stillWaits(second, 4102), thirdHasThem ? BoardMove.setAsNext(third) : try stillWaits(third, 4103))
        #expect(moves.key(Self.ref(4101), in: .mission(second), forward: false)?.move == inSecond)
        #expect(moves.key(Self.ref(4101), in: .mission(third), forward: false)?.move == inThird)
        guard thirdHasThem else { return }

        MissionMenuContext.setAsNext(Self.ref(4101), in: third, order: order)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions).isEmpty)
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
    }

    /// Where two orders go round, the stage names the other as its mission's header does, as soon as you rename it or give
    /// it BriefBar's name back, though nothing BriefBar knows of the pull requests changed.
    @Test func theStageNamesAnOrderThatGoesRoundAsSoonAsYouRenameIt() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4101), after: ["4102"]), .init(link: Self.link(4102))],
            [.init(link: Self.link(4101)), .init(link: Self.link(4102), after: ["4101"])],
            numbers: [4101, 4102], ready: [4101, 4102]
        )
        let other = try #require(order.missions.first { $0.key == .plan(Self.otherID) })
        let briefBars = try #require(order.names.title(other.key))
        let says = { (name: String) -> StageWhy in .orderHolds("‘\(name)’ puts !4102 after it: check the order") }
        #expect(order.stage(of: Self.ref(4101))?.why == says(briefBars))

        #expect(order.rename(other, to: "Payments") == .named)
        #expect(order.stage(of: Self.ref(4101))?.why == says("Payments"))
        order.useBriefBarsName(other.key)
        #expect(order.stage(of: Self.ref(4101))?.why == says(briefBars))
    }

    /// Where two orders go round, why a card didn't move stays as you rename the other, whose name its stage's words say at
    /// once, or give it BriefBar's name back: its stage didn't change. It goes once its stage does.
    @Test func renamingTheOrderItsStageNamesKeepsWhyACardDidntMove() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4101), after: ["4102"]), .init(link: Self.link(4102))],
            [.init(link: Self.link(4101)), .init(link: Self.link(4102), after: ["4101"])],
            numbers: [4101, 4102], ready: [4101, 4102]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions) == [first])
        let moves = BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        let refused = try Self.waitsIn(first, order)
        #expect(moves.key(Self.ref(4101), in: .mission(other), forward: false)?.move == refused)
        guard case .refused(let why) = refused else { return }
        let reading = try #require(order.stage(of: Self.ref(4101)))
        // As the Board keeps it while the details cover it (`OrderBoardView.say`).
        order.stageRefusal = StageRefusal(ref: Self.ref(4101), why: why, reading: reading)

        let mission = try #require(order.missions.first { $0.key == other })
        #expect(order.rename(mission, to: "Payments") == .named)
        let renamed = try #require(order.stage(of: Self.ref(4101)))
        #expect(renamed.why == .orderHolds("‘Payments’ puts !4102 after it: check the order") && renamed != reading)
        #expect(order.stageRefusal(of: Self.ref(4101)) == why)
        order.useBriefBarsName(other)
        #expect(order.stage(of: Self.ref(4101)) == reading)
        #expect(order.stageRefusal(of: Self.ref(4101)) == why)

        StageCommand.perform(.move(.yourReview), on: Self.ref(4101), order: order, undo: .lane)
        #expect(order.stage(of: Self.ref(4101))?.stage == .yourReview)
        #expect(order.stageRefusal(of: Self.ref(4101)) == nil)
    }

    /// Where its order no longer puts it after one that hasn't merged, set as next there, the Board sets it as next in the
    /// other: it doesn't wait in the first again. Also once that one left the lists, as Azure DevOps' do once one completes,
    /// where BriefBar knows it merged only by what it saw (`OrderEvidence`), and there it can merge.
    @Test func whereTheFirstNoLongerHoldsItTheBoardSetsItAsNextInTheOther() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        MissionMenuContext.setAsNext(Self.ref(4101), in: first, order: order, undo: .top)
        #expect(order.changes[Self.ref(4101)]?.first == first && StageOrder.holders(of: Self.ref(4101), in: order.missions) == [other])
        #expect(order.nextsHeldAgain == [Self.ref(4101): [other: first]])
        let publish = { (numbers: [Int]) in
            order.publish(
                .azureDevOps,
                pullRequests: numbers.map { Self.ado($0, from: "robin/\($0)", state: $0 == 4100 ? .merged : .open) },
                stages: Dictionary(uniqueKeysWithValues: numbers.map { number in
                    (Self.ref(number), StageFacts(role: .author, state: number == 4100 ? .merged : .open, isReady: number == 4101, votes: "0", commit: "c\(number)"))
                }),
                account: Self.account
            )
        }
        let moves = {
            BoardMoves(board: order.board(kinds: [.pullRequest], lanes: .missions), missions: order.missions, order: order, missionChanges: true)
        }
        publish([4100, 4101, 4102])
        #expect(order.nextsHeldAgain.isEmpty)
        #expect(moves().key(Self.ref(4101), in: .mission(other), forward: false)?.move == .setAsNext(other))

        publish([4101, 4102])
        #expect(order.missions.first { $0.key == first }?.steps.first { $0.ref == Self.ref(4100) }?.status == .merged)
        #expect(order.nextsHeldAgain.isEmpty)
        #expect(moves().key(Self.ref(4101), in: .mission(other), forward: false)?.move == .setAsNext(other))
        MissionMenuContext.setAsNext(Self.ref(4101), in: other, order: order)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions).isEmpty)
        #expect(order.stage(of: Self.ref(4101))?.stage == .canMerge)
    }

    /// Refused, as at the most changes BriefBar keeps, Set as Next says why, and not where it still waits: it isn't next
    /// there.
    @Test func aRefusedSetAsNextDoesntSayWhereItStillWaits() throws {
        let full = OrderChanges((1...OrderChanges.mostChanges).map { number in
            OrderChange(
                ref: .pullRequest(organization: "contoso", number: 20_000 + number), placement: .outside,
                changedAt: Date(timeIntervalSince1970: 1_791_000_000)
            )
        })
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101], changes: full
        )
        let first = MissionKey.plan(Self.planID)
        let edit = OrderEdit.setNext(Self.ref(4101), in: first, true)

        let refused = try #require(order.change(edit))

        #expect(!refused.canUndo && refused.said == "BriefBar keeps \(OrderChanges.mostChanges) of your changes: undo some first")
        #expect(order.stillWaits(Self.ref(4101), nextIn: first) == nil)
        let context = MissionMenuContext(order: order, mission: first)
        #expect(context.spoken(refused, of: edit) == OrderText.spoken(refused.said, undo: nil))
    }

    /// Where the other mission's order needs checking, as one it puts before the pull request closed, that's where it's
    /// said to wait.
    @Test func whereTheOtherMissionsOrderNeedsCheckingItSaysSo() throws {
        let order = try Self.twoOrders(
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            [.init(link: Self.link(4102)), .init(link: Self.link(4101), after: ["4102"])],
            numbers: [4100, 4101, 4102], ready: [4101], closed: [4102]
        )
        let first = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        let mission = try #require(order.missions.first { $0.key == other })
        let hold = StageOrder.hold(Self.ref(4101), in: mission, among: order.missions)
        if case .holds = hold {} else { Issue.record("Its order there doesn't need checking: \(String(describing: hold))") }
        let title = order.names.title(other) ?? OrderText.title(of: mission, name: order.names.name)
        #expect(BoardText.stillWaits(Self.ref(4101), besides: first, in: order.missions, names: order.names)
            == "It still waits in ‘\(title)’, whose order needs checking")
    }

    /// A waiting pull request in the mission you focus on, whose card is another mission's that holds it, still counts as
    /// the focused mission's: first in Waits, wearing Next, as the earliest of its order there.
    @Test func aWaitingPullRequestInTheMissionYouFocusOnStaysFirstThoughAnotherOrderHoldsIt() throws {
        // The mission to focus on: !4101, then !4105, then !4106. Another's order puts !4101 after !4100: it holds !4101.
        let order = try Self.twoOrders(
            [.init(link: Self.link(4101)), .init(link: Self.link(4105), after: ["4101"]), .init(link: Self.link(4106), after: ["4105"])],
            [.init(link: Self.link(4100)), .init(link: Self.link(4101), after: ["4100"])],
            numbers: [4100, 4101, 4105, 4106], ready: [4101, 4106]
        )
        let focused = MissionKey.plan(Self.planID), other = MissionKey.plan(Self.otherID)
        order.setFocus(focused)
        #expect(order.missions.first?.key == focused && order.missions.first?.isFocused == true)
        #expect(order.stage(of: Self.ref(4101))?.stage == .waits && order.stage(of: Self.ref(4106))?.stage == .waits)
        #expect(StageOrder.holders(of: Self.ref(4101), in: order.missions) == [other])

        let board = order.board(kinds: [.pullRequest], lanes: .missions)
        #expect(board.nextInColumn[.waits] == Self.ref(4101))
        let all = order.board(kinds: [.pullRequest], lanes: BoardLanes.none)
        let waitsNext = try #require(all.lanes.first?.cards(in: .waits).first)
        #expect(waitsNext.ref == Self.ref(4101) && waitsNext.mission == other && waitsNext.isFocused)
        #expect(all.nextInColumn[.waits] == Self.ref(4101))
    }

    /// A split's line to a pull request that holds nothing up, as one abandoned, isn't known through a change of yours to the
    /// split, even a Set as Next on another of its pull requests: once it's reactivated, the line holds it up, and the order
    /// takes the split back, with it waiting where its order puts it. So too once what it was after has merged meanwhile,
    /// and when BriefBar was quit and opened again before.
    @Test(arguments: [false, true], [false, true])
    func aSplitsLineToAnAbandonedOneTakesItBackOnceItsReactivatedThoughYouChangedTheSplitSince(firstMerged: Bool, reopened: Bool)
        throws {
        // 4401; 4402 after 4401; 4403; 4404 after 4403; 4405.
        var entries: [OrderRequest.Entry] = [
            .init(link: Self.link(4401)), .init(link: Self.link(4402), after: ["4401"]), .init(link: Self.link(4403)),
            .init(link: Self.link(4404), after: ["4403"]), .init(link: Self.link(4405)),
        ]
        let defaults = try Self.defaults(on: true, order: entries)
        let clock = Clock()
        var order = Self.service(defaults, clock: clock)
        let mine = MissionKey.mine(UUID())
        func publish(_ states: [Int: PullRequestState] = [:]) {
            order.publish(.azureDevOps, pullRequests: (4401...4405).map { Self.ado($0, from: "robin/\($0)", state: states[$0] ?? .open) })
        }
        func minute() { clock.now = clock.now.addingTimeInterval(60) }
        publish()
        minute()
        let split = OrderSplitMove([4403, 4404, 4405].map(Self.ref), to: .into(mine))
        try #require(order.change(.split(.plan(Self.planID), [split])) != nil)
        minute()
        try #require(order.change(.setNext(Self.ref(4403), in: mine, true))?.touched.isEmpty == false)
        minute()
        publish([4402: .closed])
        // The session puts the abandoned 4402 after 4401 and 4403: a line across the split that holds nothing up.
        minute()
        var revised = DeclaredOrders.load(from: defaults)
        entries[1] = .init(link: Self.link(4402), after: ["4401", "4403"])
        try revised.apply(OrderRequest(plan: Self.planID.uuidString, revision: 1, entries: entries), now: clock.now)
        revised.save(to: defaults)
        order.reloadOrders()
        #expect(order.changes.all.allSatisfy { $0.overridden == nil })
        minute()
        try #require(order.change(.setNext(Self.ref(4405), in: mine, true))?.touched.isEmpty == false)

        minute()
        if reopened { order = Self.service(defaults, clock: clock) }
        publish(firstMerged ? [4401: .merged] : [:])
        #expect(order.changes[Self.ref(4403)]?.overridden?.by == Self.planID)
        let mission = try #require(order.missions.first { $0.key == .plan(Self.planID) })
        let step = try #require(mission.steps.first { $0.ref == Self.ref(4402) })
        #expect(step.prerequisites.map(\.ref).contains(Self.ref(4403)))
    }
}
