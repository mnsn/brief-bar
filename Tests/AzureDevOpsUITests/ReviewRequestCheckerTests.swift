import AzureDevOpsCore
import BriefBarUI
import Foundation
import Testing
@testable import AzureDevOpsUI

/// Whether a message that names pull requests only by their pages' titles asks you to review one, as the model you chose
/// answers: one message at a time, each once however many it names, and unclear whenever it can't say, so its pull
/// requests are listed. Stand-ins answer for the models, about made-up messages.
@MainActor
@Suite struct ReviewRequestCheckerTests {
    private let appleIntelligence = StorySummaries.appleIntelligenceModel

    private func mention(_ number: Int, _ text: String) -> PullRequestMention {
        PullRequestMention(
            number: number, app: "com.tinyspeck.slackmacgap", sender: "Sam Rivera",
            sentAt: Date(timeIntervalSince1970: 1_790_000_000 + Double(number)), notificationKey: "n\(number)", text: text
        )
    }

    private func waitUntil(_ done: () -> Bool) async {
        let deadline = ContinuousClock.now.advanced(by: waitLimit)
        while !done(), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    /// Apple Intelligence gets each message with the check's instructions, one message at a time, in the order they came,
    /// and once: asked again, the checker answers from what it said, for that model only.
    @Test func asksAboutEachMessageOnceInTurn() async {
        let checker = ReviewRequestChecker()
        checker.onDeviceUnavailable = { nil }
        let merged = mention(1, "Sam Rivera: Pull request 1: Fix the retry loop is merged, thanks all")
        let review = mention(2, "Sam Rivera: could you look at this one? Pull request 2: Retry uploads with backoff")
        var asked: [String] = []
        var instructions: Set<String> = []
        var answering = 0
        var mostAtOnce = 0
        checker.askOnDevice = { prompt, told in
            asked.append(prompt)
            instructions.insert(told)
            answering += 1
            mostAtOnce = max(mostAtOnce, answering)
            // Long enough for another to start, if one could.
            try? await Task.sleep(for: .milliseconds(20))
            answering -= 1
            return .success(prompt == ReviewRequestCheck.prompt(for: merged.text) ? "No" : "**Yes**")
        }
        var told: [(number: Int, verdict: ReviewRequestCheck.Verdict)] = []
        checker.checked = { mention, verdict in told.append((mention.number, verdict)) }

        checker.check([merged, review], with: appleIntelligence)
        checker.check([review], with: appleIntelligence)
        await waitUntil { told.count == 2 }
        #expect(told.map(\.number) == [1, 2])
        #expect(told.map(\.verdict) == [.doesNotAsk, .asks])
        #expect(asked == [ReviewRequestCheck.prompt(for: merged.text), ReviewRequestCheck.prompt(for: review.text)])
        #expect(instructions == [ReviewRequestCheck.instructions])
        #expect(mostAtOnce == 1)
        #expect(checker.verdict(for: merged, model: appleIntelligence) == .doesNotAsk)

        checker.check([merged, review], with: appleIntelligence)
        #expect(asked.count == 2)
        #expect(checker.verdict(for: review, model: "claude-haiku-4.5") == nil)
    }

    /// A message that names two pull requests is asked about once, and its answer is for both; one an app puts in its
    /// notification's place, saying something else, is asked about again.
    @Test func asksOnceForEachMessageWhateverItNames() async {
        let checker = ReviewRequestChecker()
        checker.onDeviceUnavailable = { nil }
        let both = "Sam Rivera: could you review these? Pull request 7: Retry uploads, Pull request 8: Fix the flaky test"
        let first = mention(7, both)
        var second = first
        second.number = 8
        var asked: [String] = []
        checker.askOnDevice = { prompt, _ in
            asked.append(prompt)
            return .success(prompt == ReviewRequestCheck.prompt(for: both) ? "Yes" : "No")
        }
        var told = 0
        checker.checked = { _, _ in told += 1 }

        checker.check([first, second], with: appleIntelligence)
        await waitUntil { told == 1 }
        #expect(checker.verdict(for: first, model: appleIntelligence) == .asks)
        #expect(checker.verdict(for: second, model: appleIntelligence) == .asks)

        var replaced = first
        replaced.text = "Sam Rivera: Pull request 7: Retry uploads with backoff is merged, thanks"
        checker.check([replaced], with: appleIntelligence)
        await waitUntil { told == 2 }
        #expect(checker.verdict(for: replaced, model: appleIntelligence) == .doesNotAsk)
        #expect(asked == [both, replaced.text].map(ReviewRequestCheck.prompt(for:)))
    }

    /// Once a message's notification has gone, its answer is kept by a fingerprint of the message, in either Unicode form,
    /// as Swift compares text: never the message.
    @Test func keepsNoMessageOnceItsNotificationHasGone() async {
        let checker = ReviewRequestChecker()
        checker.onDeviceUnavailable = { nil }
        let message = mention(12, "Sam Rivera: could you review Pull request 12: Retry the caf\u{E9}'s uploads with backoff")
        checker.askOnDevice = { _, _ in .success("Yes") }
        var told = 0
        checker.checked = { _, _ in told += 1 }

        checker.check([message], with: appleIntelligence)
        await waitUntil { told == 1 }
        checker.check([], with: appleIntelligence)
        #expect(checker.verdict(for: message, model: appleIntelligence) == .asks)
        var decomposed = message
        decomposed.text = message.text.decomposedStringWithCanonicalMapping
        #expect(checker.verdict(for: decomposed, model: appleIntelligence) == .asks)
        #expect(!texts(in: checker).contains { $0.contains(message.text) })
    }

    /// Every string the value holds, however deep.
    private func texts(in value: Any, depth: Int = 0) -> [String] {
        if let text = value as? String { return [text] }
        guard depth < 10 else { return [] }
        return Mirror(reflecting: value).children.flatMap { texts(in: $0.value, depth: depth + 1) }
    }

    /// A message waiting its turn that isn't among those to check any more, as its notification went, isn't asked about;
    /// the one being asked about is answered all the same.
    @Test func aMessageNoLongerGivenIsntAskedAbout() async {
        let checker = ReviewRequestChecker()
        checker.onDeviceUnavailable = { nil }
        let first = mention(9, "Sam Rivera: could you review Pull request 9: Retry uploads with backoff")
        let second = mention(10, "Sam Rivera: Pull request 10: Fix the flaky test")
        let third = mention(11, "Sam Rivera: Pull request 11: Speed up the build")
        var asked: [String] = []
        var answers: [CheckedContinuation<Result<String, OnDeviceModel.Failure>, Never>] = []
        checker.askOnDevice = { prompt, _ in
            asked.append(prompt)
            return await withCheckedContinuation { answers.append($0) }
        }
        var told: [Int] = []
        checker.checked = { mention, _ in told.append(mention.number) }

        checker.check([first, second, third], with: appleIntelligence)
        await waitUntil { answers.count == 1 }
        checker.check([first, third], with: appleIntelligence)
        answers[0].resume(returning: .success("Yes"))
        await waitUntil { answers.count == 2 }
        answers[1].resume(returning: .success("No"))
        await waitUntil { told.count == 2 }
        #expect(told == [9, 11])
        #expect(asked == [first, third].map { ReviewRequestCheck.prompt(for: $0.text) })
    }

    /// Whatever keeps a model from answering, and an answer that's neither yes nor no, leave it unclear, so the pull
    /// request is listed. Apple Intelligence that can't run isn't asked, and the message never goes to Copilot instead.
    @Test func whatTheModelCantAnswerIsUnclear() async {
        let message = mention(3, "Sam Rivera: Pull request 3: Retry uploads with backoff")
        let another = mention(4, "Sam Rivera: Pull request 4: Fix the flaky test")
        var askedOnDevice = 0
        var askedCopilot: [(prompt: String, model: String)] = []

        let turnedOff = ReviewRequestChecker()
        turnedOff.onDeviceUnavailable = { .notEnabled }
        turnedOff.askOnDevice = { _, _ in
            askedOnDevice += 1
            return .success("Yes")
        }
        turnedOff.askCopilot = { prompt, model in
            askedCopilot.append((prompt, model))
            return .success("Yes")
        }
        turnedOff.check([message], with: appleIntelligence)
        await waitUntil { turnedOff.verdict(for: message, model: appleIntelligence) != nil }
        #expect(turnedOff.verdict(for: message, model: appleIntelligence) == .unclear)
        #expect(askedOnDevice == 0)
        #expect(askedCopilot.isEmpty)

        let busy = ReviewRequestChecker()
        busy.onDeviceUnavailable = { nil }
        busy.askOnDevice = { _, _ in .failure(.busy) }
        busy.check([message], with: appleIntelligence)
        await waitUntil { busy.verdict(for: message, model: appleIntelligence) != nil }
        #expect(busy.verdict(for: message, model: appleIntelligence) == .unclear)

        let unsure = ReviewRequestChecker()
        unsure.askCopilot = { prompt, model in
            askedCopilot.append((prompt, model))
            return prompt == ReviewRequestCheck.copilotPrompt(for: message.text) ? .success("It might be.") : .failure(.outOfRequests("You've used this month's premium requests."))
        }
        unsure.check([message, another], with: "claude-haiku-4.5")
        await waitUntil { unsure.verdict(for: another, model: "claude-haiku-4.5") != nil }
        #expect(unsure.verdict(for: message, model: "claude-haiku-4.5") == .unclear)
        #expect(unsure.verdict(for: another, model: "claude-haiku-4.5") == .unclear)
        #expect(askedCopilot.map(\.prompt) == [message, another].map { ReviewRequestCheck.copilotPrompt(for: $0.text) })
        #expect(askedCopilot.map(\.model) == ["claude-haiku-4.5", "claude-haiku-4.5"])
    }

    /// Reset, it stops asking: an answer that comes after says nothing, the messages waiting aren't asked about, and each
    /// is asked about again when it's checked again.
    @Test func resetForgetsWhatItWasAsking() async {
        let checker = ReviewRequestChecker()
        checker.onDeviceUnavailable = { nil }
        let first = mention(5, "Sam Rivera: could you review Pull request 5: Retry uploads with backoff")
        let second = mention(6, "Sam Rivera: Pull request 6: Fix the flaky test")
        var asked: [String] = []
        var answers: [CheckedContinuation<Result<String, OnDeviceModel.Failure>, Never>] = []
        checker.askOnDevice = { prompt, _ in
            asked.append(prompt)
            return await withCheckedContinuation { answers.append($0) }
        }
        var told = 0
        checker.checked = { _, _ in told += 1 }

        checker.check([first, second], with: appleIntelligence)
        await waitUntil { answers.count == 1 }
        checker.reset()
        answers[0].resume(returning: .success("Yes"))
        // Time for the answer to arrive, if it would.
        try? await Task.sleep(for: .milliseconds(300))
        #expect(told == 0)
        #expect(checker.verdict(for: first, model: appleIntelligence) == nil)
        #expect(asked == [ReviewRequestCheck.prompt(for: first.text)])

        checker.check([first], with: appleIntelligence)
        await waitUntil { answers.count == 2 }
        answers[1].resume(returning: .success("No"))
        await waitUntil { told == 1 }
        #expect(checker.verdict(for: first, model: appleIntelligence) == .doesNotAsk)
        #expect(asked == [first, first].map { ReviewRequestCheck.prompt(for: $0.text) })
    }
}
