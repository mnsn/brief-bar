import Foundation
import Testing
@testable import AzureDevOpsCore
import BriefBarCore

@Suite struct DetailsTests {
    private func check(_ json: [String: Any]) throws -> Check? {
        Check(try Fixture.decode(ADOPolicyEvaluation.self, json))
    }

    @Test func buildPolicies() throws {
        func build(_ status: String, context: [String: Any]? = ["buildId": 1, "isExpired": false]) throws -> Check.State? {
            try check(Fixture.evaluation("Build", status: status, settings: ["displayName": "CI"], context: context))?.state
        }
        #expect(try build("approved") == .passed)
        #expect(try build("rejected") == .failed)
        #expect(try build("broken") == .failed)
        #expect(try build("running") == .running)
        #expect(try build("queued") == .queued)
        #expect(try build("queued", context: ["buildId": 1, "isExpired": true]) == .expired)
        #expect(try build("rejected", context: ["buildId": 1, "isExpired": true]) == .expired)
        // How an expired one stood: one that failed is still to fix, not only to queue again.
        func expiredFrom(_ status: String) throws -> Check.State? {
            try check(Fixture.evaluation("Build", status: status, settings: ["displayName": "CI"], context: ["buildId": 1, "isExpired": true]))?
                .expiredFrom
        }
        #expect(try expiredFrom("rejected") == .failed)
        #expect(try expiredFrom("broken") == .failed)
        #expect(try expiredFrom("queued") == nil)
        #expect(try check(Fixture.evaluation("Build", status: "rejected", settings: ["displayName": "CI"], context: ["buildId": 1]))?.expiredFrom == nil)
        #expect(try build("queued", context: nil) == .notRun)
        #expect(try build("notApplicable") == .notApplicable)

        let named = try #require(try check(Fixture.evaluation("Build", status: "approved", context: ["buildDefinitionName": "web-ci"])))
        #expect(named.name == "web-ci")
        #expect(named.kind == .build)
        let unnamed = try #require(try check(Fixture.evaluation("Build", status: "approved")))
        #expect(unnamed.name == "Build")
        #expect(unnamed.definitionId == nil)
        // The pipeline it runs, as its settings say, else as its run does: each of its runs shares it.
        let pipeline = try #require(try check(Fixture.evaluation("Build", status: "rejected", settings: ["buildDefinitionId": 31],
                                                                 context: ["buildId": 204_417, "buildDefinitionId": 99])))
        #expect(pipeline.definitionId == 31)
        #expect(pipeline.buildId == 204_417)
        let fromItsRun = try #require(try check(Fixture.evaluation("Build", status: "rejected", context: ["buildId": 1, "buildDefinitionId": 32])))
        #expect(fromItsRun.definitionId == 32)
        // The policy it reports, which tells apart two that run one pipeline.
        let policy = try #require(try check(Fixture.evaluation("Build", status: "approved", context: ["buildId": 7], policy: 15)))
        #expect(policy.policyId == 15)
        #expect(fromItsRun.policyId == nil)
        let status = try #require(try check(Fixture.evaluation("Status", status: "rejected", settings: ["buildDefinitionId": 31])))
        #expect(status.definitionId == nil)
    }

    @Test func statusPolicies() throws {
        let failed = try #require(try check(Fixture.evaluation("Status", status: "rejected",
                                                               settings: ["statusGenre": "security", "statusName": "scan"])))
        #expect(failed.kind == .status)
        #expect(failed.state == .failed)
        #expect(failed.name == "security/scan")
        let named = try #require(try check(Fixture.evaluation("Status", status: "queued", settings: ["defaultDisplayName": "License check"])))
        #expect(named.name == "License check")
        #expect(named.state == .pending)
    }

    /// Requirements that aren't met yet are reported as "rejected": they're pending, not failures.
    @Test func requirementPolicies() throws {
        let cases: [(String, Check.Kind)] = [
            ("Minimum number of reviewers", .reviewers), ("Required reviewers", .reviewers), ("Proof Of Presence", .reviewers),
            ("Work item linking", .requirement), ("Comment requirements", .requirement), ("Something new", .requirement),
            ("Require a merge strategy", .completion),
        ]
        for (type, kind) in cases {
            let pending = try #require(try check(Fixture.evaluation(type, status: "rejected")))
            #expect(pending.kind == kind)
            #expect(pending.state == .pending)
            #expect(try check(Fixture.evaluation(type, status: "approved"))?.state == .passed)
        }
        let minimum = try check(Fixture.evaluation("Minimum number of reviewers", status: "queued", blocking: false,
                                                   settings: ["minimumApproverCount": 2]))
        #expect(minimum?.minimumApprovers == 2)
        #expect(minimum?.isBlocking == false)
        // Disabled policies are left out.
        #expect(try check(Fixture.evaluation("Build", status: "rejected", enabled: false)) == nil)
    }

    /// Whom a required-reviewers policy requires, by identity ID, lowercased as reviewers' are; nothing when it doesn't say,
    /// says it some other way, or isn't about reviewers.
    @Test func requiredReviewerPoliciesSayWhomTheyRequire() throws {
        let id = "6B3C1F2A-0000-4000-8000-000000000001"
        let required = try check(Fixture.evaluation("Required reviewers", status: "rejected",
                                                    settings: ["requiredReviewerIds": [id], "minimumApproverCount": 1]))
        #expect(required?.reviewerIds == [id.lowercased()])
        #expect(required?.minimumApprovers == 1)
        #expect(try check(Fixture.evaluation("Required reviewers", status: "rejected"))?.reviewerIds == [])
        #expect(try check(Fixture.evaluation("Required reviewers", status: "rejected", settings: ["requiredReviewerIds": "odd"]))?.reviewerIds == [])
        #expect(try check(Fixture.evaluation("Build", status: "approved", settings: ["requiredReviewerIds": [id]]))?.reviewerIds == [])
    }

    @Test func separatesConversationsFromActivity() throws {
        let pr = makePR(reviewers: [Reviewer(person: People.sam, vote: .approved)])
        let threads = try Fixture.decode(ADOList<ADOThread>.self, Fixture.list([
            Fixture.thread(1, comments: [
                Fixture.comment(1, People.sam, "Please **rename** `x`", at: t(-3 * hour)),
                Fixture.comment(2, People.me, "Done", at: t(-2 * hour)),
                Fixture.comment(3, People.sam, "Deleted", at: t(-90 * minute), deleted: true),
                Fixture.comment(4, People.sam, "Status changed", at: t(-80 * minute), type: "system"),
            ], status: "fixed", published: t(-3 * hour), filePath: "/src/Cart/Total.cs"),
            Fixture.activity(2, "VoteUpdate", at: t(-hour), by: People.sam, properties: ["CodeReviewVoteResult": "10"]),
            Fixture.activity(3, "RefUpdate", at: t(-30 * minute), by: People.me, properties: ["CodeReviewRefNewCommitsCount": "2"]),
            Fixture.activity(4, "ReviewersUpdate", at: t(-4 * hour), by: People.me,
                             properties: ["CodeReviewReviewersUpdatedAddedIdentity": "2"],
                             identities: ["2": Fixture.identity(People.priya)]),
            Fixture.activity(5, "ResetMultipleVotes", at: t(-20 * minute), by: People.me),
            Fixture.thread(6, comments: [Fixture.comment(1, People.sam, "Only deleted", at: t(-hour), deleted: true)], published: t(-hour)),
        ]))
        let details = PRDetails(fetchedAt: t(0), pullRequest: pr, evaluations: [], threads: threads.value)

        #expect(details.threads.count == 1)
        let thread = try #require(details.threads.first)
        #expect(thread.comments.map(\.text) == ["Please rename x", "Done"])
        #expect(thread.fileName == "Total.cs")
        #expect(thread.line == 12)
        #expect(thread.isResolved)
        #expect(thread.comments.first?.author.name == "Sam Rivera")

        #expect(details.activity.map(\.kind) == [.reviewersChanged, .vote, .push, .votesReset])
        #expect(details.activity[0].added == [People.priya.id])
        #expect(details.activity[1].vote == .approved)
        #expect(details.activity[1].actor == People.sam)
        #expect(details.activity[2].commitCount == 2)
        #expect(details.lastActivity == t(-20 * minute))
        #expect(details.fingerprint == pr.fingerprint)
    }

    @Test func recognizesServiceIdentities() {
        #expect(Person(ADOIdentity(id: "1", displayName: "Shop Build Service (contoso)", uniqueName: "Build\\1234")).isBot)
        #expect(Person(ADOIdentity(id: "1", displayName: "Release Bot", uniqueName: nil)).isBot)
        #expect(Person(ADOIdentity(id: "1", displayName: "Team", uniqueName: "[Shop]\\Team", isContainer: true)).isBot)
        #expect(!Person(ADOIdentity(id: "1", displayName: "Sam Rivera", uniqueName: "sam@contoso.com")).isBot)
        #expect(!Person(ADOIdentity(id: "1", displayName: "Sam Rivera", uniqueName: nil)).isBot)
    }

    @Test(arguments: [
        ("Sam Rivera", "Sam"), ("Rivera, Sam", "Sam"), ("Sam", "Sam"), ("  ", ""),
    ])
    func firstNames(_ name: String, _ expected: String) {
        #expect(Person(id: "1", name: name).firstName == expected)
    }

    @Test func plainCommentText() {
        let names = [People.me.id: "Robin Diaz"]
        let mention = "@<\(People.me.id.uppercased())> can you **check** [the docs](https://example.com)?"
        #expect(CommentText.plain(mention, names: names) == "@Robin Diaz can you check the docs?")
        #expect(CommentText.mentionedIds(mention) == [People.me.id])
        #expect(CommentText.plain("@<\(People.sam.id)> hi", names: [:]) == "@someone hi")
        #expect(CommentText.plain("<div>Use&nbsp;<b>Task</b> &amp; await</div>", names: [:]) == "Use Task & await")
        #expect(CommentText.plain("Try:\n```csharp\nvar x = 1;\n```\nthanks", names: [:]) == "Try: var x = 1; thanks")
        let long = String(repeating: "word ", count: 200)
        let short = CommentText.plain(long, names: [:], limit: 50)
        #expect(short.count == 50)
        #expect(short.hasSuffix("…"))
    }

    @Test func fingerprintFollowsWhatTheListReports() {
        let base = makePR(reviewers: [Reviewer(person: People.sam, vote: .none)])
        var voted = base
        voted.reviewers[0].vote = .approved
        var pushed = base
        pushed.sourceCommit = "new"
        var conflicted = base
        conflicted.mergeStatus = "conflicts"
        let prints = [base, voted, pushed, conflicted].map(\.fingerprint)
        #expect(Set(prints).count == 4)
        #expect(base.fingerprint == makePR(reviewers: [Reviewer(person: People.sam, vote: .none)]).fingerprint)
    }
}

@Suite struct ClassifierTests {
    private let me = People.me
    private let cutoff = t(-3 * day)

    /// Seen up to `cutoff`; taken off Needs You up to `dismissed`, or else nothing since the earlier of `cutoff` and the
    /// first run's three days.
    private func classify(
        _ pr: PullRequest, role: PRRole = .author, details: PRDetails? = nil, cutoff: Date? = nil, dismissed: Date? = nil,
        now: Date = t(0), options: ClassifierOptions = ClassifierOptions()
    ) -> PRSnapshot? {
        PRClassifier.snapshot(
            for: PRRecord(pullRequest: pr, role: role, details: details, me: me.id), seenCutoff: cutoff ?? self.cutoff,
            dismissedCutoff: dismissed ?? min(cutoff ?? self.cutoff, self.cutoff), now: now, options: options
        )
    }

    private func passing(_ extra: [Check] = []) -> [Check] {
        [Check(name: "CI", kind: .build, state: .passed), Check(name: "Minimum number of reviewers", kind: .reviewers, state: .passed)] + extra
    }

    // MARK: Needs you

    @Test func aReplyToYourCommentNeedsYou() throws {
        let pr = makePR()
        let thread = ReviewThread(id: 5, comments: [
            comment(1, People.sam, "Why?", at: t(-5 * hour)),
            comment(2, me, "Because", at: t(-4 * hour)),
            comment(3, People.sam, "Makes sense, but cap it", at: t(-10 * minute)),
        ])
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: [thread])))
        #expect(snapshot.group == .needsYou)
        #expect(snapshot.reason == .replied)
        #expect(snapshot.headline == "Sam Rivera replied")
        #expect(snapshot.detail == "Makes sense, but cap it")
        #expect(snapshot.detailIsWritten)
        #expect(snapshot.since == t(-10 * minute))
        #expect(snapshot.url == pr.threadURL(5))
        #expect(snapshot.events.map(\.id) == ["c5.3"])
    }

    @Test func answeringItClearsIt() throws {
        let pr = makePR()
        let answered = ReviewThread(id: 5, comments: [
            comment(1, People.sam, "Cap it?", at: t(-hour)), comment(2, me, "Done", at: t(-30 * minute)),
        ])
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: [answered])))
        #expect(snapshot.group == .ready)
    }

    /// Opening a pull request sees what's there, but a comment that waits on you still needs you: it stays in Needs You,
    /// no longer new, until you reply, its thread is resolved, or you take the pull request off Needs You.
    @Test func seeingItKeepsWhatWaitsOnYou() throws {
        let pr = makePR()
        let unanswered = ReviewThread(id: 5, comments: [comment(1, People.sam, "Cap it?", at: t(-hour))])
        let details = makeDetails(for: pr, checks: passing(), threads: [unanswered])
        let new = try #require(classify(pr, details: details))
        #expect(new.group == .needsYou)
        #expect(new.hasNews)
        #expect(new.events.map(\.isNew) == [true])

        let seen = try #require(classify(pr, details: details, cutoff: t(-hour)))
        #expect(seen.group == .needsYou)
        #expect(!seen.hasNews)
        #expect(seen.reason == .commented)
        #expect(seen.headline == "Sam Rivera commented")
        #expect(seen.detail == "Cap it?")
        #expect(seen.since == t(-hour))
        #expect(seen.url == pr.threadURL(5))
        #expect(seen.events.map(\.id) == ["c5.1"])
        #expect(seen.events.map(\.isNew) == [false])

        // Resolved, it doesn't wait on you anymore.
        var resolved = unanswered
        resolved.status = "fixed"
        #expect(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: [resolved]), cutoff: t(-hour))?.group == .ready)
        // Nor once you've taken it off Needs You, which sees it too.
        let removed = try #require(classify(pr, details: details, cutoff: t(-2 * hour), dismissed: t(-hour)))
        #expect(removed.group == .ready)
        #expect(removed.events.isEmpty)

        // Until something comes after: that needs you, as new.
        let more = ReviewThread(id: 5, comments: unanswered.comments + [comment(2, People.sam, "Ping", at: t(-minute))])
        let again = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: [more]), cutoff: t(-hour),
                                          dismissed: t(-hour)))
        #expect(again.group == .needsYou)
        #expect(again.hasNews)
        #expect(again.headline == "Sam Rivera commented")
        #expect(again.events.map(\.id) == ["c5.2"])
    }

    /// The report that started it: a review you approved goes back to Idle once you've seen it, and so does your draft.
    /// Not while a comment there waits on you.
    @Test func aCommentThatWaitsOnYouKeepsAPullRequestOutOfIdle() throws {
        let review = makePR(author: People.sam, reviewers: [Reviewer(person: me, vote: .approved)])
        let reply = ReviewThread(id: 7, comments: [
            comment(1, me, "Should this retry?", at: t(-day)), comment(2, People.sam, "It does, see line 40", at: t(-hour)),
        ])
        let details = makeDetails(for: review, threads: [reply])
        let seen = try #require(classify(review, role: .reviewer, details: details, cutoff: t(-30 * minute)))
        #expect(seen.group == .needsYou)
        #expect(seen.reason == .replied)
        #expect(seen.headline == "Sam Rivera replied")
        #expect(!seen.hasNews)
        // Once it's resolved, or taken off Needs You, it's idle as before.
        var resolved = reply
        resolved.status = "closed"
        #expect(classify(review, role: .reviewer, details: makeDetails(for: review, threads: [resolved]), cutoff: t(-30 * minute))?.reason
            == .youApproved)
        #expect(classify(review, role: .reviewer, details: details, cutoff: t(-30 * minute), dismissed: t(-30 * minute))?.reason == .youApproved)

        let draft = makePR(draft: true)
        let question = ReviewThread(id: 8, comments: [comment(1, People.priya, "Is this ready for a look?", at: t(-hour))])
        let drafted = makeDetails(for: draft, threads: [question])
        #expect(classify(draft, details: drafted, cutoff: t(-30 * minute))?.group == .needsYou)
        #expect(classify(draft, details: drafted, cutoff: t(-30 * minute), dismissed: t(-30 * minute))?.reason == .draft)
    }

    /// What's new says why it's in Needs You, ahead of what you've seen, and only it is "new".
    @Test func whatsNewComesBeforeWhatYouveSeen() throws {
        let pr = makePR()
        let threads = [
            ReviewThread(id: 1, comments: [comment(1, People.priya, "@Robin Diaz why?", at: t(-2 * hour), mentions: [me])]),
            ReviewThread(id: 2, comments: [comment(1, People.sam, "Nit: typo", at: t(-minute))]),
        ]
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: threads), cutoff: t(-hour)))
        #expect(snapshot.group == .needsYou)
        #expect(snapshot.hasNews)
        // A mention would come first, but the one here you've seen: what's new names it.
        #expect(snapshot.reason == .commented)
        #expect(snapshot.headline == "Sam Rivera commented")
        #expect(snapshot.url == pr.threadURL(2))
        #expect(snapshot.events.map(\.isNew) == [true, false])

        // Several you've seen aren't "new".
        let seen = [
            ReviewThread(id: 1, comments: [comment(1, People.sam, "Nit: typo", at: t(-2 * hour))]),
            ReviewThread(id: 2, comments: [comment(1, People.priya, "Add a test?", at: t(-hour))]),
        ]
        let both = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: seen)))
        #expect(both.headline == "2 new comments")
        #expect(try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: seen), cutoff: t(-hour))).headline
            == "2 comments")
    }

    /// A comment in a resolved thread is news, but doesn't wait on you once you've seen it.
    @Test func aResolvedThreadIsOnlyNews() throws {
        let pr = makePR()
        let thread = ReviewThread(id: 3, status: "fixed", comments: [comment(1, People.sam, "Fixed it for you", at: t(-hour))])
        let details = makeDetails(for: pr, checks: passing(), threads: [thread])
        #expect(classify(pr, details: details)?.group == .needsYou)
        #expect(classify(pr, details: details, cutoff: t(-hour))?.group == .ready)
    }

    /// What you've seen waits on you while the pull request is active; once nothing has happened on it for a while, it's
    /// idle. Something new still needs you.
    @Test func whatYouveSeenGoesIdleWithThePullRequest() throws {
        let old = makePR(created: t(-40 * day))
        let thread = ReviewThread(id: 1, comments: [comment(1, People.sam, "Still needed?", at: t(-20 * day))])
        let details = makeDetails(for: old, threads: [thread])
        let quiet = try #require(classify(old, details: details, cutoff: t(-19 * day), dismissed: t(-30 * day)))
        #expect(quiet.group == .idle)
        #expect(quiet.reason == .inactive)
        #expect(quiet.events.isEmpty)
        let never = ClassifierOptions(inactiveAfter: nil)
        #expect(classify(old, details: details, cutoff: t(-19 * day), dismissed: t(-30 * day), options: never)?.group == .needsYou)
        #expect(classify(old, details: details, cutoff: t(-30 * day))?.group == .needsYou)
    }

    /// Seen again after you took it off Needs You: what you took off stays off.
    @Test func takingItOffNeedsYouSeesItToo() throws {
        let pr = makePR()
        let thread = ReviewThread(id: 5, comments: [comment(1, People.sam, "Cap it?", at: t(-90 * minute))])
        let details = makeDetails(for: pr, checks: passing(), threads: [thread])
        // Taken off later than the time it was seen: it counts as seen up to then.
        #expect(classify(pr, details: details, cutoff: t(-2 * hour), dismissed: t(-hour))?.group == .ready)
    }

    @Test func whatYouveSeenIsntAnnounced() throws {
        let pr = makePR()
        let thread = ReviewThread(id: 5, comments: [comment(1, People.sam, "Cap it?", at: t(-hour))])
        let details = makeDetails(for: pr, checks: passing(), threads: [thread])
        let new = try #require(classify(pr, details: details))
        let seen = try #require(classify(pr, details: details, cutoff: t(-hour)))
        #expect(NotificationPlanner.plan(previous: [], current: [new], notBefore: t(-day)).map(\.title) == ["Sam Rivera commented"])
        // Not when it's first listed already seen, nor when you've just seen it.
        #expect(NotificationPlanner.plan(previous: [], current: [seen], notBefore: t(-day)).isEmpty)
        #expect(NotificationPlanner.plan(previous: [new], current: [seen], notBefore: t(-day)).isEmpty)
    }

    @Test func newCommentsOnYourPullRequestNeedYou() throws {
        let pr = makePR()
        let threads = [
            ReviewThread(id: 1, comments: [comment(1, People.sam, "Nit: typo", at: t(-2 * hour))]),
            ReviewThread(id: 2, comments: [comment(1, People.priya, "Add a test?", at: t(-hour))]),
            ReviewThread(id: 3, comments: [comment(1, People.bot, "2 tests failed", at: t(-minute))]),
        ]
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), threads: threads)))
        #expect(snapshot.reason == .commented)
        #expect(snapshot.headline == "2 new comments")
        #expect(snapshot.detail == "Add a test?")
        // The bot's comment isn't counted.
        #expect(snapshot.events.count == 2)
        #expect(snapshot.since == t(-hour))
    }

    @Test func mentionsComeFirst() throws {
        let pr = makePR(author: People.sam)
        let threads = [
            ReviewThread(id: 1, comments: [comment(1, me, "Question", at: t(-3 * hour)), comment(2, People.sam, "Answer", at: t(-minute))]),
            ReviewThread(id: 2, comments: [comment(1, People.priya, "@Robin Diaz thoughts?", at: t(-hour), mentions: [me])]),
            // Comments between others don't concern you as a reviewer.
            ReviewThread(id: 3, comments: [comment(1, People.priya, "Hmm", at: t(-minute))]),
        ]
        let snapshot = try #require(classify(pr, role: .reviewer, details: makeDetails(for: pr, threads: threads)))
        #expect(snapshot.reason == .mentioned)
        #expect(snapshot.headline == "Priya Shah mentioned you")
        #expect(snapshot.url == pr.threadURL(2))
        #expect(Set(snapshot.events.map(\.kind)) == [.mention, .reply])
    }

    @Test func reviewRequests() throws {
        let pr = makePR(author: People.sam, created: t(-2 * day), reviewers: [Reviewer(person: me, vote: .none, isRequired: true)])
        let added = Activity(threadId: 9, kind: .reviewersChanged, at: t(-hour), actor: People.sam, added: [me.id])
        let fresh = try #require(classify(pr, role: .reviewer, details: makeDetails(for: pr, activity: [added])))
        #expect(fresh.group == .needsYou)
        #expect(fresh.reason == .reviewRequested)
        #expect(fresh.detail == "Required reviewer")
        #expect(!fresh.detailIsWritten)
        #expect(fresh.since == t(-hour))

        // Once seen, it waits in To Review.
        let seen = try #require(classify(pr, role: .reviewer, details: makeDetails(for: pr, activity: [added]), cutoff: t(0)))
        #expect(seen.group == .toReview)
        #expect(seen.headline == "Required review")
        #expect(seen.detail == "By Sam Rivera")

        // Without a record of when you were added, the creation date counts: older than the cutoff here.
        let old = makePR(author: People.sam, created: t(-5 * day), reviewers: [Reviewer(person: me, vote: .none)])
        #expect(classify(old, role: .reviewer, details: makeDetails(for: old, lastActivity: t(-day)))?.group == .toReview)

        // A draft becoming ready for review asks again.
        let published = Activity(threadId: 10, kind: .draftChanged, at: t(-2 * hour), actor: People.sam)
        #expect(classify(old, role: .reviewer, details: makeDetails(for: old, activity: [published]))?.reason == .reviewRequested)
    }

    @Test func newCommitsSinceYourVote() throws {
        let pr = makePR(author: People.sam, reviewers: [Reviewer(person: me, vote: .waitingForAuthor)])
        let voted = Activity(threadId: 1, kind: .vote, at: t(-day), actor: me, vote: .waitingForAuthor)
        let pushes = [
            Activity(threadId: 2, kind: .push, at: t(-2 * hour), actor: People.sam, commitCount: 2),
            Activity(threadId: 3, kind: .push, at: t(-hour), actor: People.sam, commitCount: 1),
        ]
        let snapshot = try #require(classify(pr, role: .reviewer, details: makeDetails(for: pr, activity: [voted] + pushes)))
        #expect(snapshot.reason == .newCommits)
        #expect(snapshot.headline == "3 new commits since your vote")
        #expect(snapshot.events.map(\.id) == ["p3"])

        // Seen since your vote, with nothing new: it waits for the author.
        let quiet = try #require(classify(pr, role: .reviewer, details: makeDetails(for: pr, activity: [voted]), cutoff: t(-day)))
        #expect(quiet.group == .waiting)
        #expect(quiet.reason == .waitingForAuthor)
        #expect(quiet.detail == "You asked Sam Rivera for changes")
    }

    @Test func votesThatWantChanges() throws {
        let pr = makePR(reviewers: [Reviewer(person: People.sam, vote: .waitingForAuthor), Reviewer(person: People.priya, vote: .rejected)])
        let votes = [
            Activity(threadId: 1, kind: .vote, at: t(-2 * hour), actor: People.sam, vote: .waitingForAuthor),
            Activity(threadId: 2, kind: .vote, at: t(-hour), actor: People.priya, vote: .rejected),
        ]
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), activity: votes)))
        #expect(snapshot.group == .needsYou)
        #expect(snapshot.reason == .rejected)
        #expect(snapshot.headline == "Priya Shah rejected it")
        #expect(snapshot.pendingEvents.count == 2)

        // Once you've pushed changes, it's their turn: it's answered until you've seen that, then it waits.
        let pushed = votes + [Activity(threadId: 3, kind: .push, at: t(-minute), actor: me, commitCount: 1)]
        let answered = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), activity: pushed)))
        #expect(answered.group == .answered)
        #expect(answered.headline == "You pushed 1 commit")
        #expect(answered.detail == "Priya Shah rejected it")
        let after = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), activity: pushed), cutoff: t(-minute)))
        #expect(after.group == .waiting)
        #expect(after.reason == .rejected)
        #expect(after.detail == "Sam Rivera, Priya Shah")

        // A vote that has since changed isn't news.
        var changed = pr
        changed.reviewers = [Reviewer(person: People.sam, vote: .approved), Reviewer(person: People.priya, vote: .approved)]
        let old = try #require(classify(changed, details: makeDetails(for: changed, checks: passing(), activity: votes)))
        #expect(old.group == .ready)
        #expect(old.events.isEmpty)
    }

    @Test func votesFromRemovedReviewersDontCount() throws {
        // Sam asked for changes and Priya approved, and then both were removed from the pull request.
        let pr = makePR(reviewers: [Reviewer(person: People.alex, vote: .none)])
        let votes = [
            Activity(threadId: 1, kind: .vote, at: t(-2 * hour), actor: People.sam, vote: .waitingForAuthor),
            Activity(threadId: 2, kind: .vote, at: t(-hour), actor: People.priya, vote: .approved),
        ]
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), activity: votes)))
        #expect(snapshot.group != .needsYou)
        #expect(snapshot.events.isEmpty)
    }

    @Test func approvalsAreNewsButDontNeedYou() throws {
        let pr = makePR(reviewers: [Reviewer(person: People.sam, vote: .approved)])
        let approval = Activity(threadId: 4, kind: .vote, at: t(-hour), actor: People.sam, vote: .approved)
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing(), activity: [approval])))
        #expect(snapshot.group == .ready)
        #expect(snapshot.events.map(\.kind) == [.approved])
        #expect(snapshot.pendingEvents.isEmpty)
        #expect(snapshot.approvals == ["Sam Rivera"])
    }

    // MARK: Failing, ready and waiting

    @Test func failures() throws {
        let pr = makePR()
        func state(_ checks: [Check], merge: String = "succeeded") throws -> (PRGroup, PRReason, String, String?) {
            var copy = pr
            copy.mergeStatus = merge
            let snapshot = try #require(classify(copy, details: makeDetails(for: copy, checks: checks, lastActivity: t(-hour))))
            return (snapshot.group, snapshot.reason, snapshot.headline, snapshot.detail)
        }
        let failedBuild = Check(name: "web-ci", kind: .build, state: .failed, completedAt: t(-hour))
        #expect(try state([failedBuild]) == (.failing, .buildFailed, "Build failed", "web-ci"))
        #expect(try state([failedBuild], merge: "conflicts") == (.failing, .buildFailed, "Build failed", "web-ci · merge conflicts"))
        #expect(try state([failedBuild, Check(name: "api-ci", kind: .build, state: .failed)]).2 == "2 builds failed")
        #expect(try state([Check(name: "scan", kind: .status, state: .failed)]) == (.failing, .checkFailed, "Check failed", "scan"))
        #expect(try state([], merge: "conflicts") == (.failing, .conflicts, "Merge conflicts", "fix-total into main"))
        #expect(try state([], merge: "failure") == (.failing, .mergeFailed, "Merge failed", "Azure DevOps couldn't merge fix-total into main"))
        #expect(try state([Check(name: "web-ci", kind: .build, state: .expired)]) == (.failing, .buildExpired, "Build expired", "web-ci · queue it again"))
        // An optional build doesn't count.
        let optional = Check(name: "perf", kind: .build, state: .failed, isBlocking: false)
        #expect(try state(passing([optional])).0 == .ready)
    }

    @Test func aFailedBuildSaysWhereItFailedOnceThatsKnown() throws {
        let pr = makePR(reviewers: [Reviewer(person: People.sam, vote: .approved)])
        let failure = PipelineFailure(stage: "Test", step: "Run unit tests", message: "2 tests failed in CheckoutTests.")
        let failed = Check(name: "web-ci", kind: .build, state: .failed, completedAt: t(-hour), buildId: 41, failure: failure)
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: [failed], lastActivity: t(-hour))))
        #expect(snapshot.headline == "Build failed")
        #expect(snapshot.detail == "web-ci · Run unit tests: 2 tests failed in CheckoutTests.")
        #expect(snapshot.failure == failure)

        // Without an error, the step; another failed build or check is named as before.
        let quiet = Check(name: "web-ci", kind: .build, state: .failed, buildId: 41, failure: PipelineFailure(stage: nil, step: "Build", message: nil))
        let both = try #require(classify(pr, details: makeDetails(for: pr, checks: [
            quiet, Check(name: "api-ci", kind: .build, state: .failed), Check(name: "scan", kind: .status, state: .failed),
        ], lastActivity: t(-hour))))
        #expect(both.detail == "web-ci · Build failed, api-ci, scan")
        #expect(both.failure?.step == "Build")

        // A failing check that isn't a build says nothing about where.
        let check = try #require(classify(pr, details: makeDetails(for: pr, checks: [
            Check(name: "scan", kind: .status, state: .failed),
        ], lastActivity: t(-hour))))
        #expect(check.failure == nil)

        let brief = Brief.item(snapshot, reader: nil)
        #expect(brief.sentence == "“Fix the checkout total” failed at Run unit tests.")
    }

    @Test func readyToComplete() throws {
        let pr = makePR(reviewers: [Reviewer(person: People.sam, vote: .approved), Reviewer(person: People.priya, vote: .approvedWithSuggestions)])
        let mergeStrategy = Check(name: "Require a merge strategy", kind: .completion, state: .pending)
        let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: passing([mergeStrategy]), lastActivity: t(-hour))))
        #expect(snapshot.group == .ready)
        #expect(snapshot.reason == .readyToComplete)
        #expect(snapshot.detail == "Approved by Sam Rivera, Priya Shah")
        #expect(snapshot.checkState == .passed)

        var auto = pr
        auto.autoComplete = true
        #expect(classify(auto, details: makeDetails(for: auto, checks: passing(), lastActivity: t(-hour)))?.headline == "Completing automatically")

        // Without any reviewer policy, an approval is what makes it ready.
        let noPolicy = makePR()
        let build = [Check(name: "CI", kind: .build, state: .passed)]
        #expect(classify(noPolicy, details: makeDetails(for: noPolicy, checks: build, lastActivity: t(-hour)))?.group == .waiting)
        var approved = noPolicy
        approved.reviewers = [Reviewer(person: People.sam, vote: .approved)]
        #expect(classify(approved, details: makeDetails(for: approved, checks: build, lastActivity: t(-hour)))?.group == .ready)
    }

    @Test func readyOnlyWithCurrentReadablePolicies() throws {
        let pr = makePR(reviewers: [Reviewer(person: People.sam, vote: .approved)])
        let details = makeDetails(for: pr, checks: passing(), lastActivity: t(-hour))
        let ready = try #require(classify(pr, details: details))
        #expect(ready.group == .ready)

        // A push since the details were read: their passing checks may not apply any more.
        var pushed = pr
        pushed.sourceCommit = "abd"
        let outdated = try #require(classify(pushed, details: details))
        #expect(outdated.group == .waiting)
        #expect(outdated.headline == "Waiting for reviewers")
        // And it isn't announced as ready.
        let before = try #require(classify(pushed, details: makeDetails(for: pushed, checks: [Check(name: "CI", kind: .build, state: .running)])))
        #expect(NotificationPlanner.plan(previous: [before], current: [outdated], notBefore: t(-day)).isEmpty)

        // A project whose policies you can't read: nobody can tell it's ready.
        let unreadable = try #require(classify(pr, details: makeDetails(for: pr, checksKnown: false, lastActivity: t(-hour))))
        #expect(unreadable.group == .waiting)
        #expect(unreadable.headline == "Can't read its policies")
        #expect(unreadable.detail == "Approved by Sam Rivera")
    }

    @Test func waiting() throws {
        let pr = makePR(reviewers: [Reviewer(person: People.sam, vote: .approved)])
        func describe(_ checks: [Check]) throws -> (PRReason, String, String?) {
            let snapshot = try #require(classify(pr, details: makeDetails(for: pr, checks: checks, lastActivity: t(-hour))))
            #expect(snapshot.group == .waiting)
            return (snapshot.reason, snapshot.headline, snapshot.detail)
        }
        let reviewers = Check(name: "Minimum number of reviewers", kind: .reviewers, state: .pending, minimumApprovers: 2)
        let running = Check(name: "web-ci", kind: .build, state: .running)
        #expect(try describe([reviewers, running]) == (.waitingForReviewers, "Waiting for reviewers", "1 of 2 approvals · build running"))
        #expect(try describe([running]).0 == .checksRunning)
        #expect(try describe([running]).1 == "Build running")
        #expect(try describe([Check(name: "license", kind: .status, state: .pending)]).1 == "Checks running")
        #expect(try describe([Check(name: "web-ci", kind: .build, state: .notRun)]) == (.requirementsPending, "Build hasn't run", "web-ci · queue it"))
        #expect(try describe([Check(name: "Work item linking", kind: .requirement, state: .pending)]).1 == "Link a work item")
        #expect(try describe([Check(name: "Comment requirements", kind: .requirement, state: .pending)]).1 == "Resolve comments")
        #expect(try describe([Check(name: "Proof Of Presence", kind: .reviewers, state: .pending)]).2 == "Approved by Sam Rivera")
    }

    @Test func withoutDetailsItWaits() throws {
        let snapshot = try #require(classify(makePR()))
        #expect(snapshot.group == .waiting)
        #expect(!snapshot.hasDetails)
        #expect(snapshot.checkState == nil)
        // Merge conflicts are in the list itself.
        #expect(classify(makePR(merge: "conflicts"))?.group == .failing)
    }

    // MARK: Done and idle

    @Test func completedPullRequestsStayInDoneForADay() throws {
        let completed = makePR(status: .completed, closed: t(-2 * hour))
        let snapshot = try #require(classify(completed))
        #expect(snapshot.group == .done)
        #expect(snapshot.reason == .completed)
        #expect(snapshot.detail == "Merged into main")
        #expect(snapshot.since == t(-2 * hour))
        #expect(classify(completed, now: t(22 * hour)) != nil)
        #expect(classify(completed, now: t(22 * hour + 1)) == nil)
        // Cleared or opened since.
        #expect(classify(completed, cutoff: t(-hour)) == nil)
        #expect(classify(makePR(status: .abandoned, closed: t(-hour)))?.reason == .abandoned)
    }

    @Test func idle() throws {
        let draft = makePR(draft: true)
        #expect(classify(draft, details: makeDetails(for: draft))?.reason == .draft)

        let old = makePR(created: t(-40 * day))
        let stale = makeDetails(for: old, checks: [Check(name: "CI", kind: .build, state: .failed)], lastActivity: t(-20 * day))
        let snapshot = try #require(classify(old, details: stale))
        #expect(snapshot.group == .idle)
        #expect(snapshot.headline == "No activity for 20 days")
        #expect(classify(old, details: stale, options: ClassifierOptions(inactiveAfter: nil))?.group == .failing)

        // New activity on an old pull request still needs you.
        let reply = ReviewThread(id: 1, comments: [comment(1, People.sam, "Ping", at: t(-hour))])
        #expect(classify(old, details: makeDetails(for: old, threads: [reply]))?.group == .needsYou)

        let approvedByMe = makePR(author: People.sam, reviewers: [Reviewer(person: me, vote: .approved), Reviewer(person: People.priya, vote: .approved)])
        let approved = try #require(classify(approvedByMe, role: .reviewer, details: makeDetails(for: approvedByMe, lastActivity: t(-hour))))
        #expect(approved.group == .idle)
        #expect(approved.reason == .youApproved)
        #expect(approved.detail == "Also approved by Priya Shah")
    }

    /// A review you declined leaves the list, as one you're not on: it's listed only while a mention or a reply there needs
    /// you, and in Answered until you've seen that you answered; never for new commits since a vote you cast before, nor
    /// for what you answered as its reviewer before you declined. One you watch stays, in Idle.
    @Test func aReviewYouDeclinedIsListedOnlyWhileSomethingThereNeedsYou() throws {
        let declined = makePR(author: People.sam, reviewers: [Reviewer(person: me, vote: .none, hasDeclined: true)])
        let quiet = makeDetails(for: declined, lastActivity: t(-hour))
        #expect(classify(declined, role: .reviewer, details: quiet) == nil)

        let mention = ReviewThread(id: 3, comments: [comment(1, People.sam, "@Robin Diaz can you check this?", at: t(-hour), mentions: [me])])
        #expect(classify(declined, role: .reviewer, details: makeDetails(for: declined, threads: [mention]))?.reason == .mentioned)
        let replied = ReviewThread(id: 3, comments: mention.comments + [comment(2, me, "Sure", at: t(-minute))])
        #expect(classify(declined, role: .reviewer, details: makeDetails(for: declined, threads: [replied]))?.group == .answered)
        #expect(classify(declined, role: .reviewer, details: makeDetails(for: declined, threads: [replied]), cutoff: t(0)) == nil)

        let voted = Activity(threadId: 1, kind: .vote, at: t(-30 * hour), actor: me, vote: .waitingForAuthor)
        let pushed = Activity(threadId: 2, kind: .push, at: t(-hour), actor: People.sam, commitCount: 1)
        #expect(classify(declined, role: .reviewer, details: makeDetails(for: declined, activity: [voted, pushed])) == nil)

        // A review request, or new commits since your vote, that you answered with a vote before you declined.
        let asked = Activity(threadId: 4, kind: .reviewersChanged, at: t(-5 * hour), actor: People.sam, added: [me.id])
        let approved = Activity(threadId: 5, kind: .vote, at: t(-2 * hour), actor: me, vote: .approved)
        let answeredRequest = makeDetails(for: declined, activity: [asked, approved])
        #expect(classify(declined, role: .reviewer, details: answeredRequest) == nil)
        let earlier = Activity(threadId: 6, kind: .push, at: t(-3 * hour), actor: People.sam, commitCount: 2)
        let again = Activity(threadId: 7, kind: .vote, at: t(-hour), actor: me, vote: .approved)
        #expect(classify(declined, role: .reviewer, details: makeDetails(for: declined, activity: [voted, earlier, again])) == nil)
        // One you watch is listed as before: in Answered, until you've seen that.
        let watchedAnswer = PRRecord(pullRequest: declined, role: .reviewer, details: answeredRequest, me: me.id).watched()
        #expect(PRClassifier.snapshot(for: watchedAnswer, seenCutoff: cutoff, dismissedCutoff: cutoff, now: t(0))?.group == .answered)

        let watched = PRRecord(pullRequest: declined, role: .reviewer, details: quiet, me: me.id).watched()
        let snapshot = try #require(PRClassifier.snapshot(for: watched, seenCutoff: cutoff, dismissedCutoff: cutoff, now: t(0)))
        #expect(snapshot.group == .idle)
        #expect(snapshot.reason == .declined)
        #expect(snapshot.headline == "You declined")
    }

    // MARK: Ordering and counts

    @Test func ordersByGroupThenMostRecent() throws {
        func item(_ number: Int, _ group: PRGroup, _ since: Date?) -> PRSnapshot {
            var snapshot = try! #require(classify(makePR(number)))
            snapshot.group = group
            snapshot.since = since
            return snapshot
        }
        let items = [
            item(1, .idle, t(-1)), item(2, .waiting, t(-50)), item(3, .needsYou, t(-30)), item(4, .needsYou, t(-10)),
            item(5, .failing, t(-5)), item(6, .waiting, t(-5)), item(7, .done, nil), item(8, .ready, t(-1)), item(9, .toReview, t(0)),
            item(10, .answered, t(-100)),
        ]
        #expect(PROrdering.sorted(items.shuffled()).map(\.key.number) == [4, 3, 10, 5, 8, 9, 6, 2, 7, 1])
        let counts = GroupCounts(items)
        #expect(PRGroup.allCases.map { counts[$0] } == [2, 1, 1, 1, 1, 2, 1, 1])
        #expect(counts.active == 9)
    }

    @Test func countsOnlyWhatTheMenuBarShowsByState() {
        // Needs You, Failing and Ready to Complete are ✋, ✕ and ✓ for every source. Answered, waiting, done and
        // idle pull requests are in no state, and To Review is only while you show it in the menu bar.
        #expect(PRGroup.allCases.map { $0.state(showToReview: false) } == [.needsYou, nil, .failing, .done, nil, nil, nil, nil])
        #expect(PRGroup.allCases.map { $0.state(showToReview: true) } == [.needsYou, nil, .failing, .done, .needsYou, nil, nil, nil])

        var counts = GroupCounts()
        for (offset, group) in PRGroup.allCases.enumerated() {
            counts[group] = 1 << offset
        }
        #expect(counts.states(showToReview: false) == StateCounts(needsYou: 1, failing: 4, done: 8))
        #expect(counts.states(showToReview: true) == StateCounts(needsYou: 1 + 16, failing: 4, done: 8))
    }


    @Test func theDemoDataCoversEveryGroup() {
        let now = Date()
        let seen = DemoData.seenState(now: now)
        let snapshots = DemoData.records(now: now).compactMap {
            PRClassifier.snapshot(for: $0, seenCutoff: seen.cutoff(for: $0.id), dismissedCutoff: seen.dismissedCutoff(for: $0.id), now: now)
        }
        let counts = GroupCounts(snapshots)
        for group in PRGroup.allCases {
            #expect(counts[group] == DemoData.expectedCounts[group.rawValue], "\(group)")
        }
        // As an item that adds up its sections by state counts them: To Review joins what needs you only while
        // it's in the menu bar.
        #expect(counts.states(showToReview: false) == StateCounts(needsYou: 4, failing: 2, done: 2))
        #expect(counts.states(showToReview: true) == StateCounts(needsYou: 5, failing: 2, done: 2))
        // The build service's comment on the failing pull request doesn't need you.
        #expect(snapshots.first { $0.key.number == 4088 }?.group == .failing)

        // A minute later, a new comment: announced once, and the pull request needs you.
        let later = now.addingTimeInterval(60)
        let updated = DemoData.update(DemoData.snapshot(now: now), at: later).records.compactMap {
            PRClassifier.snapshot(for: $0, seenCutoff: seen.cutoff(for: $0.id), dismissedCutoff: seen.dismissedCutoff(for: $0.id), now: later)
        }
        #expect(updated.first { $0.key.number == 4091 }?.group == .needsYou)
        let notes = NotificationPlanner.plan(previous: snapshots, current: updated, notBefore: now)
        #expect(notes.map(\.title) == ["Priya Shah commented"])
        #expect(notes.first?.subtitle == "Fix the coupon rounding error")
    }
}
