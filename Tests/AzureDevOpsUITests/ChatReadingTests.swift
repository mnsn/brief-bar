import AzureDevOpsCore
import BriefBarUI
import Foundation
import Synchronization
import Testing
@testable import AzureDevOpsUI

/// Only the app itself reads Notification Center for pull requests sent in chats: the store and the source read nothing
/// there unless given `ChatReading.notificationCenter()`, so `--render`, the demo and these tests can't, even with the
/// feature on. A stand-in replaces Notification Center here.
@MainActor
@Suite struct ChatReadingTests {
    /// Whether Notification Center may be read, as the stand-in's reads find it from then on.
    private final class Access: Sendable {
        private let granted = Mutex(true)
        var isGranted: Bool {
            get { granted.withLock { $0 } }
            set { granted.withLock { $0 = newValue } }
        }
    }

    /// Notification Center as a stand-in, holding one link Dana sent, any other links, and any pull requests messages name
    /// only by their titles, which notes how often it's watched.
    @MainActor
    private final class StandIn {
        private(set) var watched = 0
        let access = Access()
        let link = ChatLink(
            link: PullRequestLink(organization: "contoso", project: "Shop", repository: "web", number: 7),
            app: "com.microsoft.teams2", sender: "Dana Whitfield", sentAt: Date(), notificationKey: "n7",
            conversation: "19:dana-and-you@unq.gbl.spaces", messageID: "1792317000000"
        )
        let others: [ChatLink]
        let mentions: [PullRequestMention]

        init(linking others: [ChatLink] = [], mentions: [PullRequestMention] = []) {
            self.others = others
            self.mentions = mentions
        }

        var reading: ChatReading {
            let database = URL(fileURLWithPath: "/nonexistent/db")
            return ChatReading(database: database) { [self] onChange in
                watched += 1
                let links = [link] + others
                let mentions = mentions
                let access = access
                return ChatLinkMonitor(
                    database: database, deliverOn: .main,
                    scan: { _ in
                        guard access.isGranted else { return ChatLinkMonitor.Snapshot(access: .denied) }
                        return ChatLinkMonitor.Snapshot(access: .granted, links: links, mentions: mentions)
                    },
                    onChange: onChange
                )
            }
        }
    }

    /// A message that names a pull request only by its page's title, as Teams shows a link pasted with its title.
    private let titled = PullRequestMention(
        number: 31415926, app: "com.microsoft.teams2", sender: "Sam Rivera", sentAt: Date(), notificationKey: "n31",
        conversation: "19:sam-and-you@unq.gbl.spaces", messageID: "1792317060000",
        text: "Sam Rivera\ncould you look at this one when you have a minute? Pull request 31415926: Retry uploads with backoff"
    )

    private func settings(enabled: Bool, organizations: [String] = []) -> AppSettings {
        let defaults = MemoryDefaults()
        defaults.set(enabled, forKey: SettingsKey.chatLinksEnabled)
        let settings = AppSettings(defaults: defaults)
        if !organizations.isEmpty { settings.organizations = organizations }
        return settings
    }

    /// A store that reads the stand-in, and follows the settings as it does once started, without reading Azure DevOps.
    private func store(_ settings: AppSettings, reading standIn: StandIn) -> PRStore {
        let store = PRStore(settings: settings, summarizer: .withoutModel, chats: standIn.reading)
        store.reviewChecker.onDeviceUnavailable = { nil }
        store.observeSettings()
        return store
    }

    private func waitUntil(_ done: () -> Bool) async {
        let deadline = ContinuousClock.now.advanced(by: waitLimit)
        while !done(), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test func readsNothingUnlessTheAppGivesItNotificationCenter() async {
        // As `--render` makes it: for your own pull requests, with the feature on.
        let store = PRStore(settings: settings(enabled: true), summarizer: .withoutModel)
        store.updateChatMonitor()
        // A monitor would say what it found by now, if only that it may not read.
        try? await Task.sleep(for: .milliseconds(300))
        #expect(store.chatAccess == nil)
        // And the source asks for no Full Disk Access for it.
        let source = AzureDevOpsSource(services: AppServices(defaults: MemoryDefaults(), isDemo: false), summarizer: .withoutModel)
        #expect(source.chats.database == nil)
    }

    @Test func readsThroughWhatTheAppGivesIt() async {
        let standIn = StandIn()
        let settings = settings(enabled: true)
        let store = PRStore(settings: settings, summarizer: .withoutModel, chats: standIn.reading)
        store.updateChatMonitor()
        let deadline = ContinuousClock.now.advanced(by: waitLimit)
        while settings.chatLinks.links.isEmpty, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
        #expect(standIn.watched == 1)
        #expect(store.chatAccess == .granted)
        #expect(settings.chatLinks.links.map(\.sender) == ["Dana Whitfield"])

        // Turned off, it stops watching, and forgets.
        settings.chatLinksEnabled = false
        store.updateChatMonitor()
        #expect(settings.chatLinks.links.isEmpty)
        #expect(store.chatAccess == nil)
    }

    @Test func theDemoNeverReadsIt() {
        let standIn = StandIn()
        let store = PRStore(settings: settings(enabled: true), summarizer: .withoutModel, mode: .demo, chats: standIn.reading)
        store.updateChatMonitor()
        #expect(standIn.watched == 0)
    }

    /// A pull request a message names only by its title is listed, in the organization you watch, once the model you
    /// chose says the message asks you to review it; and goes when another model you choose says it doesn't. Dana's link
    /// stays throughout: links are never asked about.
    @Test func aTitleIsListedWhenTheModelSaysItsMessageAsksForAReview() async {
        let settings = settings(enabled: true, organizations: ["contoso"])
        let store = store(settings, reading: StandIn(mentions: [titled]))
        var asked: [String] = []
        store.reviewChecker.askOnDevice = { prompt, _ in
            asked.append(prompt)
            return .success("Yes")
        }
        var askedCopilot: [String] = []
        store.reviewChecker.askCopilot = { _, model in
            askedCopilot.append(model)
            return .success("No")
        }
        store.updateChatMonitor()
        await waitUntil { settings.chatLinks.links.count == 2 }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7), PRKey("contoso", 31415926)])
        #expect(settings.chatLinks.links.first { $0.link.number == 31415926 }?.sender == "Sam Rivera")
        #expect(asked == [ReviewRequestCheck.prompt(for: titled.text)])

        settings.chatLinkCheck = "claude-haiku-4.5"
        await waitUntil { settings.chatLinks.links.count == 1 }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7)])
        #expect(askedCopilot == ["claude-haiku-4.5"])
        #expect(asked.count == 1)
    }

    /// One the model says its message doesn't ask you to review is left out; with the check turned off, every title is
    /// listed, and nothing is asked.
    @Test func aTitleTheModelSaysIsntForReviewIsLeftOutUntilTheCheckIsOff() async {
        let settings = settings(enabled: true, organizations: ["contoso"])
        let store = store(settings, reading: StandIn(mentions: [titled]))
        var asked = 0
        store.reviewChecker.askOnDevice = { _, _ in
            asked += 1
            return .success("No.")
        }
        store.updateChatMonitor()
        await waitUntil { store.reviewChecker.verdict(for: titled, model: StorySummaries.appleIntelligenceModel) != nil }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7)])

        settings.chatLinkCheck = AppSettings.noChatLinkCheck
        await waitUntil { settings.chatLinks.links.count == 2 }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7), PRKey("contoso", 31415926)])
        #expect(asked == 1)
    }

    /// A title is in the organization you watch, when you watch only one: with two, it's neither listed nor asked about.
    /// Once listed, it moves with the organization you watch, without being asked about again.
    @Test func aTitleIsInTheOneOrganizationYouWatch() async {
        let settings = settings(enabled: true, organizations: ["contoso", "fabrikam"])
        let store = store(settings, reading: StandIn(mentions: [titled]))
        var asked = 0
        store.reviewChecker.askOnDevice = { _, _ in
            asked += 1
            return .success("Yes")
        }
        store.updateChatMonitor()
        await waitUntil { !settings.chatLinks.links.isEmpty }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7)])
        #expect(asked == 0)

        settings.organizations = ["fabrikam"]
        await waitUntil { settings.chatLinks.links.count == 2 }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7), PRKey("fabrikam", 31415926)])

        settings.organizations = ["contoso"]
        await waitUntil { settings.chatLinks.keys.contains(PRKey("contoso", 31415926)) }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7), PRKey("contoso", 31415926)])
        #expect(asked == 1)
    }

    /// Once you watch more than one organization, a title is in none of them: one listed goes, even once its notification
    /// has, and a message waiting its turn isn't asked about, while the one being asked about is answered all the same.
    @Test func aTitleIsInNoOrganizationOnceYouWatchMoreThanOne() async {
        let settings = settings(enabled: true, organizations: ["contoso"])
        let gone = PullRequestMention(
            number: 2718281, app: "com.microsoft.teams2", sender: "Sam Rivera", sentAt: Date(), notificationKey: "n27",
            text: ""
        )
        settings.addChatLinks([gone.link(in: "contoso")])
        let another = PullRequestMention(
            number: 16180339, app: "com.microsoft.teams2", sender: "Sam Rivera", sentAt: Date(), notificationKey: "n16",
            text: "Sam Rivera\nand this one, please: Pull request 16180339: Fix the flaky test"
        )
        let store = store(settings, reading: StandIn(mentions: [titled, another]))
        var answers: [CheckedContinuation<Result<String, OnDeviceModel.Failure>, Never>] = []
        store.reviewChecker.askOnDevice = { _, _ in await withCheckedContinuation { answers.append($0) } }
        store.updateChatMonitor()
        await waitUntil { answers.count == 1 && settings.chatLinks.links.count == 2 }
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7), PRKey("contoso", 2718281)])

        settings.organizations = ["contoso", "fabrikam"]
        await waitUntil { settings.chatLinks.links.count == 1 }
        answers[0].resume(returning: .success("Yes"))
        await waitUntil { store.reviewChecker.verdict(for: titled, model: StorySummaries.appleIntelligenceModel) != nil }
        // Time for the next to be asked about, if it would.
        try? await Task.sleep(for: .milliseconds(300))
        #expect(answers.count == 1)
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7)])
    }

    /// While Notification Center can't be read, nothing tells whether it still has their messages: none is asked about,
    /// not the next in turn nor any for another model you choose, while the one being asked about is answered all the
    /// same, and none is listed by its title. Once it can be read again, each it still has is asked about, and listed.
    @Test func noMessageIsAskedAboutWhileNotificationCenterCantBeRead() async {
        let settings = settings(enabled: true, organizations: ["contoso"])
        let another = PullRequestMention(
            number: 16180339, app: "com.microsoft.teams2", sender: "Sam Rivera", sentAt: Date(), notificationKey: "n16",
            text: "Sam Rivera\nand this one, please: Pull request 16180339: Fix the flaky test"
        )
        let standIn = StandIn(mentions: [titled, another])
        let store = store(settings, reading: standIn)
        var answers: [CheckedContinuation<Result<String, OnDeviceModel.Failure>, Never>] = []
        store.reviewChecker.askOnDevice = { _, _ in await withCheckedContinuation { answers.append($0) } }
        var askedCopilot = 0
        store.reviewChecker.askCopilot = { _, _ in
            askedCopilot += 1
            return .success("Yes")
        }
        store.updateChatMonitor()
        await waitUntil { answers.count == 1 && !settings.chatLinks.links.isEmpty }

        standIn.access.isGranted = false
        store.refreshChats()
        await waitUntil { store.chatAccess == .denied }
        answers[0].resume(returning: .success("Yes"))
        await waitUntil { store.reviewChecker.verdict(for: titled, model: StorySummaries.appleIntelligenceModel) != nil }
        // Time for the next to be asked about, if it would.
        try? await Task.sleep(for: .milliseconds(300))
        #expect(answers.count == 1)
        #expect(settings.chatLinks.keys == [PRKey("contoso", 7)])

        settings.chatLinkCheck = "claude-haiku-4.5"
        try? await Task.sleep(for: .milliseconds(300))
        #expect(askedCopilot == 0)

        standIn.access.isGranted = true
        store.refreshChats()
        await waitUntil { settings.chatLinks.links.count == 3 }
        let listed: Set = [PRKey("contoso", 7), PRKey("contoso", 31415926), PRKey("contoso", 16180339)]
        #expect(settings.chatLinks.keys == listed)
        #expect(askedCopilot == 2)
    }

    /// A pull request a notification linked stays that link once its app puts a message there that names it only by its
    /// title: the message isn't asked about, and the link is neither left out nor changed, whatever the check or the
    /// organizations you watch.
    @Test func aLinkStaysWhenItsNotificationNamesItByItsTitleInstead() async {
        let settings = settings(enabled: true, organizations: ["contoso"])
        let linked = ChatLink(
            link: PullRequestLink(organization: "contoso", project: "Shop", repository: "web", number: titled.number),
            app: titled.app, sender: titled.sender, sentAt: titled.sentAt.addingTimeInterval(-60),
            notificationKey: titled.notificationKey
        )
        settings.addChatLinks([linked])
        let store = store(settings, reading: StandIn(mentions: [titled]))
        var asked = 0
        store.reviewChecker.askOnDevice = { _, _ in
            asked += 1
            return .success("No")
        }
        store.updateChatMonitor()
        await waitUntil { settings.chatLinks.links.count == 2 }
        // Time for the message to be asked about, and for its answer to count, if they would.
        try? await Task.sleep(for: .milliseconds(300))
        #expect(settings.chatLinks.links.contains(linked))
        #expect(asked == 0)

        settings.chatLinkCheck = AppSettings.noChatLinkCheck
        try? await Task.sleep(for: .milliseconds(300))
        #expect(settings.chatLinks.links.contains(linked))

        settings.organizations = ["contoso", "fabrikam"]
        try? await Task.sleep(for: .milliseconds(300))
        #expect(settings.chatLinks.links.contains(linked))
        #expect(asked == 0)
    }

    /// A pull request listed by its title becomes the link once its notification links it, even as what reads as the same
    /// message, so it stays once you watch more than one organization.
    @Test func aTitleBecomesTheLinkOnceItsNotificationLinksIt() async {
        let settings = settings(enabled: true, organizations: ["contoso"])
        settings.addChatLinks([titled.link(in: "contoso")])
        let linked = ChatLink(
            link: PullRequestLink(organization: "contoso", project: "Shop", repository: "web", number: titled.number),
            app: titled.app, sender: titled.sender, sentAt: titled.sentAt, notificationKey: titled.notificationKey,
            conversation: titled.conversation, messageID: titled.messageID
        )
        let store = store(settings, reading: StandIn(linking: [linked]))
        store.updateChatMonitor()
        await waitUntil { settings.chatLinks.links.contains(linked) }
        #expect(settings.chatLinks.links.contains(linked))
        #expect(!settings.chatLinks.links.contains { $0.link.isByTitle })

        settings.organizations = ["contoso", "fabrikam"]
        try? await Task.sleep(for: .milliseconds(300))
        #expect(settings.chatLinks.links.contains(linked))
    }
}
