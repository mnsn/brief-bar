import AzureDevOpsCore
import BriefBarCore
import BriefBarUI
import CopilotTasks
import CryptoKit
import Foundation

/// Asks the model you chose (`AppSettings.chatLinkCheck`) whether each message that names pull requests only by their
/// pages' titles asks you to review one (`ReviewRequestCheck`), one message at a time, however many it names: Apple
/// Intelligence, on this Mac, or a model through Copilot, which gets that one message's text from the Copilot CLI, with no
/// tools at all, one premium request each. When Apple Intelligence can't run, the message isn't checked, and its pull
/// requests are listed: it never goes to Copilot instead. Each answer is kept in memory only, by a fingerprint of its
/// message rather than the message, so a message is asked about once, whatever the answer, until the model changes, chat
/// links go off or BriefBar quits.
@MainActor
final class ReviewRequestChecker {
    typealias Verdict = ReviewRequestCheck.Verdict

    /// Asked for once, as a check first goes to Copilot.
    private lazy var copilot = CopilotSummarizer()
    /// Why Apple Intelligence can't run on this Mac now, or nil; tests say.
    var onDeviceUnavailable: () -> OnDeviceModel.Unavailability? = { OnDeviceModel.unavailability }
    /// Asks Apple Intelligence; tests stand in for it.
    var askOnDevice: (_ prompt: String, _ instructions: String) async -> Result<String, OnDeviceModel.Failure> = {
        prompt, instructions in
        // A word, and room for punctuation or formatting around it.
        await OnDeviceModel.respond(to: prompt, instructions: instructions, maximumTokens: 16, temperature: 0, timeout: 45)
    }
    /// Asks a model through the Copilot CLI; tests stand in for it.
    var askCopilot: ((_ prompt: String, _ model: String) async -> Result<String, CopilotSummarizer.Failure>)?
    /// Told each answer as it comes, with the message it's about, by one of the pull requests it names.
    var checked: (@MainActor (PullRequestMention, Verdict) -> Void)?

    /// A message, by its notification, when it came and a fingerprint of what it says, as an app can put another message
    /// in its notification's place; and the model asked about it. One answer, for every pull request the message names,
    /// kept with this once the message has gone with its notification.
    private struct Asked: Hashable {
        var app: String
        var notificationKey: String
        var sentAt: Date
        var digest: SHA256.Digest
        var model: String

        init(_ mention: PullRequestMention, _ model: String) {
            app = mention.app
            notificationKey = mention.notificationKey
            sentAt = mention.sentAt
            // In either Unicode form, as Swift compares text.
            digest = SHA256.hash(data: Data(mention.text.precomposedStringWithCanonicalMapping.utf8))
            self.model = model
        }
    }

    private var verdicts: [Asked: Verdict] = [:]
    /// The messages still to ask about, in the order they came, each by one of the pull requests it names.
    private var waiting: [(mention: PullRequestMention, model: String)] = []
    /// The one being asked about, while it is.
    private var asking: (key: Asked, task: Task<Void, Never>)?

    /// What `model` answered about the message that names the pull request, or nil until it has: the same for each one
    /// the message names.
    func verdict(for mention: PullRequestMention, model: String) -> Verdict? {
        verdicts[Asked(mention, model)]
    }

    /// Asks `model` about each of these messages it hasn't answered about yet, once however many pull requests it names,
    /// after those already waiting, and says each answer (`checked`). They're all it's to ask about: one waiting that
    /// isn't among them any more isn't asked about, as its notification went, Notification Center can't be read now
    /// or its pull requests can't be listed now, while the one it's asking about is answered all the same.
    func check(_ mentions: [PullRequestMention], with model: String) {
        let given = Set(mentions.map { Asked($0, model) })
        waiting.removeAll { !given.contains(Asked($0.mention, $0.model)) }
        for mention in mentions {
            let key = Asked(mention, model)
            guard verdicts[key] == nil, asking?.key != key, !waiting.contains(where: { Asked($0.mention, $0.model) == key })
            else { continue }
            waiting.append((mention, model))
        }
        askNext()
    }

    /// Stops asking, and forgets every answer: the model changed, or chat links went off.
    func reset() {
        asking?.task.cancel()
        asking = nil
        waiting = []
        verdicts = [:]
    }

    private func askNext() {
        guard asking == nil, !waiting.isEmpty else { return }
        let (mention, model) = waiting.removeFirst()
        let key = Asked(mention, model)
        let task = Task { [weak self] in
            guard let verdict = await self?.ask(about: mention.text, with: model), !Task.isCancelled, let self else { return }
            self.asking = nil
            self.verdicts[key] = verdict
            self.checked?(mention, verdict)
            self.askNext()
        }
        asking = (key, task)
    }

    /// What `model` answers about the message: unclear when it says neither yes nor no, or can't answer, whatever the
    /// reason, so its pull requests are listed.
    private func ask(about text: String, with model: String) async -> Verdict {
        let answer: String?
        if model == StorySummaries.appleIntelligenceModel {
            if onDeviceUnavailable() != nil {
                answer = nil
            } else {
                answer = try? await askOnDevice(ReviewRequestCheck.prompt(for: text), ReviewRequestCheck.instructions).get()
            }
        } else {
            answer = try? await (askCopilot ?? askThroughCLI)(ReviewRequestCheck.copilotPrompt(for: text), model).get()
        }
        guard let answer else {
            Log.app.info("Couldn't check whether a message asks for a review: the pull request is listed")
            return .unclear
        }
        return ReviewRequestCheck.verdict(from: answer)
    }

    private func askThroughCLI(_ prompt: String, _ model: String) async -> Result<String, CopilotSummarizer.Failure> {
        await copilot.summarize(
            prompt, options: CopilotRunOptions(model: model, effort: "low"), name: CopilotSummarizer.reviewCheckSessionName
        )
    }
}
