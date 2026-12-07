import BriefBarCore
import Foundation

/// The groups the panel shows, in display order.
public enum PRGroup: String, Sendable, Codable, CaseIterable, Comparable {
    /// Something new for you: a reply, a mention, a comment, a review request, a vote that wants changes. And comments
    /// you've seen that still wait on you, until you reply, they're resolved, you mark their threads as read, or you remove
    /// the pull request from here.
    case needsYou
    /// Something that needed you that you've since answered yourself in Azure DevOps, until you've seen it
    /// in the panel. Only for pull requests that would otherwise wait or be idle.
    case answered
    /// Your pull requests with a failed build or check, merge conflicts or an expired build.
    case failing
    /// Your pull requests that are approved and pass every required check.
    case ready
    /// Review requests you've seen but haven't voted on.
    case toReview
    /// Your pull requests waiting on reviewers or checks, and reviews waiting on their author.
    case waiting
    /// Completed or abandoned recently.
    case done
    /// Nothing to do: drafts, pull requests without recent activity, reviews you've approved, and those you declined that
    /// you watch.
    case idle

    public var rank: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    public static func < (lhs: PRGroup, rhs: PRGroup) -> Bool { lhs.rank < rhs.rank }
}

/// Why a pull request is in its group. A reason can appear in more than one group: a vote that wants
/// changes needs you until you've seen it, and then it waits.
public enum PRReason: String, Sendable, Codable {
    case mentioned, sentInChat, replied, commented, reviewRequested, newCommits, changesRequested, rejected
    case answered
    case buildFailed, checkFailed, conflicts, buildExpired
    /// Azure DevOps couldn't merge it, for something other than conflicts: the merge failed, or a policy rejected it.
    case mergeFailed
    /// A pipeline that ran after it merged failed.
    case failedAfterMerge
    case readyToComplete, autoComplete
    case reviewPending
    case waitingForReviewers, checksRunning, requirementsPending, waitingForAuthor
    case completed, abandoned
    /// It merged, and a pipeline that runs after it waits for an approval.
    case waitingForApproval
    case draft, inactive, youApproved, declined
}

/// Something that happened that you haven't seen yet, or a comment you have that still waits on you. Approvals are
/// news, but don't need you.
public struct PREvent: Sendable, Codable, Equatable, Hashable, Identifiable {
    public enum Kind: String, Sendable, Codable {
        case mention, sentInChat, reply, comment, reviewRequest, newCommits, changesRequested, rejected, approved

        public var needsYou: Bool { self != .approved }

        /// Which event names the pull request's reason when it has several.
        var priority: Int {
            switch self {
            case .mention: return 0
            case .sentInChat: return 1
            case .reply: return 2
            case .rejected: return 3
            case .changesRequested: return 4
            case .comment: return 5
            case .reviewRequest: return 6
            case .newCommits: return 7
            case .approved: return 8
            }
        }
    }

    /// Stable across refreshes, so each event is announced once.
    public var id: String
    public var kind: Kind
    public var at: Date
    public var actor: String?
    public var text: String?
    public var threadId: Int?
    /// New commits, for `newCommits`.
    public var count: Int?
    /// The app it was sent in, for `sentInChat`: "Teams".
    public var app: String?
    /// You haven't seen it: it came after you last opened the pull request. A comment you've seen is kept while it
    /// waits on you, until you reply, its thread is resolved or marked as read, or you remove the pull request from Needs
    /// You.
    public var isNew: Bool

    public init(
        id: String, kind: Kind, at: Date, actor: String? = nil, text: String? = nil, threadId: Int? = nil, count: Int? = nil,
        app: String? = nil, isNew: Bool = true
    ) {
        self.id = id
        self.kind = kind
        self.at = at
        self.actor = actor
        self.text = text
        self.threadId = threadId
        self.count = count
        self.app = app
        self.isNew = isNew
    }
}

/// A pull request as the engine knows it: from the list, plus its details once fetched.
public struct PRRecord: Sendable, Equatable, Identifiable {
    public var pullRequest: PullRequest
    public var role: PRRole
    public var details: PRDetails?
    /// Your identity ID in the pull request's organization.
    public var me: String
    /// Links to it that people sent you.
    public var chatLinks: [ChatLink]
    /// Once it's merged, the pipelines that ran on it.
    public var merge: MergePipelines?
    /// You watch it: you chose to follow it, by its link.
    public var isWatched: Bool
    /// Its tags, in the order of their names (`PullRequestTag`); nil while they're unknown, as for a pull request read on its
    /// own, such as one sent to you, until they're read (`PulseEngine.readTags`).
    public var tags: [PullRequestTag]?
    /// When its tags were read, when its lists don't carry them, as for one read on its own, or that left your lists but is
    /// sent to you or watched, which its details read again ten minutes later (`TagChanges`): nil while its lists carry them,
    /// which every refresh reads, and while they're unknown.
    public var tagsReadAt: Date?

    public var id: PRKey { pullRequest.key }

    public init(
        pullRequest: PullRequest, role: PRRole, details: PRDetails? = nil, me: String, chatLinks: [ChatLink] = [],
        merge: MergePipelines? = nil, isWatched: Bool = false, tags: [PullRequestTag]? = nil, tagsReadAt: Date? = nil
    ) {
        self.pullRequest = pullRequest
        self.role = role
        self.details = details
        self.me = me.lowercased()
        self.chatLinks = chatLinks
        self.merge = merge
        self.isWatched = isWatched
        self.tags = tags
        self.tagsReadAt = tagsReadAt
    }

    /// As a pull request you watch: one you're not on is listed as if you reviewed it, rather than only while a
    /// message about it needs you.
    public func watched() -> PRRecord {
        var record = self
        record.isWatched = true
        if record.role == .linked { record.role = .reviewer }
        return record
    }

    /// You declined to review it: unless you watch it, it's listed as one you're not on (`listedAs`).
    public var youDeclined: Bool {
        role == .reviewer && pullRequest.reviewer(me)?.hasDeclined == true
    }

    /// Whose it is, as it's listed and answered: a review you declined, unless you watch it, as one you're not on, only while
    /// a message about it, a mention or a reply there needs you, and until you've seen that you answered that.
    var listedAs: PRRole {
        youDeclined && !isWatched ? .linked : role
    }
}

/// What the panel shows for one pull request.
public struct PRSnapshot: Sendable, Codable, Equatable, Identifiable {
    public var key: PRKey
    public var title: String
    public var repository: String
    public var project: String
    public var author: String
    public var role: PRRole
    public var isDraft: Bool
    public var group: PRGroup
    public var reason: PRReason
    public var headline: String
    /// A comment, the names of failed checks, who approved..., with the branches it names, what it merged into or where its
    /// conflicts are, kept apart (`BranchText`), so that what writes it out names them its way (`detail(naming:)`).
    public var detailText: BranchText?
    /// When it entered this state, or the latest activity.
    public var since: Date?
    /// The pull request, or the thread of the comment that needs you.
    public var url: URL
    /// What you haven't seen yet, and the comments you have that still wait on you, newest first.
    public var events: [PREvent]
    /// People who approved.
    public var approvals: [String]
    /// The state of the required builds and status checks together, worst first; nil without any.
    public var checkState: Check.State?
    public var hasDetails: Bool
    /// Where it was sent to you: while that needs you, and until you've seen that you answered it.
    public var chatSource: ChatSource? = nil
    /// Where its build failed, and the first error there, when it's failing because of a build whose timeline says.
    public var failure: PipelineFailure? = nil
    /// Once it's merged, how the pipelines that ran on it stand.
    public var merge: MergeSummary? = nil
    /// You watch it, by its link.
    public var isWatched = false
    /// When the pull request was created.
    public var createdAt: Date? = nil
    /// What's left before you can complete it, and what's done: for your own open pull requests, once their details are
    /// read.
    public var readiness: PRReadiness? = nil

    public var id: String { key.description }

    /// What `--json` writes of it: each of its fields under its name, and its detail as a line, as it always was, under
    /// `detail`, with its branches as they are (`BranchText`). Every stored field has one.
    enum CodingKeys: String, CodingKey, CaseIterable {
        case key, title, repository, project, author, role, isDraft, group, reason, headline
        case detailText = "detail"
        case since, url, events, approvals, checkState, hasDetails, chatSource, failure, merge, isWatched, createdAt, readiness
    }

    /// Its detail, as the lists show it (`detailText`).
    public var detail: String? {
        get { detailText?.text() }
        set { detailText = newValue.map(BranchText.init(_:)) }
    }

    /// Whether its detail is what someone wrote, the comment that needs you, rather than what's said about it, such as who
    /// it's by or which checks failed: the lists show it stronger, as content.
    public var detailIsWritten: Bool {
        detailText != nil && group == .needsYou && [.mentioned, .replied, .commented].contains(reason)
    }

    /// Its detail, with the branches it names written as `naming` writes them: as agents get them, say, in single quotes
    /// when a shell would read something in them (`QuotedText.commandWord`).
    public func detail(naming: (String) -> String) -> String? {
        detailText?.text(naming: naming)
    }

    /// Events that need you, rather than news such as approvals.
    public var pendingEvents: [PREvent] { events.filter(\.kind.needsYou) }

    /// Something that needs you is new: in Needs You, it's marked until you open the pull request. Without it, what's
    /// there is what you've seen and haven't answered.
    public var hasNews: Bool { pendingEvents.contains(where: \.isNew) }

    /// Whether its headline and detail may say what only this Mac knows, from the notifications of the app someone sent it
    /// to you in: who sent it, and in which app, while that needs you and once you've answered it. Its group then may be
    /// there only because of it, too.
    public var isFromChat: Bool {
        reason == .sentInChat || (reason == .answered && chatSource != nil)
    }

    /// The pull request's page, scrolled to a comment thread when there's one.
    public func pageURL(thread: Int? = nil) -> URL {
        ADOEndpoint.pullRequestPage(organization: key.organization, project: project, repository: repository, id: key.number, threadId: thread)
    }
}

/// The message that sent you a pull request: the app, who, and a link to the message when there is one.
public struct ChatSource: Sendable, Codable, Equatable {
    /// The app's bundle identifier.
    public var app: String
    public var appName: String
    public var sender: String?
    /// Opens the message itself (Teams); otherwise the app is just brought forward.
    public var messageURL: URL?

    public init(app: String, appName: String, sender: String?, messageURL: URL?) {
        self.app = app
        self.appName = appName
        self.sender = sender
        self.messageURL = messageURL
    }
}

public struct ClassifierOptions: Sendable, Equatable {
    /// Pull requests without activity for this long go to Idle; nil keeps them where they are.
    public var inactiveAfter: TimeInterval?
    /// How long completed and abandoned pull requests stay in Done.
    public var keepDoneFor: TimeInterval
    /// How long a pull request someone sent you keeps needing you, unless you act on it sooner.
    public var keepChatLinksFor: TimeInterval
    /// How long what you answered stays in Answered if you don't open the panel.
    public var keepAnsweredFor: TimeInterval

    public init(
        inactiveAfter: TimeInterval? = 14 * 86_400, keepDoneFor: TimeInterval = 86_400, keepChatLinksFor: TimeInterval = 7 * 86_400,
        keepAnsweredFor: TimeInterval = 86_400
    ) {
        self.inactiveAfter = inactiveAfter
        self.keepDoneFor = keepDoneFor
        self.keepChatLinksFor = keepChatLinksFor
        self.keepAnsweredFor = keepAnsweredFor
    }
}

/// Decides each pull request's group, reason and unseen events.
public enum PRClassifier {
    /// `seenCutoff`: activity up to this time counts as seen. `dismissedCutoff`: comments up to this time that still
    /// wait on you don't need you anymore, since you removed the pull request from Needs You or sent them to Copilot;
    /// those after it that you've seen still do. `read`: the threads you marked as read, by their IDs, each up to when
    /// what it said doesn't need you anymore, seen or not, whatever its status; a comment after that does. Nil when the
    /// pull request shouldn't be listed: done a while ago, or done and already seen; or one you're not on, or declined to
    /// review and don't watch, while nothing there needs you.
    public static func snapshot(
        for record: PRRecord, seenCutoff: Date, dismissedCutoff: Date, read: [Int: Date] = [:], now: Date,
        options: ClassifierOptions = ClassifierOptions()
    ) -> PRSnapshot? {
        // Removing it from Needs You saw it, too.
        let seenCutoff = max(seenCutoff, dismissedCutoff)
        let pr = record.pullRequest
        let me = record.me
        let details = record.details
        let approvals = pr.reviewers.filter { $0.vote.isApproval && !$0.isGroup }
        let lastActivity = max(pr.createdAt, details?.lastActivity ?? .distantPast)
        let inactive = options.inactiveAfter.map { now.timeIntervalSince(lastActivity) > $0 } ?? false

        var snapshot = PRSnapshot(
            key: pr.key, title: pr.title.isEmpty ? "Pull request \(pr.key.number)" : pr.title,
            repository: pr.repositoryName, project: pr.projectName, author: pr.author.name, role: record.role,
            isDraft: pr.isDraft, group: .waiting, reason: .waitingForReviewers, headline: "", detailText: nil,
            since: lastActivity, url: pr.webURL, events: [], approvals: approvals.map(\.person.name),
            checkState: details.flatMap { checkState($0.checks) }, hasDetails: details != nil
        )
        snapshot.isWatched = record.isWatched
        snapshot.createdAt = pr.createdAt
        func set(_ group: PRGroup, _ reason: PRReason, _ headline: String, _ detail: BranchText? = nil, since: Date? = nil) {
            snapshot.group = group
            snapshot.reason = reason
            snapshot.headline = headline
            snapshot.detailText = detail.flatMap { $0.text().isEmpty ? nil : $0 }
            snapshot.since = since ?? lastActivity
        }

        switch pr.status {
        case .completed, .abandoned:
            // Done is for your own pull requests.
            guard record.role == .author else { return nil }
            let closed = pr.closedAt ?? lastActivity
            guard now.timeIntervalSince(closed) <= options.keepDoneFor else { return nil }
            let completed = pr.status == .completed
            let merge = completed ? record.merge?.summary : nil
            snapshot.merge = merge
            // What its pipelines do after it merged shows, whether or not you've seen it since. Once they've all finished,
            // whether they passed or one was canceled, it's Done as before.
            if let merge, merge.outcome != .passed, merge.outcome != .canceled {
                switch merge.outcome {
                case .failed:
                    set(.failing, .failedAfterMerge, "Failed after merge",
                        BranchText([merge.pipeline, merge.failure?.summary].compactMap { $0 }.joined(separator: " · ")), since: merge.since ?? closed)
                    snapshot.failure = merge.failure
                case .waiting:
                    set(.done, .waitingForApproval, "Waiting for approval",
                        BranchText([merge.pipeline, merge.stage].compactMap { $0 }.joined(separator: " · ")), since: merge.since ?? closed)
                default:
                    let running = merge.running == 1 ? "1 pipeline running" : "\(merge.running) pipelines running"
                    set(.done, .completed, "Completed", "Merged into \(branch: pr.targetBranch) · \(running)", since: closed)
                }
                if merge.outcome != .running, let url = merge.runURL { snapshot.url = url }
                return snapshot
            }
            guard closed > seenCutoff else { return nil }
            var detail: BranchText? = completed ? "Merged into \(branch: pr.targetBranch)" : nil
            if let merge {
                let ended: String
                switch (merge.outcome, merge.total) {
                case (.canceled, 1): ended = "its pipeline was canceled"
                case (.canceled, _): ended = "\(merge.pipeline.map { "“\($0)”" } ?? "a pipeline") was canceled"
                case (_, 1): ended = "its pipeline passed"
                default: ended = "\(merge.total) pipelines passed"
                }
                detail = (detail ?? "") + " · \(ended)"
            }
            set(.done, completed ? .completed : .abandoned, completed ? "Completed" : "Abandoned", detail, since: closed)
            return snapshot
        case .other:
            return nil
        case .active:
            break
        }
        snapshot.readiness = PRReadiness(record)

        var events: [PREvent] = []
        if let details {
            events = record.role == .author
                ? authorEvents(pr, details, me: me, seenCutoff: seenCutoff, dismissedCutoff: dismissedCutoff, read: read)
                : reviewerEvents(pr, details, me: me, seenCutoff: seenCutoff, dismissedCutoff: dismissedCutoff, read: read)
        }
        // Comments you've seen wait on you while the pull request is active: once nothing has happened on it for a
        // while, it's idle, as it would be without them.
        if inactive { events.removeAll { !$0.isNew } }
        let chats = pendingChatLinks(record, seenCutoff: seenCutoff, now: now, options: options)
        events += chats.map { link in
            PREvent(id: "s" + link.id, kind: .sentInChat, at: link.sentAt, actor: link.sender, app: link.appName)
        }
        snapshot.events = events.sorted { $0.at > $1.at }
        if let newest = chats.max(by: { $0.sentAt < $1.sentAt }) {
            snapshot.chatSource = ChatSource(app: newest.app, appName: newest.appName, sender: newest.sender, messageURL: newest.messageURL)
        }
        let pending = snapshot.pendingEvents
        // What's new says why it's here; what you've seen, only when nothing is.
        let fresh = pending.filter(\.isNew)
        let named = fresh.isEmpty ? pending : fresh
        if let top = named.min(by: { ($0.kind.priority, -$0.at.timeIntervalSince1970) < ($1.kind.priority, -$1.at.timeIntervalSince1970) }) {
            let (reason, headline) = describe(top, among: named)
            set(.needsYou, reason, headline, (top.text ?? eventDetail(top, pr, role: record.role)).map(BranchText.init(_:)), since: pending.map(\.at).max())
            if let thread = top.threadId { snapshot.url = pr.threadURL(thread) }
            return snapshot
        }

        let yours = answers(record, seenCutoff: seenCutoff, now: now, options: options)
        if let link = yours.compactMap(\.link).max(by: { $0.sentAt < $1.sentAt }) {
            snapshot.chatSource = ChatSource(app: link.app, appName: link.appName, sender: link.sender, messageURL: link.messageURL)
        }
        /// Moves it to Answered, saying what you did and what it answered; false when you haven't answered anything.
        func showAnswer() -> Bool {
            let byPriority = { (answer: Answer) in (answer.kind.priority, -answer.at.timeIntervalSince1970) }
            guard let top = yours.min(by: { byPriority($0) < byPriority($1) }) else { return false }
            set(.answered, .answered, top.headline, BranchText(top.question), since: yours.map(\.at).max())
            if let thread = top.threadId { snapshot.url = pr.threadURL(thread) }
            return true
        }
        // A pull request you're not on is listed only while someone's message about it needs you, or a comment there
        // waits on you, and until you've seen that you answered it. So is a review you declined, unless you watch it.
        if record.listedAs == .linked { return showAnswer() ? snapshot : nil }

        if record.youDeclined {
            set(.idle, .declined, "You declined")
        } else if pr.isDraft {
            set(.idle, .draft, "Draft", record.role == .reviewer ? "By \(pr.author.name)" : nil)
        } else if inactive {
            let days = Int(now.timeIntervalSince(lastActivity) / 86_400)
            set(.idle, .inactive, "No activity for \(days) days")
        } else {
            switch record.role {
            case .author:
                classifyAuthor(pr, details, approvals: approvals, lastActivity: lastActivity, set: set)
                if snapshot.reason == .buildFailed {
                    snapshot.failure = details?.checks.first { $0.failedBuildId != nil && $0.isBlocking && $0.failure != nil }?.failure
                }
            case .reviewer, .linked:
                classifyReviewer(pr, me: me, approvals: approvals, watched: record.isWatched, set: set)
            }
        }
        // What you answered stays in view until you've seen it, unless there's something else to do.
        if snapshot.group == .idle || snapshot.group == .waiting { _ = showAnswer() }
        return snapshot
    }

    // MARK: Events

    /// On your pull request: comments from others that came after your last word in their thread, and
    /// votes that are still standing. Comments you've seen count while their thread is open, from
    /// `dismissedCutoff`; everything else only while it's new. None from a thread you marked as read, up to then (`read`).
    static func authorEvents(
        _ pr: PullRequest, _ details: PRDetails, me: String, seenCutoff: Date, dismissedCutoff: Date, read: [Int: Date] = [:]
    ) -> [PREvent] {
        var events: [PREvent] = []
        for thread in details.threads {
            let lastMine = thread.comments.last { $0.author.id == me }?.publishedAt
            let since = max(waitingSince(thread, seenCutoff, dismissedCutoff), lastMine ?? .distantPast, read[thread.id] ?? .distantPast)
            for comment in unanswered(thread, me: me, after: since) {
                let kind: PREvent.Kind = comment.mentions.contains(me) ? .mention : lastMine != nil ? .reply : .comment
                events.append(event(kind, comment, in: thread, seenCutoff: seenCutoff))
            }
        }

        var latestVotes: [String: Activity] = [:]
        for item in details.activity where item.kind == .vote {
            if let id = item.actor?.id, id != me { latestVotes[id] = item }
        }
        let lastPush = details.activity.last { $0.kind == .push }?.at
        for (id, item) in latestVotes {
            // Only a vote that still stands: the reviewer is still on the pull request, and hasn't changed it.
            guard let vote = item.vote, item.at > seenCutoff, pr.reviewer(id)?.vote == vote else { continue }
            let kind: PREvent.Kind
            switch vote {
            case .approved, .approvedWithSuggestions: kind = .approved
            case .waitingForAuthor, .rejected:
                // You've pushed changes since.
                if let lastPush, lastPush > item.at { continue }
                kind = vote == .rejected ? .rejected : .changesRequested
            case .none: continue
            }
            events.append(PREvent(id: "v\(item.threadId)", kind: kind, at: item.at, actor: item.actor?.name))
        }
        return events
    }

    /// On a pull request you review: replies and mentions, a review request you haven't seen, and pushes
    /// since your vote; once you declined to review it, only replies and mentions. Replies and mentions you've seen count
    /// while their thread is open, from `dismissedCutoff`. None from a thread you marked as read, up to then (`read`).
    static func reviewerEvents(
        _ pr: PullRequest, _ details: PRDetails, me: String, seenCutoff: Date, dismissedCutoff: Date, read: [Int: Date] = [:]
    ) -> [PREvent] {
        var events: [PREvent] = []
        for thread in details.threads {
            let lastMine = thread.comments.last { $0.author.id == me }?.publishedAt
            let since = max(waitingSince(thread, seenCutoff, dismissedCutoff), lastMine ?? .distantPast, read[thread.id] ?? .distantPast)
            for comment in unanswered(thread, me: me, after: since) {
                if comment.mentions.contains(me) {
                    events.append(event(.mention, comment, in: thread, seenCutoff: seenCutoff))
                } else if lastMine != nil {
                    events.append(event(.reply, comment, in: thread, seenCutoff: seenCutoff))
                }
            }
        }

        let votedAt = details.activity.last { $0.kind == .vote && $0.actor?.id == me && $0.vote != Vote.none }?.at
        let current = pr.reviewer(me)
        if let votedAt, current?.hasDeclined != true {
            let pushes = details.activity.filter { $0.kind == .push && $0.at > votedAt && $0.at > seenCutoff }
            if let latest = pushes.last {
                let commits = pushes.compactMap(\.commitCount).reduce(0, +)
                events.append(PREvent(id: "p\(latest.threadId)", kind: .newCommits, at: latest.at, actor: pr.author.name,
                                      count: commits > 0 ? commits : nil))
            }
        } else if let current, current.vote == .none, !current.hasDeclined, !pr.isDraft {
            // Asked to review, from when you were added (or the draft was published).
            let added = details.activity.last { $0.kind == .reviewersChanged && $0.added.contains(me) }
            let published = details.activity.last { $0.kind == .draftChanged }?.at ?? .distantPast
            let at = max(added?.at ?? pr.createdAt, published)
            if at > seenCutoff {
                events.append(PREvent(
                    id: "r\(added?.threadId ?? 0)", kind: .reviewRequest, at: at, actor: pr.author.name,
                    text: current.isRequired ? "Required reviewer" : nil
                ))
            }
        }
        return events
    }

    /// Links people sent you that still need you: sent after you last looked, in the last week, and not
    /// followed by your comment, vote or (on your own pull request) push.
    static func pendingChatLinks(_ record: PRRecord, seenCutoff: Date, now: Date, options: ClassifierOptions) -> [ChatLink] {
        record.chatLinks.filter { link in
            guard link.sentAt > seenCutoff, now.timeIntervalSince(link.sentAt) <= options.keepChatLinksFor else { return false }
            guard let details = record.details else { return true }
            let me = record.me
            let commented = details.threads.contains { thread in
                thread.comments.contains { $0.author.id == me && $0.publishedAt > link.sentAt }
            }
            let acted = details.activity.contains { item in
                guard item.at > link.sentAt, item.actor?.id == me else { return false }
                return item.kind == .vote || (record.role == .author && item.kind == .push)
            }
            return !commented && !acted
        }
    }

    /// Something that needed you that you've since answered yourself in Azure DevOps.
    struct Answer: Equatable {
        enum Action: Equatable {
            case vote(Vote?)
            case comment
            case push(commits: Int?)
        }

        /// What needed you, and who it came from.
        var kind: PREvent.Kind
        var from: String?
        /// When you answered, and how.
        var at: Date
        var action: Action
        /// The message that sent it to you, for `sentInChat`.
        var link: ChatLink? = nil
        /// The thread you answered in, for comments.
        var threadId: Int? = nil

        /// What you did: "You approved", "You replied", "You pushed 2 commits".
        var headline: String {
            switch action {
            case .vote(let vote):
                switch vote ?? Vote.none {
                case .approved: return "You approved"
                case .approvedWithSuggestions: return "You approved with suggestions"
                case .waitingForAuthor: return "You asked for changes"
                case .rejected: return "You rejected it"
                case .none: return "You voted"
                }
            case .comment:
                return kind == .sentInChat ? "You commented" : "You replied"
            case .push(let commits):
                guard let commits, commits > 0 else { return "You pushed changes" }
                return commits == 1 ? "You pushed 1 commit" : "You pushed \(commits) commits"
            }
        }

        /// What it answered: "Dana Whitfield sent this in Teams", "Sam Rivera replied to you".
        var question: String {
            let who = from ?? "Someone"
            switch kind {
            case .sentInChat:
                let app = link?.appName ?? "a chat"
                return from.map { "\($0) sent this in \(app)" } ?? "Sent to you in \(app)"
            case .mention: return "\(who) mentioned you"
            case .reply: return "\(who) replied to you"
            case .comment: return "\(who) commented"
            case .reviewRequest: return "\(who) asked you to review"
            case .newCommits: return "New commits by \(who)"
            case .changesRequested: return "\(who) asked for changes"
            case .rejected: return "\(who) rejected it"
            case .approved: return "\(who) approved"
            }
        }
    }

    /// What needed you since you last looked that you've answered yourself, in the last `keepAnsweredFor`.
    /// Each mirrors what made it need you: a message about it, answered by your vote, comment or (on your own
    /// pull request) push; a comment, by your reply in its thread; a review request, or new commits since your
    /// vote, by your vote; and on your own pull request, a vote that wanted changes, by your push. A review you declined
    /// and don't watch is answered as one you're not on (`PRRecord.listedAs`): only where a message or a comment needed you.
    static func answers(_ record: PRRecord, seenCutoff: Date, now: Date, options: ClassifierOptions) -> [Answer] {
        guard let details = record.details else { return [] }
        let pr = record.pullRequest
        let me = record.me
        let byTime = { (lhs: Activity, rhs: Activity) in lhs.at < rhs.at }
        let votes = details.activity.filter { $0.kind == .vote && $0.actor?.id == me && $0.vote != Vote.none }.sorted(by: byTime)
        let pushes = record.role == .author ? details.activity.filter { $0.kind == .push && $0.actor?.id == me }.sorted(by: byTime) : []
        let comments = details.threads.flatMap(\.comments).filter { $0.author.id == me }.sorted { $0.publishedAt < $1.publishedAt }
        var answers: [Answer] = []

        for link in record.chatLinks where link.sentAt > seenCutoff {
            let candidates: [Answer?] = [
                votes.first { $0.at > link.sentAt }.map {
                    Answer(kind: .sentInChat, from: link.sender, at: $0.at, action: .vote($0.vote), link: link)
                },
                comments.first { $0.publishedAt > link.sentAt }.map {
                    Answer(kind: .sentInChat, from: link.sender, at: $0.publishedAt, action: .comment, link: link)
                },
                pushes.first { $0.at > link.sentAt }.map {
                    Answer(kind: .sentInChat, from: link.sender, at: $0.at, action: .push(commits: $0.commitCount), link: link)
                },
            ]
            // Answered while it still needed you.
            if let first = candidates.compactMap({ $0 }).min(by: { $0.at < $1.at }),
               first.at.timeIntervalSince(link.sentAt) <= options.keepChatLinksFor {
                answers.append(first)
            }
        }

        for thread in details.threads {
            let mine = thread.comments.filter { $0.author.id == me }
            for comment in thread.comments where comment.author.id != me && !comment.author.isBot && comment.publishedAt > seenCutoff {
                guard let reply = mine.first(where: { $0.publishedAt > comment.publishedAt }) else { continue }
                let kind: PREvent.Kind
                if comment.mentions.contains(me) {
                    kind = .mention
                } else if mine.contains(where: { $0.publishedAt < comment.publishedAt }) {
                    kind = .reply
                } else if record.role == .author {
                    kind = .comment
                } else {
                    // Comments between others don't concern you as a reviewer.
                    continue
                }
                answers.append(Answer(kind: kind, from: comment.author.name, at: reply.publishedAt, action: .comment, threadId: thread.id))
            }
        }

        switch record.listedAs {
        case .reviewer:
            // A review request. Voting on a pull request you weren't on adds you as a reviewer yourself, which
            // isn't one.
            let additions = details.activity.filter { $0.kind == .reviewersChanged && $0.added.contains(me) }
            var requested: (at: Date, by: String)?
            if let added = additions.last(where: { $0.actor?.id != me }) {
                requested = (added.at, added.actor?.name ?? pr.author.name)
            } else if additions.isEmpty {
                requested = (pr.createdAt, pr.author.name)
            }
            if let requested {
                let published = details.activity.last { $0.kind == .draftChanged }?.at ?? .distantPast
                let at = max(requested.at, published)
                if at > seenCutoff, let vote = votes.first(where: { $0.at > at }) {
                    answers.append(Answer(kind: .reviewRequest, from: requested.by, at: vote.at, action: .vote(vote.vote)))
                }
            }
            // New commits since your vote, answered by voting again.
            for (previous, next) in zip(votes, votes.dropFirst()) {
                let pushed = details.activity.contains { $0.kind == .push && $0.at > previous.at && $0.at < next.at && $0.at > seenCutoff }
                if pushed {
                    answers.append(Answer(kind: .newCommits, from: pr.author.name, at: next.at, action: .vote(next.vote)))
                }
            }
        case .author:
            // A vote that wanted changes, answered by your push. Only from a reviewer still on the pull request, as in
            // Needs You; your push may have reset the vote itself.
            for item in details.activity where item.kind == .vote && item.at > seenCutoff {
                guard let voter = item.actor, voter.id != me, item.vote == .waitingForAuthor || item.vote == .rejected,
                      pr.reviewer(voter.id) != nil, let push = pushes.first(where: { $0.at > item.at })
                else { continue }
                answers.append(Answer(kind: item.vote == .rejected ? .rejected : .changesRequested, from: voter.name,
                                      at: push.at, action: .push(commits: push.commitCount)))
            }
        case .linked:
            break
        }
        return answers.filter { now.timeIntervalSince($0.at) < options.keepAnsweredFor }
    }

    /// Comments from people (not bots), other than you, published after `date`.
    private static func unanswered(_ thread: ReviewThread, me: String, after date: Date) -> [ReviewComment] {
        thread.comments.filter { $0.author.id != me && !$0.author.isBot && $0.publishedAt > date }
    }

    /// The comments in an unresolved thread on your pull request that wait on you: from people other than you, after your
    /// last word in it, after `dismissedCutoff`, and after what you marked as read in it (`read`), as `authorEvents` finds
    /// them.
    static func waitingComments(in thread: ReviewThread, me: String, dismissedCutoff: Date, read: Date? = nil) -> [ReviewComment] {
        let lastMine = thread.comments.last { $0.author.id == me }?.publishedAt ?? .distantPast
        return unanswered(thread, me: me, after: max(dismissedCutoff, lastMine, read ?? .distantPast))
    }

    /// Since when a thread's comments can need you: in an open one, those you've seen wait on you too, back to when you
    /// last removed the pull request from Needs You; in a resolved one, only new ones are news.
    private static func waitingSince(_ thread: ReviewThread, _ seenCutoff: Date, _ dismissedCutoff: Date) -> Date {
        thread.isResolved ? seenCutoff : dismissedCutoff
    }

    private static func event(_ kind: PREvent.Kind, _ comment: ReviewComment, in thread: ReviewThread, seenCutoff: Date) -> PREvent {
        PREvent(id: "c\(thread.id).\(comment.id)", kind: kind, at: comment.publishedAt, actor: comment.author.name,
                text: comment.text, threadId: thread.id, isNew: comment.publishedAt > seenCutoff)
    }

    /// "Sam Rivera replied", or "3 new replies"; "3 replies" once you've seen them.
    private static func describe(_ top: PREvent, among events: [PREvent]) -> (PRReason, String) {
        let actor = top.actor ?? "Someone"
        let sameKind = events.filter { $0.kind == top.kind }.count
        let new = top.isNew ? "new " : ""
        switch top.kind {
        case .mention: return (.mentioned, "\(actor) mentioned you")
        case .sentInChat:
            let app = top.app ?? "a chat"
            return (.sentInChat, top.actor.map { "\($0) sent this in \(app)" } ?? "Sent to you in \(app)")
        case .reply: return (.replied, sameKind > 1 ? "\(sameKind) \(new)replies" : "\(actor) replied")
        case .comment: return (.commented, sameKind > 1 ? "\(sameKind) \(new)comments" : "\(actor) commented")
        case .reviewRequest: return (.reviewRequested, "Review requested")
        case .newCommits:
            let count = top.count.map { $0 == 1 ? "1 new commit" : "\($0) new commits" } ?? "New commits"
            return (.newCommits, "\(count) since your vote")
        case .changesRequested: return (.changesRequested, "\(actor) is waiting for you")
        case .rejected: return (.rejected, "\(actor) rejected it")
        case .approved: return (.readyToComplete, "\(actor) approved")
        }
    }

    private static func eventDetail(_ event: PREvent, _ pr: PullRequest, role: PRRole) -> String? {
        switch event.kind {
        case .reviewRequest: return "By \(pr.author.name)"
        case .newCommits: return "By \(pr.author.name)"
        case .sentInChat: return role == .author ? "Your pull request" : "By \(pr.author.name)"
        default: return nil
        }
    }

    // MARK: States

    private static func classifyAuthor(
        _ pr: PullRequest, _ details: PRDetails?, approvals: [Reviewer], lastActivity: Date,
        set: (PRGroup, PRReason, String, BranchText?, Date?) -> Void
    ) {
        let checks = details?.checks ?? []
        let blocking = checks.filter { $0.isBlocking && $0.kind != .completion && $0.state != .notApplicable }
        // Whether it's ready is known only from policies that could be read, for the pull request as it is now:
        // details fetched before its latest change (a push, a vote) may no longer apply.
        let current = details.map { $0.fingerprint == pr.fingerprint } ?? false
        let known = current && details?.checksKnown == true
        func names(_ checks: [Check]) -> String { checks.map(\.name).joined(separator: ", ") }
        func latestCompletion(_ checks: [Check]) -> Date? { checks.compactMap(\.completedAt).max() }

        let failedBuilds = blocking.filter { $0.kind == .build && $0.state == .failed }
        let failedChecks = blocking.filter { $0.kind == .status && $0.state == .failed }
        let expired = blocking.filter { $0.kind == .build && $0.state == .expired }
        // What's wrong with its merge too, after a failed build or check: " · merge conflicts", " · merge failed".
        let conflicts = pr.hasConflicts ? " · merge conflicts" : pr.mergeProblem.map { " · " + $0.headline.lowercased() } ?? ""
        if !failedBuilds.isEmpty {
            // Each build with where it failed, once its timeline has been read: "shop-web CI · Run unit tests: …".
            let builds = failedBuilds.map { build in build.failure.map { "\(build.name) · \($0.summary)" } ?? build.name }
            set(.failing, .buildFailed, failedBuilds.count > 1 ? "\(failedBuilds.count) builds failed" : "Build failed",
                BranchText((builds + failedChecks.map(\.name)).joined(separator: ", ") + conflicts), latestCompletion(failedBuilds))
            return
        }
        if !failedChecks.isEmpty {
            set(.failing, .checkFailed, failedChecks.count > 1 ? "\(failedChecks.count) checks failed" : "Check failed",
                BranchText(names(failedChecks) + conflicts), latestCompletion(failedChecks))
            return
        }
        if pr.hasConflicts {
            set(.failing, .conflicts, "Merge conflicts", "\(branch: pr.sourceBranch) into \(branch: pr.targetBranch)", nil)
            return
        }
        // Azure DevOps couldn't merge it otherwise, so it can't be completed either, however its policies stand.
        if let problem = pr.mergeProblem {
            set(.failing, .mergeFailed, problem.headline, problem.detail, nil)
            return
        }
        if !expired.isEmpty {
            set(.failing, .buildExpired, "Build expired", "\(names(expired)) · queue it again", nil)
            return
        }

        let wantChanges = pr.reviewers.filter { $0.vote.wantsChanges && !$0.isGroup }
        if let first = wantChanges.first(where: { $0.vote == .rejected }) ?? wantChanges.first {
            let who = wantChanges.map(\.person.name).joined(separator: ", ")
            set(.waiting, first.vote == .rejected ? .rejected : .changesRequested,
                first.vote == .rejected ? "Rejected" : "Changes requested", BranchText(who), nil)
            return
        }

        let running = blocking.filter { ($0.kind == .build || $0.kind == .status) && [.running, .queued, .pending].contains($0.state) }
        let notRun = blocking.filter { $0.kind == .build && $0.state == .notRun }
        let reviewersPending = blocking.filter { $0.kind == .reviewers && $0.state != .passed }
        let requirements = blocking.filter { $0.kind == .requirement && $0.state != .passed }
        let hasReviewerPolicy = checks.contains { $0.kind == .reviewers && $0.isBlocking }
        let approvedBy = approvals.isEmpty ? nil : "Approved by " + approvals.map(\.person.name).joined(separator: ", ")
        // A reviewer it requires holds it up until they approve, whether a policy or someone added them, even one who
        // declined: Azure DevOps won't complete it before. A team, such as one a policy adds, counts as its policy says.
        let requiredWaiting = pr.reviewers.filter { $0.isRequired && !$0.isGroup && !$0.vote.isApproval }

        if known, running.isEmpty, notRun.isEmpty, reviewersPending.isEmpty, requirements.isEmpty, requiredWaiting.isEmpty,
           hasReviewerPolicy || !approvals.isEmpty {
            set(.ready, pr.autoComplete ? .autoComplete : .readyToComplete,
                pr.autoComplete ? "Completing automatically" : "Ready to complete",
                BranchText(approvedBy ?? "No approvals required"), nil)
            return
        }

        var progress: [String] = []
        if let minimum = reviewersPending.compactMap(\.minimumApprovers).max(), minimum > 0 {
            progress.append("\(approvals.count) of \(minimum) approvals")
        } else if let approvedBy {
            progress.append(approvedBy)
        } else {
            progress.append("No approvals yet")
        }
        if !requiredWaiting.isEmpty {
            let names = PullRequestStory.names(requiredWaiting.map(\.person.name))
            progress.append(requiredWaiting.count == 1 ? "\(names) is required" : "\(names) are required")
        }
        if !running.isEmpty {
            progress.append(running.contains { $0.kind == .build } ? "build running" : "checks running")
        }

        if !current {
            set(.waiting, .waitingForReviewers, "Waiting for reviewers", progress.first.map(BranchText.init(_:)), nil)
        } else if details?.checksKnown == false {
            set(.waiting, .requirementsPending, "Can't read its policies", progress.first.map(BranchText.init(_:)), nil)
        } else if !reviewersPending.isEmpty || !requiredWaiting.isEmpty || (!hasReviewerPolicy && approvals.isEmpty) {
            set(.waiting, .waitingForReviewers, "Waiting for reviewers", BranchText(progress.joined(separator: " · ")), nil)
        } else if !running.isEmpty {
            let builds = running.filter { $0.kind == .build }
            set(.waiting, .checksRunning, builds.isEmpty ? "Checks running" : "Build running", BranchText(names(running)), nil)
        } else if !notRun.isEmpty {
            set(.waiting, .requirementsPending, "Build hasn't run", "\(names(notRun)) · queue it", nil)
        } else {
            set(.waiting, .requirementsPending, requirementHeadline(requirements), progress.first.map(BranchText.init(_:)), nil)
        }
    }

    private static func classifyReviewer(
        _ pr: PullRequest, me: String, approvals: [Reviewer], watched: Bool, set: (PRGroup, PRReason, String, BranchText?, Date?) -> Void
    ) {
        let mine = pr.reviewer(me)
        switch mine?.vote ?? .none {
        case .approved, .approvedWithSuggestions:
            let others = approvals.filter { $0.person.id != me }.map(\.person.name)
            set(.idle, .youApproved, "You approved", BranchText(others.isEmpty ? "By \(pr.author.name)" : "Also approved by " + others.joined(separator: ", ")), nil)
        case .waitingForAuthor:
            set(.waiting, .waitingForAuthor, "Waiting for the author", "You asked \(pr.author.name) for changes", nil)
        case .rejected:
            set(.waiting, .waitingForAuthor, "You rejected it", "By \(pr.author.name)", nil)
        case .none:
            let headline = mine?.isRequired == true ? "Required review" : mine == nil && watched ? "Watching" : "Optional review"
            set(.toReview, .reviewPending, headline, "By \(pr.author.name)", nil)
        }
    }

    private static func requirementHeadline(_ requirements: [Check]) -> String {
        guard let first = requirements.first else { return "Waiting" }
        switch first.name {
        case "Comment requirements": return "Resolve comments"
        case "Work item linking": return "Link a work item"
        default: return first.name
        }
    }

    /// The worst state among the required builds and status checks.
    static func checkState(_ checks: [Check]) -> Check.State? {
        let states = checks
            .filter { $0.isBlocking && ($0.kind == .build || $0.kind == .status) && $0.state != .notApplicable }
            .map(\.state)
        for state in [Check.State.failed, .expired, .running, .queued, .pending, .notRun, .passed] where states.contains(state) {
            return state
        }
        return nil
    }
}

public enum PROrdering {
    /// Group order; within a group, the most recent first.
    public static func sorted(_ snapshots: [PRSnapshot]) -> [PRSnapshot] {
        snapshots.sorted { lhs, rhs in
            if lhs.group != rhs.group { return lhs.group < rhs.group }
            let lhsDate = lhs.since ?? .distantPast
            let rhsDate = rhs.since ?? .distantPast
            if lhsDate != rhsDate { return lhsDate > rhsDate }
            return lhs.key < rhs.key
        }
    }

    /// In the order you chose: by status, as `sorted`; or by when each was created, whatever its group.
    public static func sorted(_ snapshots: [PRSnapshot], by order: PROrder) -> [PRSnapshot] {
        switch order {
        case .status, .byMission:
            return sorted(snapshots)
        case .newestFirst, .oldestFirst:
            let newestFirst = order == .newestFirst
            return snapshots.sorted { lhs, rhs in
                // One made up without the date it was created comes last, either way.
                switch (lhs.createdAt, rhs.createdAt) {
                case let (lhsDate?, rhsDate?) where lhsDate != rhsDate:
                    return newestFirst ? lhsDate > rhsDate : lhsDate < rhsDate
                case (_?, nil): return true
                case (nil, _?): return false
                default: return newestFirst ? lhs.key > rhs.key : lhs.key < rhs.key
                }
            }
        }
    }
}

/// How the pull requests are listed: by what each needs from you, or by when each was created; or, on a window's page while
/// Pull Request Order is on, the ones that go together, in the order they merge.
public enum PROrder: String, Sendable, Codable, CaseIterable {
    /// In their groups, Needs You first, the most recent first in each.
    case status
    /// By when each was created, the newest first.
    case newestFirst
    /// By when each was created, the ones open longest first.
    case oldestFirst
    /// The pull requests that go together, as missions, in the order they merge, and the rest by status: on a window's
    /// page, while Pull Request Order is on. Elsewhere, and while it's off, by status.
    case byMission

    /// Whether the list is by when they were created, rather than in their groups.
    public var isByDate: Bool { self == .newestFirst || self == .oldestFirst }
}

public struct GroupCounts: Sendable, Equatable, Codable {
    public var needsYou = 0
    public var answered = 0
    public var failing = 0
    public var ready = 0
    public var toReview = 0
    public var waiting = 0
    public var done = 0
    public var idle = 0

    public init() {}

    public init(_ snapshots: [PRSnapshot]) {
        for snapshot in snapshots { self[snapshot.group] += 1 }
    }

    public subscript(group: PRGroup) -> Int {
        get {
            switch group {
            case .needsYou: return needsYou
            case .answered: return answered
            case .failing: return failing
            case .ready: return ready
            case .toReview: return toReview
            case .waiting: return waiting
            case .done: return done
            case .idle: return idle
            }
        }
        set {
            switch group {
            case .needsYou: needsYou = newValue
            case .answered: answered = newValue
            case .failing: failing = newValue
            case .ready: ready = newValue
            case .toReview: toReview = newValue
            case .waiting: waiting = newValue
            case .done: done = newValue
            case .idle: idle = newValue
            }
        }
    }

    /// Pull requests worth showing (everything except idle).
    public var active: Int { PRGroup.allCases.filter { $0 != .idle }.map { self[$0] }.reduce(0, +) }

    /// The pull requests the menu bar counts, by state, for an item that adds them up across sources.
    public func states(showToReview: Bool) -> StateCounts {
        StateCounts(PRGroup.allCases, count: { self[$0] }, state: { $0.state(showToReview: showToReview) })
    }
}

extension PRGroup {
    /// The state it counts in, the same for every source, or nil for the groups the menu bar doesn't count:
    /// answered, waiting, done and idle. To Review needs you too, but only while you show it in the menu bar.
    public func state(showToReview: Bool) -> ItemState? {
        switch self {
        case .needsYou: return .needsYou
        case .toReview: return showToReview ? .needsYou : nil
        case .failing: return .failing
        case .ready: return .done
        case .answered, .waiting, .done, .idle: return nil
        }
    }
}
