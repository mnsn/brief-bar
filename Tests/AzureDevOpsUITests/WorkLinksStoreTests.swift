import AzureDevOpsCore
import BriefBarCore
import BriefBarUI
import CopilotTasks
import Foundation
import Testing
@testable import AzureDevOpsUI

/// What Azure DevOps tells Show Links: the made-up links, pull requests, work items and tasks of the demo, which never use
/// the Azure CLI or Azure DevOps.
@MainActor
@Suite(.opensNothing) struct WorkLinksStoreTests {
    private let organization = DemoData.organization
    private let session = ItemRef.session("1d6b2c7e-4f0a-4b8e-9c31-5a2e7d8f6b01")!

    @Test func aTaskSentToCopilotLinksItsSessionToWhatItCameFromAndWhatItOpened() {
        let workItem = ItemRef.workItem(organization: "contoso", id: 5112)
        let pullRequest = ItemRef.pullRequest(organization: "contoso", number: 4091)
        let sent = CopilotTaskEntry(
            id: session.id, workItem: WorkItemReference(organization: "Contoso", project: "Storefront", id: 5112),
            options: CopilotModel.standard, startedAt: Date(), status: RunStatus(phase: .finished),
            pullRequest: URL(string: "https://dev.azure.com/contoso/Storefront/_git/payments-api/pullrequest/4091")
        )
        #expect(Set(WorkLinksStore.links(of: sent, session: session).map(\.pair))
            == [LinkPair(session, workItem)!, LinkPair(session, pullRequest)!, LinkPair(workItem, pullRequest)!])
        #expect(WorkLinksStore.links(of: sent, session: session).allSatisfy { $0.origin == .copilot })

        let fixing = CopilotTaskEntry(
            id: session.id, workItem: nil,
            onPullRequest: PullRequestReference(organization: "contoso", project: "Storefront", repository: "shop-web", id: 4088,
                                                sourceBranch: "delivery-estimates"),
            action: .fixBuild, options: CopilotModel.standard, startedAt: Date(), status: RunStatus(phase: .working),
            pullRequest: URL(string: "https://dev.azure.com/contoso/Storefront/_git/shop-web/pullrequest/4088")
        )
        #expect(Set(WorkLinksStore.links(of: fixing, session: session).map(\.pair))
            == [LinkPair(session, .pullRequest(organization: "contoso", number: 4088))!])
    }

    @Test func theDemoLinksItsPullRequestsWorkItemsAndTasks() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        await workLinks.loadOnce()

        // The coupon pull request: its bug and task in Azure DevOps, and the task Copilot opened it from.
        let coupon = links.connections(of: .pullRequest(organization: organization, number: 4091))
        #expect(Set(coupon.map(\.item.ref).filter { $0.kind == .workItem })
            == [.workItem(organization: organization, id: 5110), .workItem(organization: organization, id: 5112)])
        let task = try #require(coupon.first { $0.item.ref == session })
        #expect(task.item.state == .done)
        #expect(task.item.menu != nil)
        // A teammate's pull request on a sprint's story, which the lists don't show, as Azure DevOps has it.
        let story = links.connections(of: .workItem(organization: organization, id: 5101))
        #expect(story.map(\.item.title) == ["Save items for later in the cart service"])
        #expect(story.first?.item.status == "Active")
        // A work item that isn't in the sprint, linked to one of your pull requests.
        let retry = links.connections(of: .pullRequest(organization: organization, number: 4102))
        #expect(retry.map(\.item.title) == ["Retry payments that fail for a moment"])
        // The bug reaches the session through its pull request.
        let bug = links.connections(of: .workItem(organization: organization, id: 5110))
        #expect(bug.first { $0.item.ref == session }?.via?.ref == .pullRequest(organization: organization, number: 4091))
        #expect(links.unknown([.workItem, .pullRequest]).isEmpty)
        // A story's tasks, in the sprint, are something to sum up besides what's linked; a task has none.
        #expect(links.describe(.workItem(organization: organization, id: 5101)).parts == 4)
        #expect(links.describe(.workItem(organization: organization, id: 5103)).parts == 0)

        // What's linked that the lists and the sprint don't show stays looked up once it's been read, so the engine keeps
        // it rather than forgetting it and reading it again.
        let inputs = workLinks.inputs()
        #expect(inputs.workItemLookups == Set([5160, 5170, 5181, 5182, 5183].map { WorkItemKey(organization, $0) }))
        #expect(inputs.pullRequestLookups == [PRKey(organization, 4118), PRKey(organization, 4120)])
        await workLinks.loadOnce()
        #expect(workLinks.inputs() == inputs)

        links.setOn(false)
        #expect(links.connections(of: .pullRequest(organization: organization, number: 4091)).isEmpty)
        #expect(workLinks.inputs().workItemLookups.isEmpty)
    }

    /// What a window's Sprint page shows besides the sprint, Sprint 41 here, whose tasks are linked to your pull requests, is
    /// read for its pull requests apart from the sprint's (`LinkEngine.Inputs.pageItems`): nothing else the engine is told
    /// changes, so those tasks are still read as linked work items, and your pull requests' stories and My Work's Map stay as
    /// they were.
    @Test func whatTheSprintPageShowsBesidesChangesNothingElseItReads() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        await workLinks.loadOnce()
        let before = workLinks.inputs()
        #expect(before.pageItems.isEmpty)

        let previous = try #require(DemoData.teamSprints().sprints.first { $0.name == "Sprint 41" })
        sprint.show(.sprint(previous))
        sprint.setPageVisible(true, for: "window")
        var browsing = workLinks.inputs()
        let linkedTasks = Set([5181, 5182].map { WorkItemKey(organization, $0) })
        #expect(browsing.pageItems.isSuperset(of: linkedTasks.union([WorkItemKey(organization, 5180)])))
        #expect(browsing.pageItems.isDisjoint(with: before.sprintItems))
        #expect(browsing.workItemLookups.isSuperset(of: linkedTasks))
        browsing.pageItems = []
        #expect(browsing == before)
    }

    /// Stories (§7.4.1, §7.4.2): only while Pull Request Order is on too, which stories your pull requests are for, by
    /// each linked work item's own type, with the parents of tasks to read when nothing else has them.
    @Test func itWorksOutYourPullRequestsStoriesOnlyWhilePullRequestOrderWantsThem() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let off = PullRequestOrder(defaults: MemoryDefaults(), isDemo: false)
        let withoutOrder = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings, order: off
        )
        await withoutOrder.loadOnce()
        #expect(withoutOrder.storiesRead == WorkLinksStore.Stories())
        #expect(!withoutOrder.inputs().wantsStories && withoutOrder.inputs().parentLookups.isEmpty)

        let order = PullRequestOrder(defaults: MemoryDefaults(), isDemo: true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings,
            order: order
        )
        await workLinks.loadOnce()
        let read = workLinks.storiesRead
        #expect(read.areRead)
        let checkout = ItemRef.workItem(organization: organization, id: 5180)
        #expect(read.byPullRequest[PRKey(organization, 4113)] == [
            OrderStory(ref: checkout, type: "User Story", task: .workItem(organization: organization, id: 5181), rank: 1),
        ])
        // A bug on the backlog is a story itself, and its task in the sprint gives it.
        #expect(read.byPullRequest[PRKey(organization, 4091)]?.map(\.ref) == [.workItem(organization: organization, id: 5110)])
        #expect(read.byPullRequest[PRKey(organization, 4091)]?.first?.task == .workItem(organization: organization, id: 5112))
        // A pull request whose work items aren't read: none known yet.
        #expect(read.byPullRequest[PRKey(organization, 4110)] == nil)
        // Each one's work items, all of them, for its mission's name, once its stories are known.
        #expect(read.workItemsByPullRequest[PRKey(organization, 4091)] == [5110, 5112].map { .workItem(organization: organization, id: $0) })
        #expect(Set(read.workItemsByPullRequest.keys) == Set(read.byPullRequest.keys))
        // The stories and tasks, for their titles: the one outside the sprint, read as a parent, among them.
        #expect(read.workItems.first { $0.id == 5180 }?.title == "Checkout redesign")
        #expect(Set(read.workItems.map(\.id)).isSuperset(of: [5180, 5181, 5182, 5183, 5110, 5112]))
        // The parents of tasks: the engine reads only those nothing else has.
        let inputs = workLinks.inputs()
        #expect(inputs.wantsStories)
        #expect(inputs.parentLookups == Set([5110, 5140, 5180].map { WorkItemKey(organization, $0) }))
    }

    /// The dependencies Azure DevOps links go to My Work's Map as Show Links reads them; and, only while a window shows My
    /// Work on screen with its Map chosen, Show Links reads what the work items it can show that no list or sprint has are:
    /// those you added, and those the lines you said name.
    @Test func theMapGetsItsDependenciesAndHasWhatItNamesReadOnlyWhileItShows() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let order = PullRequestOrder(defaults: MemoryDefaults(), isDemo: true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings,
            order: order
        )
        let dependencies = MapDependencies(sprint: sprint, settings: settings, client: store.client)
        workLinks.dependencies = dependencies
        await workLinks.loadOnce()
        let demo = DemoData.workLinks(now: Date()).dependencies
        #expect(!demo.isEmpty && dependencies.known == demo)

        let added = WorkItemKey(organization, 9001), named = WorkItemKey(organization, 9002)
        order.addMapItem(added.linkRef, home: nil, undo: "")
        order.setMapLine(from: .card(named.linkRef), to: .card(.workItem(organization: organization, id: 5150)), on: true, undo: "")
        #expect(workLinks.inputs().workItemLookups.isDisjoint(with: [added, named]))
        order.setMyWorkPage(true)
        order.setMyWorkView(.map)
        // Chosen, but with no window showing it, nothing.
        #expect(workLinks.inputs().workItemLookups.isDisjoint(with: [added, named]))
        workLinks.setMyWorkOnScreen(true)
        let lookups = workLinks.inputs().workItemLookups
        #expect(lookups.isSuperset(of: [added, named]))
        // Those the sprint has it reads already.
        #expect(lookups.isDisjoint(with: demo.map(\.before)))
        order.setMyWorkView(.board)
        #expect(workLinks.inputs().workItemLookups.isDisjoint(with: [added, named]))
        order.setMyWorkView(.map)
        workLinks.setMyWorkOnScreen(false)
        #expect(workLinks.inputs().workItemLookups.isDisjoint(with: [added, named]))
    }

    /// The Map's places to look up go first to what you added, then to what the lines you said name, then to what the
    /// dependencies Azure DevOps links do; and none to what the sprint or your lists have, which needs no lookup.
    @Test func theMapLooksUpWhatYouAddedFirstAndNothingTheSprintHas() {
        func ref(_ id: Int) -> ItemRef { .workItem(organization: organization, id: id) }
        let lookups = WorkLinksStore.mapLookups(
            added: [ref(9004), ref(9003)], said: [ref(9002), ref(5104)], linked: [ref(5101), ref(5102), ref(9001)],
            listed: [ref(5101), ref(5102), ref(5104)], most: 3
        )
        #expect(lookups == [ref(9003), ref(9004), ref(9002)])
    }

    /// The Map's parents to read climb from your work up the parents known, a level at a time: those read with their parent
    /// otherwise need no read but are climbed through, parents that loop end where they started, and no more than `most`.
    @Test func theMapReadsTheParentsAboveYourWorkALevelAtATime() {
        func key(_ id: Int) -> WorkItemKey { WorkItemKey(organization, id) }
        var parents = [key(5103): key(5101), key(5101): key(5190), key(9001): key(9002), key(9002): key(9001)]
        let known: Set<WorkItemKey> = [key(5103), key(5101)]
        #expect(WorkLinksStore.mapParentLookups(from: [key(5103)], parents: parents, known: known) == [key(5190)])
        // Once the feature's read with its parent, its epic is read too.
        parents[key(5190)] = key(5195)
        #expect(WorkLinksStore.mapParentLookups(from: [key(5103)], parents: parents, known: known) == [key(5190), key(5195)])
        #expect(WorkLinksStore.mapParentLookups(from: [key(9001)], parents: parents, known: []) == [key(9001), key(9002)])
        #expect(WorkLinksStore.mapParentLookups(from: [key(9003), key(9001)], parents: parents, known: [], most: 2) == [key(9001), key(9003)])
        #expect(WorkLinksStore.mapParentLookups(from: [], parents: parents, known: known).isEmpty)
    }

    /// Only while a window shows My Work's Map on screen with Parents showing any, Show Links reads the parents above your
    /// work that nothing else read with theirs, however high Parents goes, so another level shows at once: the feature and
    /// epic above the story of your pull request at Stories too, the story above tasks outside the sprint, and a work item
    /// you added to the Map. The sprint's it reads already, while something shows the sprint; once nothing does, it's read
    /// no more, so the Map reads them itself.
    @Test func theMapReadsYourWorksParentsOnlyWhileItShowsThem() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        sprint.setVisible(true, for: "sprint")
        let order = PullRequestOrder(defaults: MemoryDefaults(), isDemo: true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings,
            order: order
        )
        await workLinks.loadOnce()
        PullRequestOrderFacts(order: order, store: store, settings: settings, details: nil, workLinks: workLinks).publish()
        func key(_ id: Int) -> WorkItemKey { WorkItemKey(organization, id) }
        let added = key(9001)
        order.addMapItem(added.linkRef, home: nil, undo: "")
        order.setMyWorkPage(true)
        order.setMyWorkView(.map)
        #expect(workLinks.inputs().mapParents.isEmpty)
        workLinks.setMyWorkOnScreen(true)
        let wanted = workLinks.inputs().mapParents
        #expect(order.mapParentLevel == MapParentLevel.stories)
        #expect(wanted.isSuperset(of: [key(5180), key(5190), key(5195), added]))
        #expect(wanted.isDisjoint(with: [key(5101), key(5103), key(5110), key(5112), key(5160)]))
        // Your pull request's bug and task in the sprint, once nothing shows it.
        sprint.setVisible(false, for: "sprint")
        #expect(workLinks.inputs().mapParents.isSuperset(of: [key(5110), key(5112)]))
        sprint.setVisible(true, for: "sprint")
        order.setMapParentLevel(MapParentLevel.none)
        #expect(workLinks.inputs().mapParents.isEmpty)
        order.setMapParentLevel(MapParentLevel.all)
        #expect(workLinks.inputs().mapParents == wanted)
        order.setMyWorkView(.board)
        #expect(workLinks.inputs().mapParents.isEmpty)
        order.setMyWorkView(.map)
        workLinks.setMyWorkOnScreen(false)
        #expect(workLinks.inputs().mapParents.isEmpty)
    }

    /// The Map climbs from the work items the pull requests on your board are linked to, as their cards show them, those
    /// you linked in BriefBar too; and from none of a pull request off it, such as someone else's you finished reviewing.
    @Test func theMapClimbsFromTheWorkOfThePullRequestsOnYourBoard() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let order = PullRequestOrder(defaults: MemoryDefaults(), isDemo: true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings,
            order: order
        )
        await workLinks.loadOnce()
        PullRequestOrderFacts(order: order, store: store, settings: settings, details: nil, workLinks: workLinks).publish()
        func key(_ id: Int) -> WorkItemKey { WorkItemKey(organization, id) }
        let yours = ItemRef.pullRequest(organization: organization, number: 4102)
        let jordans = ItemRef.pullRequest(organization: organization, number: 4113)
        links.link(yours, key(9300).linkRef)
        links.link(jordans, key(9310).linkRef)
        order.setMyWorkPage(true)
        order.setMyWorkView(.map)
        workLinks.setMyWorkOnScreen(true)
        #expect(order.refsOnBoard(kinds: [.pullRequest]).isSuperset(of: [yours, jordans]))
        #expect(workLinks.inputs().mapParents.isSuperset(of: [key(9300), key(9310)]))

        #expect(order.finishedReview(jordans) == .done)

        #expect(!order.refsOnBoard(kinds: [.pullRequest]).contains(jordans))
        let wanted = workLinks.inputs().mapParents
        #expect(wanted.contains(key(9300)) && !wanted.contains(key(9310)))
    }

    /// Show Links tells My Work's Map the parents of the work items it read, and the Related links Azure DevOps has, while
    /// it's on; nothing once it's off.
    @Test func theMapIsToldTheParentsAndRelatedLinksWhileShowLinksIsOn() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings,
            order: PullRequestOrder(defaults: MemoryDefaults(), isDemo: true)
        )
        let dependencies = MapDependencies(sprint: sprint, settings: settings, client: store.client)
        workLinks.dependencies = dependencies
        func key(_ id: Int) -> WorkItemKey { WorkItemKey(organization, id) }
        workLinks.start()
        defer { workLinks.stop() }
        // The sprint's task under its story, the linked story under its feature, and that feature under its epic, once read.
        try await until("the parents are told") { dependencies.parents[key(5190)] == key(5195) }
        #expect(dependencies.parents[key(5103)] == key(5101) && dependencies.parents[key(5160)] == key(5190))
        #expect(dependencies.related == [RelatedWork(key(5103), key(5104)), RelatedWork(key(5110), key(5160))])
        links.setOn(false)
        try await until("they're taken back") { dependencies.parents.isEmpty && dependencies.related.isEmpty }
    }

    /// The Map climbs from your work in the sprint only while Show shows your work: with Show: Pull Requests, a sprint read
    /// before has none of its parents read. Changing Show tells the engine at once. It climbs from the work My Work has cards
    /// for, not from a story of yours whose tasks are all someone else's.
    @Test func theMapClimbsFromYourSprintWorkOnlyWhileShowShowsIt() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .live, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: false)
        links.setOn(true)
        let order = PullRequestOrder(defaults: MemoryDefaults(), isDemo: false)
        order.setOn(true)
        order.setMyWorkPage(true)
        order.setMyWorkView(.map)
        // Your task in the sprint, under a story the sprint doesn't have.
        var board = DemoData.sprintBoard(now: Date())
        let task = WorkItem(
            id: 9101, organization: organization, project: "Storefront", type: "Task", title: "Check the coupon totals",
            state: "Active", category: .inProgress, assignedTo: DemoData.me, parentId: 9100
        )
        board.rows.append(SprintBoard.Row(parent: nil, tasks: [task]))
        // A story of yours whose one task is a teammate's, under a feature the sprint doesn't have: My Work has no card for it.
        let storyOfTheirs = WorkItem(
            id: 9200, organization: organization, project: "Storefront", type: "User Story", title: "Coupons in every language",
            state: "Active", category: .inProgress, assignedTo: DemoData.me, parentId: 9199
        )
        let theirs = WorkItem(
            id: 9201, organization: organization, project: "Storefront", type: "Task", title: "Translate the coupon errors",
            state: "Active", category: .inProgress, assignedTo: Person(id: "6f1c1a52-0000-4000-8000-00000000b001", name: "Sam Rivera"),
            parentId: 9200
        )
        board.rows.append(SprintBoard.Row(parent: storyOfTheirs, tasks: [theirs]))
        sprint.receive(SprintSnapshot(board: board, hasLoaded: true))
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings,
            order: order
        )
        // An engine that reads nothing: the test reads what it's told to.
        let engines = Engines()
        workLinks.makeEngine = { onChange in
            engines.told.append(onChange)
            return LinkEngine(client: ADOClient(tokens: NoTokens())) { _ in }
        }
        workLinks.setMyWorkOnScreen(true)
        workLinks.start()
        defer { workLinks.stop() }
        try await until("Show Links reads") { engines.told.count == 1 && workLinks.engineInputs != nil }
        // Once what the lists and the Map changed has settled (their debounces take up to 300 ms): nothing else tells the
        // engine anything after.
        try await Task.sleep(for: .milliseconds(600))
        let story = WorkItemKey(organization, 9100)
        #expect(settings.myWorkShows == .pullRequests)
        #expect(workLinks.engineInputs?.mapParents.contains(story) == false)

        settings.myWorkShows = .sprintTasks
        try await until("its story's read") { workLinks.engineInputs?.mapParents.contains(story) == true }
        #expect(workLinks.engineInputs?.mapParents.isDisjoint(with: [9199, 9200, 9201].map { WorkItemKey(organization, $0) }) == true)
        settings.myWorkShows = .pullRequests
        try await until("it isn't") { workLinks.engineInputs?.mapParents.contains(story) == false }
    }

    /// The Map is told each parent read for it, so that it draws again as one is read, or its title or state changes, though
    /// no work item's parent did: as when the top one is read, which has none.
    @Test func theMapIsToldOfEachParentReadForIt() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .live, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: false)
        links.setOn(true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        let dependencies = MapDependencies(sprint: sprint, settings: settings, client: store.client)
        workLinks.dependencies = dependencies
        // An engine that reads nothing, and whose own reads don't reach the store: the test tells what it read.
        let engines = Engines()
        workLinks.makeEngine = { onChange in
            engines.told.append(onChange)
            return LinkEngine(client: ADOClient(tokens: NoTokens())) { _ in }
        }
        workLinks.start()
        defer { workLinks.stop() }
        try await until("Show Links reads") { engines.told.count == 1 }
        func key(_ id: Int) -> WorkItemKey { WorkItemKey(organization, id) }
        func item(_ id: Int, _ type: String, _ title: String, parent: Int? = nil) -> WorkItem {
            WorkItem(
                id: id, organization: organization, project: "Storefront", type: type, title: title, state: "Active",
                category: .inProgress, parentId: parent
            )
        }
        let story = item(9001, "User Story", "Save items for later", parent: 9002)
        engines.told[0](WorkLinks(mapParents: [key(9001): story]))
        try await until("the story's read") { dependencies.parentItems == [key(9001): story] }
        #expect(dependencies.parents == [key(9001): key(9002)])
        // The feature above it, at the top: no work item's parent changes.
        let feature = item(9002, "Feature", "Cart")
        engines.told[0](WorkLinks(mapParents: [key(9001): story, key(9002): feature]))
        try await until("the feature's read") { dependencies.parentItems[key(9002)] == feature }
        #expect(dependencies.parents == [key(9001): key(9002)])
        let renamed = item(9002, "Feature", "Cart and wish list")
        engines.told[0](WorkLinks(mapParents: [key(9001): story, key(9002): renamed]))
        try await until("it's renamed") { dependencies.parentItems[key(9002)] == renamed }
        links.setOn(false)
        try await until("they're taken back") { dependencies.parentItems.isEmpty }
    }

    /// Your work outside the sprint is the sprint's to Show Links, whose pull requests it reads and which it doesn't look up,
    /// only while My Work shows its cards, with + All My Tasks: not for + Sprint Tasks' line alone.
    @Test func yourWorkOutsideTheSprintIsReadAsTheSprintsWhileMyWorkShowsItsCards() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        await workLinks.loadOnce()
        let outside = Set(try #require(sprint.outside).items.map { WorkItemKey(organization, $0.id) })
        let checkout = Set([5181, 5182, 5183].map { WorkItemKey(organization, $0) })
        #expect(outside.isSuperset(of: checkout))
        #expect(workLinks.inputs().sprintItems.isDisjoint(with: outside))
        #expect(workLinks.inputs().workItemLookups.isSuperset(of: checkout))

        sprint.setOutside(.count, for: "myWork.7")
        #expect(workLinks.inputs().sprintItems.isDisjoint(with: outside))
        sprint.setOutside(.cards, for: "myWork.7")
        let inputs = workLinks.inputs()
        #expect(inputs.sprintItems.isSuperset(of: outside))
        #expect(inputs.workItemLookups.isDisjoint(with: outside))
        sprint.setOutside(nil, for: "myWork.7")
        #expect(workLinks.inputs().sprintItems.isDisjoint(with: outside))
    }

    /// One of your pull requests, in the lists, shows in BriefBar's window from a link to it, as the source says; a
    /// teammate's, which the lists don't have, opens only where it lives.
    @Test func yourPullRequestsShowInBriefBarFromALink() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        var shown: [PRKey] = []
        var shows = true
        workLinks.showPullRequest = { key in
            shown.append(key)
            return shows
        }
        await workLinks.loadOnce()

        let coupon = links.describe(.pullRequest(organization: organization, number: 4091))
        let show = try #require(coupon.show)
        #expect(show())
        #expect(shown == [PRKey(organization, 4091)])
        // Where it can't show, its caller opens it where it lives.
        shows = false
        #expect(!show())
        #expect(links.describe(.pullRequest(organization: organization, number: 4120)).show == nil)
        #expect(links.describe(.workItem(organization: organization, id: 5101)).show == nil)
    }

    /// The pull request a task names: the one it works on, or the one it opened, in Azure DevOps.
    @Test func aTaskNamesThePullRequestItWorksOnOrOpened() throws {
        let entries = CopilotTaskEntry.demo(now: Date())
        #expect(entries.map(\.pullRequestKey) == [PRKey(organization, 4091), nil, PRKey(organization, 4088)])
        var onGitHub = try #require(entries.first)
        onGitHub.pullRequest = URL(string: "https://github.com/octo/shop-web/pull/12")
        #expect(onGitHub.pullRequestKey == nil)
    }

    @Test func itTellsWhatItKnowsOfItsPullRequestsAndTasksWithoutReadingMore() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        await workLinks.loadOnce()

        // One of your pull requests: all that's read of it, with the build that ran on it.
        let coupon = try #require(workLinks.tell(.pullRequest(organization: organization, number: 4091)))
        #expect(coupon.sentence.hasPrefix("Ready to complete: Approved by"))
        // Which its sentence says, once.
        #expect(!coupon.facts.contains { $0.label == "Reviewers" })
        #expect(coupon.facts.first?.label == "Comments")
        #expect(coupon.runs.map(\.name) == ["payments-api CI"])
        #expect(coupon.runs.first?.state == .done)
        // A teammate's, which the lists don't show: what the pull request says itself.
        let saved = try #require(workLinks.tell(.pullRequest(organization: organization, number: 4120)))
        #expect(saved.facts.first == ItemStory.Fact("Author", "Sam Rivera"))
        #expect(saved.runs.isEmpty)
        #expect(saved.footnote != nil)
        // A task sent to Copilot: how it went, what it opened, and the summary it ended with.
        let task = try #require(workLinks.tell(session))
        #expect(task.sentence == "Opened !4091")
        #expect(task.facts == [ItemStory.Fact("Model", "Claude Opus 5.5 · Max")])
        #expect(task.account?.overview == "Coupon totals now round half up, with tests for every currency. Opened pull request 4091.")
        // Azure DevOps doesn't tell about the app's own sessions.
        #expect(workLinks.tell(.session("0b6c1f44-6a1e-4c55-9d0e-3f0a6f1c2a01")!) == nil)
        // A sprint's work item: who has it and how its tasks stand.
        let story = try #require(workLinks.tell(.workItem(organization: organization, id: 5101)))
        #expect(story.sentence == "Active")
        #expect(story.facts.prefix(2) == [ItemStory.Fact("Assigned to", "Robin Diaz"), ItemStory.Fact("Tasks", "1 of 4 done")])
        #expect(story.more == [ItemStory.Fact("Type", "User Story")])
        #expect(story.facts.contains(ItemStory.Fact("Work", "6 h left")))
        #expect(workLinks.tell(.workItem(organization: organization, id: 9999)) == nil)
    }

    @Test func whoSentAPullRequestInAChatIsntShared() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        await workLinks.loadOnce()

        // Dana sent it in Teams, and it needs you; Priya sent the other, and you approved it.
        for (number, status) in [(4113, "Needs You"), (4108, "Answered")] {
            let ref = ItemRef.pullRequest(organization: organization, number: number)
            let row = links.describe(ref)
            #expect(row.status == status)
            #expect(row.statusToShare == "Active")
            let story = try #require(workLinks.tell(ref))
            #expect(story.sentence.contains("sent this in Teams"))
            let shared = try #require(story.sharedSentence)
            #expect(!shared.isEmpty)
            for said in ["Dana", "Priya", "Teams", "sent this"] {
                #expect(!shared.contains(said))
            }
        }
        // One that's there for itself says so as it is.
        let coupon = links.describe(.pullRequest(organization: organization, number: 4091))
        #expect(coupon.sharedStatus == nil)
        #expect(try #require(workLinks.tell(coupon.ref)).sharedSentence == nil)
    }

    /// A task's row and story say how it works, not for how long, which its date says: a minute later, they're the same.
    @Test func aTaskAtWorkSaysTheSameAsTimePasses() async throws {
        let start = Date(timeIntervalSince1970: 1_792_000_000)
        let working = try #require(CopilotTaskEntry.demo(now: start).first { $0.status.phase == .working && $0.workItem?.id == 5103 })
        // The lists say for how long.
        #expect(working.sentence(now: start) == "Working for 6m: Run the cart tests")
        #expect(working.sentence(now: start.addingTimeInterval(60)) == "Working for 7m: Run the cart tests")
        #expect(working.sentence(now: nil) == "Working: Run the cart tests")
        #expect(WorkLinksStore.story(of: working).sentence == "Working: Run the cart tests")

        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        await workLinks.loadOnce()
        let row = links.describe(try #require(ItemRef.session(working.id)))
        #expect(row.status == "Working: Run the cart tests")
    }

    /// The work sent to Copilot waits on Copilot while it goes on, and on you once the one sent last for something failed,
    /// unless that's done since.
    @Test func workSentToCopilotWaitsOnYouOnceTheOneSentLastFailed() {
        func sent(_ phase: RunPhase, minutesAgo: Double, session: Int) -> CopilotTaskEntry {
            CopilotTaskEntry(
                id: String(format: "1d6b2c7e-4f0a-4b8e-9c31-%012d", session),
                workItem: WorkItemReference(organization: "Contoso", project: "Storefront", id: 5103), options: CopilotModel.standard,
                startedAt: Date(timeIntervalSince1970: 1_792_000_000 - minutesAgo * 60), status: RunStatus(phase: phase)
            )
        }
        let task = ItemRef.workItem(organization: "contoso", id: 5103)
        let failed = sent(.failed, minutesAgo: 10, session: 1)
        #expect(failed.target == task)
        // A work item, by its type when it's known, and "it" on itself.
        #expect(CopilotTaskEntry.waits(of: [failed], isDone: { _ in false }) { _ in "Task" } == [ItemStory.Wait(
            .you, "you, to look at Copilot's work on task 5103, which failed", about: ItemRef.session(failed.id),
            onItself: .init(task, "you, to look at Copilot's work on it, which failed")
        )])
        #expect(CopilotTaskEntry.waits(of: [failed], isDone: { _ in false }).map(\.text)
            == ["you, to look at Copilot's work on work item 5103, which failed"])
        // Sent again since: Copilot's at it, whichever order they come in.
        let working = sent(.working, minutesAgo: 1, session: 2)
        #expect(CopilotTaskEntry.waits(of: [failed, working], isDone: { _ in false }) { _ in "Task" }.map(\.text) == ["Copilot, on task 5103"])
        // Or the task is done since.
        #expect(CopilotTaskEntry.waits(of: [failed]) { $0 == task }.isEmpty)
        // A task's work that went on to a pull request and failed there, sent again on that pull request since: among all
        // that was sent, it's not the latest, though it's the task's.
        let pullRequest = PullRequestReference(organization: "contoso", project: "Storefront", repository: "shop-web", id: 4120,
                                               sourceBranch: "saved-items")
        var wentOn = sent(.failed, minutesAgo: 10, session: 3)
        wentOn.onPullRequest = pullRequest
        var again = sent(.finished, minutesAgo: 2, session: 4)
        again.workItem = nil
        again.onPullRequest = pullRequest
        #expect(CopilotTaskEntry.waits(of: [wentOn], isDone: { _ in false }).map(\.text)
            == ["you, to look at Copilot's work on !4120, which failed"])
        #expect(CopilotTaskEntry.waits(of: [wentOn], among: [again, wentOn], isDone: { _ in false }).isEmpty)
    }

    /// A work item's story told before its details were read, as Where It Stands asks for it as it shows, is told again
    /// once they are, so a summary asked for then has its description and comments.
    @Test func aWorkItemsStoryIsToldAgainOnceItsDetailsAreRead() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        links.setOn(true)
        let stories = ItemStories(links: links)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(links: links, stories: stories, store: store, sprint: sprint, copilot: copilot, settings: settings)
        let details = WorkItemDetailsStore(mode: .demo, client: store.client, board: sprint.$board.eraseToAnyPublisher())
        workLinks.details = details
        await workLinks.loadOnce()
        let item = try #require(sprint.board?.rows.compactMap(\.parent).first { $0.id == 5101 })
        let row = links.describe(item.linkRef)
        await stories.tell([row])
        #expect(stories.story(for: item.linkRef)?.notesRead == false)
        await details.loadOnce(item)
        await stories.tell([row])
        #expect(stories.story(for: item.linkRef)?.notesRead == true)
        #expect(stories.story(for: item.linkRef)?.notes.isEmpty == false)
    }

    /// Someone else signed in to the Azure CLI: what was told of Azure DevOps' things goes, and is told again as the new
    /// one when asked; the first sign-in, or the same one, changes nothing.
    @Test func anotherAccountForgetsWhatWasToldOfAzureDevOps() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        links.setOn(true)
        let stories = ItemStories(links: links)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(links: links, stories: stories, store: store, sprint: sprint, copilot: copilot, settings: settings)
        await workLinks.loadOnce()
        let item = try #require(sprint.board?.rows.compactMap(\.parent).first { $0.id == 5101 })
        let row = links.describe(item.linkRef)
        await stories.tell([row])
        workLinks.accountChanged("robin")
        workLinks.accountChanged("robin")
        #expect(stories.story(for: item.linkRef) != nil)
        workLinks.accountChanged("sam")
        #expect(!stories.hasTold(item.linkRef))
        await stories.tell([row])
        #expect(stories.story(for: item.linkRef) != nil)
        // Signed in as another while Show Links is off: once it's on again, stories are told as the new one.
        links.setOn(false)
        workLinks.accountChanged("alex")
        links.setOn(true)
        await stories.tell([row])
        #expect(stories.story(for: item.linkRef) != nil)
    }

    /// What Azure DevOps reads of its things for a summary, as one is written: in the demo, what it has, never Azure DevOps,
    /// by the labels of its stories' notes, again once someone else signs in; and nothing while Show Links is off, or once
    /// it stops.
    @Test func itReadsMoreOfItsThingsForASummaryFromWhatTheDemoHas() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .demo)
        let sprint = SprintStore(settings: settings, mode: .demo, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .demo, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: true)
        links.setOn(true)
        let stories = ItemStories(links: links)
        await store.loadOnce()
        await sprint.loadOnce()
        let workLinks = WorkLinksStore(links: links, stories: stories, store: store, sprint: sprint, copilot: copilot, settings: settings)
        await workLinks.loadOnce()

        // One of your pull requests: its made-up description, and its threads as the pull requests read them.
        let retry = ItemRef.pullRequest(organization: organization, number: 4102)
        let parts = try #require(await stories.context(for: [retry])[retry])
        #expect(parts.map(\.label) == ["Description", "Comment threads"])
        #expect(parts[0].value.hasPrefix("Payments that fail for a moment, with a timeout or a 503, are tried again"))
        #expect(parts[0].value.contains("\nTesting\n• Unit tests for the backoff schedule"))
        #expect(parts[1].value.hasPrefix("Unresolved (2):\nYou on src/PaymentsClient.cs:88: I went with exponential backoff"))
        #expect(parts[1].value.contains(" — Sam Rivera: Could we cap the backoff at 30 seconds?"))
        // One without a description or a comment; a teammate's, which the lists don't show, as made up.
        let renamed = ItemRef.pullRequest(organization: organization, number: 4079)
        #expect(await workLinks.context(renamed) == [ItemStory.Fact("Comment threads", "No comments.")])
        let saved = await workLinks.context(.pullRequest(organization: organization, number: 4120))
        #expect(saved.map(\.label) == ["Description"])

        // A sprint's story: its made-up details, by the labels of its story's notes, so they take their places.
        let story = ItemRef.workItem(organization: organization, id: 5101)
        let details = await workLinks.context(story)
        #expect(details.map(\.label) == ["Description", "Acceptance Criteria", "Latest comments"])
        #expect(details[0].value.hasPrefix("As a shopper, I want to save items for later from my cart"))
        // Its comments, the oldest first, so that the answer follows Priya's question.
        #expect(details[2].value.hasPrefix("Sam Rivera: The design is in Figma"))
        #expect(details[2].value.hasSuffix("\nRobin Diaz: Only signed-in shoppers for now. Guests get a prompt to sign in when they try."))
        #expect(details[2].value.components(separatedBy: "\n").count == 3)
        // And the same from its details on screen.
        let shown = WorkItemDetailsStore(mode: .demo, client: store.client, board: sprint.$board.eraseToAnyPublisher())
        workLinks.details = shown
        await shown.loadOnce(try #require(sprint.board?.rows.compactMap(\.parent).first { $0.id == 5101 }))
        #expect(await workLinks.context(story) == details)
        // What it doesn't know, or isn't its own, has nothing more.
        #expect(await workLinks.context(.workItem(organization: organization, id: 9999)).isEmpty)
        #expect(await workLinks.context(.pullRequest(organization: organization, number: 9999)).isEmpty)
        #expect(await workLinks.context(session).isEmpty)

        // Told again as someone else who signed in, it reads for them too.
        workLinks.accountChanged("robin")
        workLinks.accountChanged("sam")
        #expect(await stories.context(for: [retry, story]).keys.sorted() == [story, retry])

        // Nothing while Show Links is off.
        links.setOn(false)
        #expect(await workLinks.context(retry).isEmpty)
        #expect(await workLinks.context(story).isEmpty)
        #expect(await stories.context(for: [retry, story]).isEmpty)
        links.setOn(true)
        // Nor once Azure DevOps stops.
        workLinks.stop()
        #expect(await stories.context(for: [retry, story]).isEmpty)
    }

    /// Someone else signed in while Show Links reads: what was read as the last one goes at once, before it's told of
    /// again, and what the engine that read as them still brings is left out; what's read as the new one is taken.
    /// Turned on while Show Links reads already: the linked work items are read again with their parents, and then the
    /// parents that nothing else has, as soon as that read lands.
    @Test func turningPullRequestOrderOnReadsTheStoriesParentsOnceTheirTasksAreRead() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .live, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: false)
        links.setOn(true)
        let order = PullRequestOrder(defaults: MemoryDefaults(), isDemo: false)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings,
            order: order
        )
        // An engine that reads nothing, and whose own reads don't reach the store: the test tells what it read.
        let engines = Engines()
        workLinks.makeEngine = { onChange in
            engines.told.append(onChange)
            return LinkEngine(client: ADOClient(tokens: NoTokens())) { _ in }
        }
        workLinks.start()
        defer { workLinks.stop() }
        try await until("Show Links reads") { engines.told.count == 1 && workLinks.engineInputs != nil }
        #expect(workLinks.engineInputs?.wantsStories == false)
        // Show Links read the pull request's task, without its parent, as stories weren't wanted.
        var task = WorkItem(
            id: 5181, organization: organization, project: "Storefront", type: "Task", title: "Speed up the checkout page",
            state: "Active", category: .inProgress
        )
        let pullRequest = PRKey(organization, 4113)
        engines.told[0](WorkLinks(workItemsOfPullRequests: [pullRequest: [5181]], workItems: [WorkItemKey(organization, 5181): task]))
        // Once the engine was told to look it up, as Links changed, and what the lists and Links changed has settled (their
        // debounces take up to 300 ms): nothing else tells the engine anything after.
        try await until("the task's looked up") { workLinks.engineInputs?.workItemLookups.contains(WorkItemKey(organization, 5181)) == true }
        try await Task.sleep(for: .milliseconds(600))

        order.setOn(true)
        try await until("stories are wanted") { workLinks.engineInputs?.wantsStories == true }
        #expect(workLinks.engineInputs?.parentLookups.isEmpty == true)
        // Until the engine reads the task again, with what stories want, its pull request's stories aren't known: its
        // mission isn't named from half of what it's made of.
        engines.told[0](WorkLinks(
            workItemsOfPullRequests: [pullRequest: [5181]], workItems: [WorkItemKey(organization, 5181): task],
            pendingWorkItems: [WorkItemKey(organization, 5181)]
        ))
        try await until("its stories wait for the task") { workLinks.storiesRead.areRead && workLinks.storiesRead.byPullRequest.isEmpty }
        // The task, read again with its parent, which changes no link: its story is to read next.
        task.parentId = 5180
        task.rank = 1
        engines.told[0](WorkLinks(workItemsOfPullRequests: [pullRequest: [5181]], workItems: [WorkItemKey(organization, 5181): task]))
        try await until("the story's to read") { workLinks.engineInputs?.parentLookups == [WorkItemKey(organization, 5180)] }
        #expect(workLinks.storiesRead.byPullRequest[pullRequest]?.map(\.ref) == [.workItem(organization: organization, id: 5180)])
        // A pull request whose work items couldn't be read has none known, rather than keep every story's mission unseen.
        let unreadable = PRKey(organization, 4114)
        engines.told[0](WorkLinks(
            workItemsOfPullRequests: [pullRequest: [5181]], workItems: [WorkItemKey(organization, 5181): task],
            unreadablePullRequests: [unreadable]
        ))
        try await until("it's counted as read") { workLinks.storiesRead.byPullRequest[PRKey(organization.lowercased(), 4114)] == [] }
        #expect(workLinks.storiesRead.workItemsByPullRequest[PRKey(organization.lowercased(), 4114)] == [])
    }

    @Test func anotherAccountForgetsWhatWasReadAsTheLastOne() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .live, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: false)
        links.setOn(true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        // Engines with nothing to read, and no way to: the test tells what each one read.
        let engines = Engines()
        workLinks.makeEngine = { onChange in
            engines.told.append(onChange)
            return LinkEngine(client: ADOClient(tokens: NoTokens()), onChange: onChange)
        }
        workLinks.start()
        defer { workLinks.stop() }
        try await until("Show Links reads") { engines.told.count == 1 }
        // A teammate's pull request on a sprint's story, which the lists don't show.
        let key = PRKey(organization, 4120)
        let ref = ItemRef.pullRequest(organization: organization, number: 4120)
        let read = WorkLinks(pullRequests: [key: try #require(DemoData.workLinks(now: Date()).pullRequests[key])])
        engines.told[0](read)
        try await until("what's read as Robin") { workLinks.tell(ref) != nil }
        #expect(links.describe(ref).title == "Save items for later in the cart service")

        workLinks.accountChanged("robin")
        workLinks.accountChanged("sam")
        #expect(workLinks.tell(ref) == nil)
        #expect(links.describe(ref).title == "Pull request 4120")
        #expect(engines.told.count == 2)
        // What the engine reading as Robin still brings is left out.
        engines.told[0](read)
        try await Task.sleep(for: .milliseconds(50))
        #expect(workLinks.tell(ref) == nil)
        // What's read as Sam is taken.
        engines.told[1](read)
        try await until("what's read as Sam") { workLinks.tell(ref) != nil }
    }

    /// A linked work item whose state BriefBar changed from My Work shows so at once, and stays so over what the engine read
    /// before, until it reads it again since, as Azure DevOps has it then; one Show Links doesn't read changes nothing. Set
    /// to a state the team's process counts as done though its name doesn't say so, it stays done while the engine reads it
    /// in that state, guessing its category from its name.
    @Test func aLinkedWorkItemWhoseStateChangedShowsSoUntilItsReadAgain() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .live, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: false)
        links.setOn(true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        // An engine that reads nothing, and whose own reads don't reach the store: the test tells what it read.
        let engines = Engines()
        workLinks.makeEngine = { onChange in
            engines.told.append(onChange)
            return LinkEngine(client: ADOClient(tokens: NoTokens())) { _ in }
        }
        workLinks.start()
        defer { workLinks.stop() }
        try await until("Show Links reads") { engines.told.count == 1 }
        let key = WorkItemKey(organization, 9001), other = WorkItemKey(organization, 9002)
        func task(_ id: Int, _ state: String, changed seconds: TimeInterval) -> WorkItem {
            WorkItem(
                id: id, organization: organization, project: "Storefront", type: "Task", title: "Check the coupon totals",
                state: state, category: WorkItem.Category(category: nil, state: state), changedAt: Date(timeIntervalSince1970: seconds)
            )
        }
        let before = task(9001, "Active", changed: 1_000)
        engines.told[0](WorkLinks(workItems: [key: before]))
        try await until("it's read") { workLinks.linkedWorkItem(key) == before }

        workLinks.changedState(key, to: task(9001, "Closed", changed: 2_000))
        #expect(workLinks.linkedWorkItem(key)?.state == "Closed")
        workLinks.changedState(other, to: task(9002, "Closed", changed: 2_000))
        #expect(workLinks.linkedWorkItem(other) == nil)
        // A read from before the change, as one under way while it went.
        engines.told[0](WorkLinks(workItems: [key: before, other: task(9002, "New", changed: 1_000)]))
        try await until("that read") { workLinks.linkedWorkItem(other) != nil }
        #expect(workLinks.linkedWorkItem(key)?.state == "Closed")
        // Read again since: as Azure DevOps has it, here Active again, as someone set it back.
        engines.told[0](WorkLinks(workItems: [key: task(9001, "Active", changed: 3_000)]))
        try await until("the read since") { workLinks.linkedWorkItem(other) == nil }
        #expect(workLinks.linkedWorkItem(key)?.state == "Active")

        // Set to a state the team's process counts as done, which its name doesn't say: it stays done as the engine reads it
        // in that state, at the change.
        var shipped = task(9001, "Ready to ship", changed: 4_000)
        shipped.category = .completed
        workLinks.changedState(key, to: shipped)
        #expect(workLinks.linkedWorkItem(key)?.category == .completed)
        let guessed = task(9001, "Ready to ship", changed: 4_000)
        #expect(guessed.category != .completed)
        engines.told[0](WorkLinks(workItems: [key: guessed, other: task(9002, "New", changed: 1_000)]))
        try await until("its read") { workLinks.linkedWorkItem(other) != nil }
        #expect(workLinks.linkedWorkItem(key)?.category == .completed)
        // Read in another state since: as the engine read it.
        engines.told[0](WorkLinks(workItems: [key: task(9001, "Active", changed: 5_000)]))
        try await until("the read in another state") { workLinks.linkedWorkItem(other) == nil }
        #expect(workLinks.linkedWorkItem(key) == task(9001, "Active", changed: 5_000))
    }

    /// A change of a work item's state from My Work never changes what it's under: the Map still shows the parent Show Links
    /// read, though the change went from an older read of it under another, as your work outside the sprint was last read
    /// before My Work came to show only pull requests; so too once Show Links reads it again, at the change.
    @Test func aChangeOfAWorkItemsStateKeepsTheParentShowLinksRead() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .live, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: false)
        links.setOn(true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        let dependencies = MapDependencies(sprint: sprint, settings: settings, client: store.client)
        workLinks.dependencies = dependencies
        // An engine that reads nothing, and whose own reads don't reach the store: the test tells what it read.
        let engines = Engines()
        workLinks.makeEngine = { onChange in
            engines.told.append(onChange)
            return LinkEngine(client: ADOClient(tokens: NoTokens())) { _ in }
        }
        workLinks.start()
        defer { workLinks.stop() }
        try await until("Show Links reads") { engines.told.count == 1 }
        let key = WorkItemKey(organization, 9001), other = WorkItemKey(organization, 9002)
        let parent = WorkItemKey(organization, 9102)
        func task(_ id: Int, _ state: String, under parent: Int, changed seconds: TimeInterval) -> WorkItem {
            WorkItem(
                id: id, organization: organization, project: "Storefront", type: "Task", title: "Check the coupon totals",
                state: state, category: WorkItem.Category(category: nil, state: state), parentId: parent,
                changedAt: Date(timeIntervalSince1970: seconds)
            )
        }
        let moved = task(9001, "Active", under: 9102, changed: 2_000)
        engines.told[0](WorkLinks(workItems: [key: moved], mapParents: [key: moved]))
        try await until("it's read under its new parent") { dependencies.parents[key] == parent }

        // Changed from what was read of it before it moved, under its old parent, as Azure DevOps answered.
        workLinks.changedState(key, to: task(9001, "Closed", under: 9101, changed: 3_000))
        #expect(workLinks.linkedWorkItem(key)?.state == "Closed")
        #expect(workLinks.linkedWorkItem(key)?.parentId == 9102)
        #expect(dependencies.parents[key] == parent)
        // Read again at the change.
        let closed = task(9001, "Closed", under: 9102, changed: 3_000)
        engines.told[0](WorkLinks(workItems: [key: closed, other: task(9002, "New", under: 9102, changed: 1_000)], mapParents: [key: closed]))
        try await until("the read at the change") { workLinks.linkedWorkItem(other) != nil }
        #expect(workLinks.linkedWorkItem(key) == closed)
        #expect(dependencies.parents[key] == parent)
    }

    /// A work item read both with what stories want and for My Work's Map shows as its newer read, whichever it is: as one
    /// read for the Map since its read with stories failed, or read with stories since.
    @Test func aWorkItemReadBothWaysShowsAsItsNewerRead() async throws {
        let settings = AppSettings(defaults: MemoryDefaults())
        let store = PRStore(settings: settings, summarizer: .withoutModel, mode: .live)
        let sprint = SprintStore(settings: settings, mode: .live, client: store.client)
        let copilot = CopilotTasksStore(settings: settings, mode: .live, notifier: nil)
        let links = Links(defaults: MemoryDefaults(), isDemo: false)
        links.setOn(true)
        let workLinks = WorkLinksStore(
            links: links, stories: ItemStories(links: links), store: store, sprint: sprint, copilot: copilot, settings: settings
        )
        // An engine that reads nothing, and whose own reads don't reach the store: the test tells what it read.
        let engines = Engines()
        workLinks.makeEngine = { onChange in
            engines.told.append(onChange)
            return LinkEngine(client: ADOClient(tokens: NoTokens())) { _ in }
        }
        workLinks.start()
        defer { workLinks.stop() }
        try await until("Show Links reads") { engines.told.count == 1 }
        let key = WorkItemKey(organization, 9001)
        func task(_ state: String, changed seconds: TimeInterval) -> WorkItem {
            WorkItem(
                id: 9001, organization: organization, project: "Storefront", type: "Task", title: "Check the coupon totals",
                state: state, category: WorkItem.Category(category: nil, state: state), changedAt: Date(timeIntervalSince1970: seconds)
            )
        }
        engines.told[0](WorkLinks(workItems: [key: task("Active", changed: 1_000)], mapParents: [key: task("Closed", changed: 2_000)]))
        try await until("the Map's read") { workLinks.linkedWorkItem(key)?.state == "Closed" }
        engines.told[0](WorkLinks(workItems: [key: task("New", changed: 3_000)], mapParents: [key: task("Closed", changed: 2_000)]))
        try await until("the read with stories") { workLinks.linkedWorkItem(key)?.state == "New" }
    }

    @Test func looksUpWhatsLinkedButNotListedWhateverIsDescribed() {
        let listed: Set<ItemRef> = [.pullRequest(organization: "contoso", number: 4091), .workItem(organization: "contoso", id: 5110)]
        let linked: Set<ItemRef> = listed.union([
            .pullRequest(organization: "Contoso", number: 4120), .workItem(organization: "contoso", id: 5160),
            .gitHubPullRequest(repository: "octo/shop", number: 12), session,
        ])
        let lookups = WorkLinksStore.lookups(linked, listed: listed)
        #expect(lookups.workItems == [WorkItemKey("contoso", 5160)])
        #expect(lookups.pullRequests == [PRKey("contoso", 4120)])
    }

    /// What each engine tells the store, for the tests to tell it.
    private final class Engines {
        var told: [LinkEngine.ChangeHandler] = []
    }

    private struct NoTokens: AccessTokenProvider {
        struct Unused: Error {}
        func token(tenant: String?) async throws -> AccessToken { throw Unused() }
        func invalidate(tenant: String?) async {}
    }
}

private struct Timeout: Error, CustomStringConvertible {
    let description: String
}

/// Lets the store take what it's told until `condition` holds.
@MainActor
private func until(_ what: String, _ condition: () -> Bool) async throws {
    let deadline = ContinuousClock.now.advanced(by: waitLimit)
    while !condition() {
        guard ContinuousClock.now < deadline else { throw Timeout(description: "Timed out waiting for \(what)") }
        try await Task.sleep(for: .milliseconds(2))
    }
}
