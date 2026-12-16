# BriefBar user guide

[Back to BriefBar](../README.md)

The full reference for sources, linked work, summaries, Copilot actions, settings and permissions.
For a quick tour and download, see the [README](../README.md).

[Sources](#sources) · [Setup](#turning-a-source-on) · [Links](#links) ·
[Copilot actions](#azure-devops) · [Agents](#agents) · [Install](#install) ·
[Settings](#settings) · [Privacy](#privacy) · [FAQ](#faq)

## Sources

| Source | Shows | Reads | Needs | Network |
|---|---|---|---|---|
| **Microsoft Teams** | Unread 1:1 chats, and group and meeting chats, in two items | The notifications Teams sends to Notification Center, from its database on your Mac; and how far you've read each chat, from Teams' own data on your Mac | Full Disk Access | None |
| **Azure DevOps** | Pull requests that need you, are failing, are ready to complete, or wait on someone else; your team's sprint, and its other sprints and your open work in every sprint on the Sprint page, with each work item's details, and the pipelines you pin | Azure DevOps, with the Azure CLI's sign-in; and, only if you turn on **Pull Requests Sent in Chats**, every app's notifications in Notification Center, for links to pull requests and their titles; and, only if you turn on **Send Work to Copilot** and send a work item or a pull request, the repository you choose, Copilot's log of that session, and the Copilot app's sessions it could go to instead; and, only if you turn on **Show Links**, the work items and pull requests linked to yours and to the sprint's | The Azure CLI, signed in; notifications; Full Disk Access for pull requests sent in chats; the Copilot CLI to send work to Copilot | `dev.azure.com` and `app.vssps.visualstudio.com`, GET requests only, but, only if you turn on **Make Changes in Azure DevOps**, your replies in pull requests' threads, their statuses, your own comments, edited or deleted, pull requests' tags, on My Work, the sprint a task or bug of yours is in, the state of your sprint work whose card you move to another column, and the dependencies its Map's lines stand for, and, on the Sprint page, a work item's state, each when you click it or move it; and, only if you turn on **Summaries** and choose a Copilot model, as you open a work item's details or a page, or ask, a work item's, pull request's or session's details and what's linked to it go to GitHub Copilot, through the Copilot CLI; and, when you ask a Copilot session about a comment, its conversation, the comment and its code go there too, and, when you ask one with **Ask…**, its conversation and your question; and, when you choose a Copilot model for **Fix Grammar** and use it, the reply or comment you're writing; and, when you choose a Copilot model for **Check Titles**, each message in a notification that names a pull request by its title alone |
| **GitHub Copilot** | Which Copilot sessions are running, need you, or have finished or stopped; local CLI sessions when the app isn't installed; and, with Show Links, what Copilot recorded of a linked session's work, in a work item's details | The Copilot app's and CLI's own files under `~/.copilot` | Local Copilot session files | None for tracking; optional Copilot summaries send the selected work's details through the CLI, and **Ask…**, with Send Work to Copilot on, a session's conversation and your question, as described in [Privacy](#privacy) |
| **GitHub** | Pull requests that ask for your review by name, and yours that need changes, are failing, are approved or wait on someone else | github.com, with the GitHub CLI's sign-in, as each account it's signed in to: those open pull requests, with their checks, reviews, branches and whether they can merge | The GitHub CLI, signed in; no personal access token | `api.github.com`, one read-only GraphQL query for each account each refresh |

Only the Azure DevOps and GitHub sources talk to the network for what you see, each only to its own
service. BriefBar's
own requests are for its updates, from this project's GitHub releases, and only if you allow them. No
telemetry.

## Turning a source on

Open **Settings** from BriefBar's icon in the menu bar (it opens by itself the first time), and choose a
source. Its page says what it reads, where it connects and what it needs, and **Turn On** is your
consent.

- **Teams** needs Full Disk Access to read Notification Center's database. macOS has no prompt for
  it, so a window walks you through System Settings:
  1. Click **Open Privacy Settings**.
  2. Turn on BriefBar. If it isn't in the list, click **+** and choose it, or drag it there. If it's on
     already, remove it with **−** and add it again.
  3. Choose **Quit & Reopen** if macOS offers it.

  macOS gives the access to all of BriefBar, once. A later source that reads Notification Center
  (Outlook, say) would use it too, but only if you turn that source on.
- **Azure DevOps** signs in with the Azure CLI: `brew install azure-cli`, then `az login`, or click
  **Sign In…**, which opens Terminal to run it. An organization in another directory (tenant) than your
  sign-in's says so, and its **Sign In…** runs `az login --tenant` for that directory; your other
  organizations stay listed meanwhile. macOS asks whether BriefBar may post notifications.
  **Pull Requests Sent in Chats**, off until you turn it on in **Settings › Pull Requests**, also needs
  Full Disk Access, the same window as Teams'.
- **Copilot** needs nothing.
- **GitHub** signs in with the GitHub CLI: `brew install gh`, then `gh auth login`, or click
  **Sign In…**, which opens Terminal to run it. BriefBar asks `gh` for its token and keeps it in memory
  only; it never asks for a personal access token. It reads every account the GitHub CLI is signed in
  to on github.com, such as your work account and your own: to add one, run `gh auth login` again, or
  click **Add Account…** on GitHub's page in Settings, which keeps the account `gh` uses in Terminal
  as it was. That takes GitHub CLI 2.81 or later; with an older one, BriefBar reads the account it
  uses. It lists only pull requests that ask for your review by name, not those asked of a team
  you're in. If your organization uses SAML single sign-on, authorize the GitHub CLI for it, and the
  list says so when it can't see an organization's pull requests.

Because macOS asks only once, BriefBar never turns a source on by itself. A source that an update adds
starts off. If an update makes a source read more than what you agreed to, it pauses until you've
looked at what it reads now.

Turning a source off stops it and deletes what it saved, such as Teams' unread chats; its settings
stay. When no source that needs Full Disk Access is on anymore, BriefBar offers to open the list so you
can remove it.

## Menu bar, widgets and windows

Each source has sections: **Chats** and **Group Chats** for Teams, **Pull Requests**, **Sprint** and
**Pipelines** for Azure DevOps, **Sessions** for Copilot, and **Pull Requests** for GitHub. BriefBar
shows them in three places, each arranged in Settings:

- **The menu bar** (Settings › Menu Bar): a new install starts with one BriefBar item, which each
  source you turn on joins, with its counts added up and one list of everything by state, as below.
  Sprint and Pipelines start hidden there. **Give Each Its Own Item** gives each section an item of its
  own, as BriefBar started with before; an update keeps the items you have. Click an item for its list.
- **Desktop widgets** (Settings › Widgets): Azure DevOps' pull requests, Copilot and GitHub each start
  with a widget, behind your windows or floating above them, in three sizes. Teams' widgets, Sprint and
  Pipelines start hidden, and so does the **Overview** widget: every source's counts, the brief's
  first line and what needs you. Drag a widget by its header, and right-click it for its settings.
- **Windows** (Settings › Windows): one BriefBar window, which opens on an **Overview** of everything
  by state, with the brief, then has a page for every section, and a sidebar with their counts. Every
  page looks the same: its title, a line that counts what needs you there, its buttons at the top right,
  and its groups in cards, each under the same heading as in the menu bar's lists, such as **✋ Needs
  You 3**. Open
  it from the top of any list: **Overview** opens it on the Overview, with how many things need you
  there, and the list's title, such as **Pull Requests ›**, at the list's page. A widget's menu has
  **Open in Window** too. BriefBar shows a Dock icon while a window or Settings is open. With
  **Notifications Page** on, it also lists what BriefBar notified you of, after the Overview (see
  [Notifications](#notifications)).

Everywhere, you can put sections together, such as Azure DevOps with Copilot, or all of them in one
item, widget or window, then give each its own again: in Settings, each item is a card with a chip for
each of its sections, and you drag a chip onto another card. Items you put together show their counts
side by side, with a tab for each in the list. The list opens at the tab you looked at last,
even after BriefBar restarts, and the first time at the one that needs you. You can also hide a section
you don't need, such as Group Chats, from any of them: its source stays on, and shows wherever you
didn't hide it. To move menu-bar items, hold ⌘ and drag them.

**Every row reads the same way**, in the menu bar's lists, on the window's pages and in the Overview: first its title
and how long ago; then why it's there, who or what and where, such as **Maria replied · shop-web**, in its state's
color, with the work items, pull requests and sessions linked to it at the end of that line; then what someone wrote,
on up to two lines; and last, a quiet line with a pull request's stage, where its order puts it and what's still left
before you can complete it. What's done, such as **Build passed**, is in its details. While you point at a row, or it
has the keyboard's focus, its **⋯** menu shows, in its time's place in the menu bar's lists and at its right on a
page, with **✨** where it can be summarized, and **Finished My Review** on a pull request in Your review. Its
right-click menu and VoiceOver's actions always have them. Widgets' rows keep their two lines.

A menu-bar item that shows several sections can instead add its counts up by state, the same for
every source: set its **Counts** to **Added Up** in Settings › Menu Bar, as a new install's item has
it. With everything in one item, that's one ✋, one ✕ and one ✓ rather than nine symbols.

| | Teams | Azure DevOps | Copilot | GitHub |
|---|---|---|---|---|
| ✋ Needs you | Unread chats, 1:1 and group | Needs You, and To Review while it shows in the menu bar | Questions, plans and permission prompts | To Review, and Changes Requested |
| ✕ Something's wrong | | Failing pull requests, failed pipelines | Sessions that stopped | Failing checks or merge conflicts |
| ✓ Done or ready | | Ready to complete | Finished sessions | Approved, ready to merge |
| ⚡ Running | | Running pipelines | Running sessions | |

⚡ is off until you turn it on there. A source that can't show what it should, such as Teams without
Full Disk Access or Azure DevOps without a sign-in, adds a small ⚠, and the item's tooltip says
what's in each count. Its **List** can also show **Everything by State**, as a new install's item
does: under a brief, what needs you, what's wrong, what's running, then what's done or ready, from
every section, the newest first, each with the actions its own list has. Each item keeps its counts
and its list as they were until you switch them.

To have one item after an update, as a new install does, click **Put All in One Item** in Settings ›
Menu Bar, or **Together** with **Simple Layout Choices** on, then set its **Counts** to **Added Up** and
its **List** to **Everything by State**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/menubar-combined-dark.png">
    <img src="images/menubar-combined-light.png" width="572" alt="Azure DevOps and Copilot sharing one menu-bar item, with the Pull Requests tab open and linked work items and sessions beside the pull requests">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/menubar-by-state-dark.png">
    <img src="images/menubar-by-state-light.png" width="420" alt="Every section in one menu-bar item, with counts added up by state and a combined list of what needs you">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/window-overview-dark.jpg">
    <img src="images/window-overview-light.jpg" width="560" align="top" alt="The BriefBar Overview, with a brief and items needing attention from Teams, Azure DevOps, GitHub and Copilot">
  </picture>
  &nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/widget-all-medium-dark.png">
    <img src="images/widget-all-medium-light.png" width="210" align="top" alt="A desktop widget combining Azure DevOps pull requests, Copilot sessions and GitHub pull requests">
  </picture>
</p>

## Appearance options

**Settings › Appearance** has eight independent options. A new install starts with the first three
on, **Clearer States and Counts**, **Aligned Titles** and **Simple Layout Choices**, and the other five
off. An update keeps your choices: an install from before keeps each option as it was, off unless you
turned it on, so turn those three on for the look a new install has. **Aligned, Easier-to-Read Rows**
became two options, **Aligned Titles** and **Larger Reasons and Previews**: if you had it on, both are.
None of them turns a source on, grants permissions or starts an agent.

**Text Size in Windows**, at the top of the page, makes the text on the pages of BriefBar's windows
bigger, from its usual size up to 150%, for reading long descriptions and comments. In a window, hold
**⌘** and scroll up to make it bigger, or down to make it smaller. The menu bar's lists, the widgets
and Settings keep their size.

| Option | New install | When it's on |
|---|---|---|
| **Clearer States and Counts** | On | Separates **Ready to Merge** from **Finished** in the overview. Sidebar badges and list headers count items needing you or failing, while remaining sprint work is labeled **left**. |
| **Aligned Titles** | On | Lines up titles across sources, whatever icon, avatar or symbol each row starts with. |
| **Simple Layout Choices** | On | Starts Menu Bar, Widgets and Windows settings with **Together**, **Separate** and **Custom**. Custom keeps the full arrangement editor. With every menu-bar section in one item, Together shows that item's **Counts** and **List**. |
| **Larger Reasons and Previews** | Off | Makes the lines under each title larger: a row's reason, such as who replied, and what someone wrote, such as a comment or a chat's message. Widgets grow slightly to fit complete rows. |
| **Compact Briefs** | Off | Moves the brief below the first group and shows two highlights, with **Show All** for the rest. A completed chat summary replaces the duplicate message preview, without hiding unread counts or changing preview permissions. |
| **Quieter Colors and Surfaces** | Off | Uses neutral navigation, avatars and backgrounds, with less decorative color. Status symbols keep their meaning. |
| **Compact Menu Bar** | Off | Temporarily combines the sections already visible in the menu bar into one BriefBar icon. Its count adds **Needs You** and failures; a warning also flags failures or missing access. Choose **All Activity** or a source from its list. |
| **Visible Row and Widget Actions** | Off | Keeps each row's **⋯** menu, with its actions and where each one goes, and **Finished My Review** in view, rather than only while you point at the row or it has the keyboard's focus, and gives widgets' rows a ⋯ too. Widgets offer **View All**; if a section is hidden from windows, **Show in a Window…** opens layout settings instead. |

Turning an appearance option off restores its usual presentation. Compact Menu Bar never rewrites
your saved grouping or unhides sections: turning it off restores your saved arrangement. Choosing a
layout in **Simple Layout Choices** is an explicit layout change, just like using the existing editor.
Opening an item retains its source's existing read/seen behavior; these options never approve or
complete work for you.

## The brief

A list by state and the window's Overview start with a brief, and the Overview widget with its first
line: a few lines about what needs you, what's wrong and what's done or ready, from every source
that has something to say, each opening its thing. BriefBar picks the lines, and says each in its
own words. With Apple Intelligence, Apple's on-device model rewords those with something to
condense, such as a chat or a review comment (✨), on your Mac, as it does for Azure DevOps' brief
and Teams' summaries:

- Teams' lines say who wrote and how many messages. What a message says shows only while **Show
  Message Previews** is on, and the model reads a chat only while **Summarize with Apple
  Intelligence** is on too.
- Azure DevOps' lines condense a comment only while its **Summaries** setting is on.
- Copilot's lines stay in BriefBar's own words.

The model only words the lines BriefBar picked, and only while a list or the window shows them, never
for the widget. Without Apple Intelligence (on a Mac that can't run it, or with it turned off or
still getting ready), the brief stays in BriefBar's own words, without ✨, and Settings › Menu Bar says
why.

## Links

**Show Links**, in **Settings › Links & Summaries**, shows which work items, pull requests and Copilot sessions
go together, on their own rows: small capsules at the end of the line that says what's going on, or of the row's last
line where they don't fit beside it, for a pull request's work items
and the sessions working on it, a work item's pull requests and their sessions, and a session's pull
request and work item; and on the Board's cards, beside a pull request's stage. A capsule shows a number, or how many,
and the sessions' capsule says how the one that needs you most stands, in its color, so you see when the session on a
pull request is waiting for your answer. It's off until you turn it on. Widgets' rows stay as they are.

Links come from where they already are:

| Link | From |
|---|---|
| A pull request and its work items | Azure DevOps: the work items linked to each of your pull requests, and the pull requests linked to the sprint's work items, a teammate's too |
| A session and the work item or pull request it started from, and the pull request it opened | The tasks you send to Copilot, and what the Copilot app records of its own sessions |
| A session and a pull request on its branch | The session's branch in the Copilot app, in the pull request's repository, unless everybody works on it, as on `main` |
| Anything else | You: right-click a row, then **Link Work Items or Sessions…**, **Link Pull Requests or Sessions…** or **Link Work Items or Pull Requests…** |

A work item's sessions include its pull requests' sessions, and a session's work items its pull
request's. Right-click a row, or click a capsule on a sprint card, to open what it's linked to, link
more, or unlink: one of your pull requests there has **Show in BriefBar**, for its details on the
window's Pull Requests page, and **Open in Azure DevOps**, and so does its own row under **Where It
Stands** or **Also Linked**, when you right-click it. On the Sprint page, any pull request in a work item's
links, a teammate's too, has **Show Details** first, which shows it over that work item's details, as
clicking its row under Where It Stands does. The window that links things suggests what's on the same branch, names the same
number or shares words with the title, and takes a pasted link to a pull request, a work item or a
session.

A work item's details on the Sprint page list what's linked to it, with what's known of each, under
**Where It Stands** ([Azure DevOps](#azure-devops)).

What you link or unlink stays in BriefBar: Azure DevOps, GitHub and Copilot never see it, so a policy
that requires linked work items still sees only Azure DevOps' own. Unlinking what Azure DevOps or
Copilot links hides it in BriefBar, until you choose **Show Hidden Links**. While it's on, Azure DevOps
reads the links of your pull requests and, while the sprint is on screen, of its work items, and the
Copilot source reads which pull request each session started from or opened, and, when a work item's
details show a session, the checkpoints and last words Copilot keeps in that session's folder, in
memory only. Only as a summary is written, or, for one ten minutes old or more, as you open it again, to
tell whether it's still current, Azure DevOps also reads each pull request's description and comment
threads, and each work item's details unless they're on screen, up to two or three GET requests for each,
and Copilot reads what was asked in each session and what it answered, from the session's log; they go to
the model that writes a summary with the rest, and BriefBar keeps none of it.

## Notifications

Azure DevOps posts notifications for what's new on your pull requests, and for the work you send to
Copilot, as it starts and when it ends, or, for work you send to one of the Copilot app's sessions, when
the session waits for your answer and when it's done ([below](#azure-devops)). Clicking one opens what it's about,
such as the comment or the run, in front of BriefBar: in Azure DevOps, or, for a pull request, in its
details in BriefBar's window, with **Open Pull Requests in BriefBar** on. With **Send Work to Copilot**
on, one about your pull request whose build failed, that has merge conflicts, or where someone
commented, replied, mentioned you or wants changes has **Fix with Copilot…** too, which opens the
Send to Copilot window with the fix's prompt ([below](#azure-devops)).

**Notifications Page**, in **Settings › Notifications**, lists what BriefBar notified you of on a page of
its own in BriefBar's window, right after the Overview, so you can see what you missed: a banner that
went away, a notification macOS didn't show, during a Focus or with notifications off for BriefBar,
and each update of a refresh that had more than its notifications show ("3 more pull request
updates", which opens the page). It's off until you turn it on. Each entry says what it means for
you, ✋, ✕ or ✓, when it came, and with a dot, that you haven't seen it yet. Click one to open what
it's about, as its notification would, but a pull request's right there in the window, in its details,
or right-click it for **Fix with Copilot…**, when its notification had it, or to remove it; **Clear All** empties the
page. The page shows only while it lists something. BriefBar keeps the entries for a day, or for 4
hours or 3 days (**Keep Notifications For**), in memory only: the page starts empty when BriefBar
restarts or updates.

## What each source shows

### Microsoft Teams

Each chat shows its newest unread message (with the sender in group chats), how long ago it arrived
and how many are unread; hover for the last few. Click a chat to open it in Teams at its oldest unread
message. Point at it, or give it the keyboard's focus, and click ✨, in its time's place, for a one-sentence summary
from Apple's on-device model.

Notification Center doesn't record what you've read, so BriefBar decides:

| A chat becomes | When |
|---|---|
| **Unread** | Teams posts a notification for a new message, while BriefBar runs or while it doesn't |
| **Read** | You open it from BriefBar, or choose **Mark as Read** or **Mark All Read** |
| | You read it in Teams: BriefBar reads how far you've read each chat from Teams' own data on your Mac (you can turn this off) |
| | You click or clear its notification in Notification Center |
| | Teams' dock badge clears, as it does once you've read everything in Teams (you can turn this off) |
| | Its newest unread message is older than **Keep Unread For** (1 day by default) |

Reading a chat in Teams reads it in BriefBar too, within a second or so, up to the newest message you
saw there; a message that arrives later is unread again. **Mark as Unread** in Teams doesn't make it
unread in BriefBar.

Reactions and channel posts aren't unread chats, so they aren't counted. Read chats stay under
**Recent** for a day.

Teams must post notifications for BriefBar to see them. Check that **System Settings › Notifications ›
Microsoft Teams** allows them, with **Show in Notification Center** on, and keep **Badge application
icon** on too: BriefBar watches Teams' dock badge to tell when you've read everything in Teams. In
Teams' own settings, under **Notifications and activity**, chat notifications must be on. Muted chats,
and messages that arrive while Teams' status is **Do not disturb** or while you're looking at the
chat, don't produce notifications. A macOS Focus is fine: notifications are still stored.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/menubar-teams.chats-dark.png">
    <img src="images/menubar-teams.chats-light.png" width="595" alt="BriefBar's Teams Chats menu-bar list, showing unread messages and on-device summaries">
  </picture>
</p>

### Azure DevOps

The item shows a symbol and count for each group you can act on: orange ✋ needs you, red ✕ failing,
green ✓ ready to complete, and, if you turn it on, teal 👁 to review. At the top of the list, a brief by
Apple Intelligence sums up the newest of each.

| Group | When |
|---|---|
| **Needs You** | Something new you haven't seen: a reply to your comment, a mention, a comment on your pull request, a review request, new commits since your vote, a reviewer who's waiting for you or rejected it, or a link to it someone sent you (if you turned that on). And comments you've seen that still wait on you |
| **Answered** | Something that needed you that you've since taken care of in Azure DevOps, such as "You approved · Dana sent this in Teams", until you've seen it in the list |
| **Failing** | Your pull request has a failed build or status check, merge conflicts, a merge Azure DevOps couldn't make otherwise (it failed, or a policy rejected it), or a build that expired. A failed build says where it failed, and its first error. And your merged pull request, when a pipeline that ran after it merged failed |
| **Ready to Complete** | Your pull request is approved, every person it requires as a reviewer approved, and every required policy passes (or it completes automatically) |
| **To Review** | Review requests you've seen but haven't voted on |
| **Waiting** | Your pull requests waiting for reviewers, a build or a requirement, and reviews you're waiting on the author for |
| **Done** | Completed or abandoned in the last day, and while the pipelines that run after it merged are still going or wait for an approval |
| **Idle** | Drafts, pull requests without activity for two weeks, reviews you've approved, and those you declined that you watch |

**Reviews you decline.** Decline to review a pull request in Azure DevOps and it leaves your lists, its mission
included, as one you're not on: it's back only while someone mentions you or replies to you there, or sends it to you
in a chat, and then in **Answered** until you've seen that you answered. New commits don't bring it back. To keep
following it anyway, watch it with **Watch a Pull Request…** in [Settings › Pull Requests](#settings): it stays in
**Idle** as **You declined**.

**Whose it is.** A pull request that isn't yours, one you review or one someone sent you, shows its author: their
initials, on a circle of a color that's always theirs, and their first name, such as **Jordan**. It's at the end of its
row's title line, beside its number on its card on the Board, on the Map and on My Work's Map, where a narrow card or
node shows only the circle, and before its mission in Up Next. Point at the circle for their whole name; VoiceOver says
it too, as **By Jordan Lee**. Yours show none.

**What's left.** Under each of your open pull requests, Idle's too, its last line says what Azure DevOps
still requires before you can complete it, from its blocking policies, its reviewers' votes and its merge,
the most pressing first: ✋ what you have to do, such as **Resolve 2 comments**, **Link a work item**,
**Publish the draft** or **Sam wants changes**; ✕ what failed, such as **Build failed** or **Merge
conflicts**; ↻ builds and checks still running; and a clock for what waits on others, such as **1 of 2
approvals** or **Waiting on Sam**, a reviewer it requires. Open comments that no policy requires resolving
are said too, without holding it up. What doesn't fit is counted, such as **+2**, and named in its tooltip,
and what the row's reason says already, such as **Merge conflicts**, isn't said twice. What's done, such as
**Build passed** or **Approved**, is in its details' **What's Left**. Point at the row for all of it, who
approved, which builds ran and where one failed. A person it requires as a
reviewer, whether a policy or someone added them, holds it up until they approve, as Azure DevOps does:
until then, it waits for reviewers. A team it requires counts as its policy says.

**Sort** the list with ↑↓ at its top, or the menu beside **Open in Azure DevOps** on the window's page:
**By Status**, in the groups above, or by when each was created, **Newest First** or **Oldest First**,
to follow many at once. By date, every open pull request is in one list, each still with its symbol,
what it waits for and what's left, and its time says how long ago it was created; Idle's, folded below
it, are in the same order, and Done's stay apart, the latest first. BriefBar keeps your choice.

**Each pull request's stage**, with **Pull Request Order** on in Settings › Pull Requests: a colored label opens each
row's last line, in the window, the menu bar's list and the Overview, and says where it is in its flow; point at it for
why, and who set it. **In
progress** while yours is a draft, or while the Copilot session that opened it still writes it, before anyone else has
voted on it; **Your review** once a session that wrote it finished, until someone else approves it, or when someone
asks you or sends it to you, or new commits come after your vote, also while Copilot's pre-review of it runs;
**Teammate's review** while it waits for others, or **Find a reviewer** when nobody else is asked; **Approved** once
the reviewers Azure DevOps requires approved yours, while it can't complete it yet, saying why, such as **Build
running**, or who approved it; **Can merge** once Azure DevOps says it's ready to complete and BriefBar saw what its
order puts before it merge; **Waits for another PR** while its order puts it after one that hasn't merged, or until you
retarget one still targeting the branch of one that merged; and **Merged**. Beside Can merge and Waits, a capsule says
where its order puts it, such as **After !4102**; on the window's Pull Requests page, every stage's row has it. BriefBar
works it out from Azure DevOps and
your Copilot sessions, as far as what it shows takes yours, and never moves one of yours back on its own: a failed or
expired build, conflicts, a merge Azure DevOps couldn't make, changes someone wants, and a Copilot session that writes
it or asks you something are marks on it, wherever it is, after why it's there, in its label's tooltip, **Maria
approved it · build failed**, and on its card. Only losing what its stage stands for moves it back: its approval, as when a push resets the
votes or Azure DevOps requires another reviewer, from Approved, Can merge or Waits back to Teammate's review; and Azure
DevOps' readiness while it's still approved, as when its build fails or expires, from Can merge or Waits back to
Approved. For that, BriefBar keeps how far each of yours got, for the Azure DevOps account you're signed in with, until
it merges, closes or is a draft again, or no list has had it for 30 days. With [agents](#agents) on too, the Copilot sessions that work on
your pull requests tell BriefBar their stages themselves, without you asking, such as Your review once they've pushed
their work, or Teammate's review once you tell them you've reviewed it: **‘Cart’ says it's ready**. The latest stage
set wins, yours or a session's, and the label's tooltip says who set it; where a session's replaced yours, **Put Yours
Back** is in its menu. What a session set counts only while the Copilot app lists the session, so a session you run in a
terminal sets none. Where a stage you or a session set decides it, its marks still show: **‘Cart’ says it's ready ·
build failed**. Click the label to pick
another, or the one it's in to keep it there until you change it, or **Finished My Review**, at the end of the line, or
under it in a narrow list, while you point at the row or it has the keyboard's focus, to send it to your teammates;
**Stage** in a row's **⋯** and right-click menus, and VoiceOver's actions, do the same. What you or
a session set holds until the pull request moves on: new commits, or a session that finishes writing it, end In
progress, and so does the session that set it finishing; a vote ends Teammate's review, and a Your review a session
set, someone else's on yours, and yours on someone else's, while a Your review you set lasts until you change it, as
does a session's that says the same after yours, once it pushed. A session's In progress shows over your Your review
only while it lasts. Otherwise, a stage a session sets after yours replaces it: **Put Yours Back** is there while the
session's lasts, and once that ends, yours goes too. Merging or closing it
ends any. **Let BriefBar Decide** forgets it, with a session's Your review that followed it, and **Undo**
puts back your last change. Approved, Can merge and Waits come only
from what Azure DevOps and its order show: nobody, you or a session, can set them. Its details show the whole track
under its heading, with its next step, such as **Finished My Review** or **Add Reviewers in Azure DevOps**. Stages
only label rows: groups, Needs You, counts, notifications and the brief stay as they were. On someone else's pull
request, Finished My Review takes it off your board until you vote in Azure DevOps, which is still yours to do, or
something new needs you there. Once you approve it, it's in **Approved**, saying **You approved it**, its card and its
node on the Map faded, with Approved's seal, never marked Next, until it merges or something new needs you there, such
as new commits; once you want changes on it, it's in **In progress**, saying **Waiting for Sam's changes**, but in gray,
as Waits is, rather than In progress's color, as it waits for its author, not for you.

**Up Next**, at the top of the window's page while [Pull Request Order](#settings) is on, says what's next for you,
whichever way you sort: a slot for each next step that's yours, in its stage's color, each with its first pull request
and how many it has. **Fix next** is what needs you, in any column: a session that asks you, then, while no session
writes it, a build that failed, then changes someone wants, then one of yours that needs a reviewer, as nobody's asked
to review it yet, saying what, and where it is, **Build failed · in Approved**, **Find a reviewer · in Teammate's
review**; one in Your review is still your next review too, whatever its build. **Your next review** is the one that has
waited longest, one that others build on counting as long as they've waited, as they can't merge before it. **Follow up
next** is one of yours in a teammate's review, to follow up with whoever hasn't reviewed it yet, saying who and how long
it has waited, since anything last happened on it, a push, a comment or a vote, **Waiting on Alex and Jordan · 20m**:
the earliest in its mission first, as later ones build on it. One that needs a reviewer, or a fix, is Fix next's
instead, and one a session writes waits. The mission you focus on comes first in each. What waits on Azure DevOps or
another pull request merging has no slot: the Board's columns keep it in their order, and completing a pull request is a
click in Azure DevOps. To choose which one a slot shows, such as a more urgent fix, click its title, **Fix next ⌄**, and
pick it from its pull requests, each with why it's there: it shows with ✎, as its card does on the Board, where Fix
next's comes first in In progress, unless it's in your order on My Work, where it keeps its place, Your next review's in
Your review, and Follow up next's in Teammate's review. BriefBar remembers it, for the Azure DevOps account you're
signed in with (one sent to you in a chat, in memory only), until that pull request moves on to another stage, or, for
Fix next, no longer needs you, merges or closes, or leaves your lists, as a review once its author completes it, and
stays away for half an hour while BriefBar runs with Pull Request Order on; then BriefBar chooses again. Back sooner, as
when someone wants more changes, it's still yours, and **Undo**, after you move its card, chooses it again, unless
you've since chosen another or let BriefBar choose. While it needs nothing from you, as while its build runs again, or a
session writes it, Fix next shows the next one meanwhile, and yours once it needs you again; one of yours that nobody's
asked to review still needs you, so it stays. Follow up next's waits the same way while Fix next has it, as when its
build fails. **Let BriefBar Choose**, in the same list, gives the slot back to BriefBar's order, meanwhile too. Click
one for its details; **2 more ›** shows the rest on the Board, and Fix next's, the next one's column. Click **Up Next**
to fold it, and BriefBar remembers. It changes no group or count.

By Mission, **List | Map | Board** offers the **Board**: a column for each stage, **In progress**, **Your review**,
**Teammate's review**, **Approved**, marked with a seal, **Can merge**, **Waits** and **Merged**; and first a
**Reviews** lane, for teammates' pull requests in none of your missions that you review or someone sent you, then a lane
for each mission with a card in a column you haven't hidden, its header naming your next steps in it, such as **Review
!4093** or **Find a reviewer: !4079**, then a lane for your pull requests in no mission. A teammate's pull request in
one of your missions stays in that mission's lane, showing whose it is. While nothing in the Reviews lane needs you, as
its pull requests wait for their authors' changes, or you approved them, it folds to a line that counts them, such as
**2 waiting for Sam · 1 approved**: click it, or Tab to it and press **Return** or **Space**, to show its cards, and
again to fold it. It opens by itself once one of them asks for your review again, such as with new commits since your
vote, and never folds while you search; the Map, beside it, draws them in a **Reviews** band, first too. A mission with
no card to show leaves the Board, though List and the Map still show it, such as one whose pull requests are teammates'
you finished reviewing, or were
abandoned, or, once you hide Merged, all merged. **Lanes: None** puts every card in one. A card shows its marks under
why it's there, such as **✕ Build failed** or **✋ Sam wants changes**, and, with [Show Links](#links) on, its links' capsules
beside its stage, as its row has them, such as the one for the Copilot sessions on it. A mission's header names the
repository its pull requests are in, or each of them, such as **payments-api and shop-web**, and in a lane with pull
requests of more than one repository, each card names its own after why it's there. Each column's first card wears **Next**, **✎ Next** where
you chose it, but In progress's, Merged's and Completed's, and in Teammate's review, Follow up next's, even below
others, such as those Fix next has; Fix next's wears **Fix next**, wherever it is. Right-click a card in In progress,
Your review or Teammate's review, or in To start on My Work, and choose **Make Next** to choose it for Fix next, Your
next review, Follow up next or Start next; in the other columns, BriefBar's order decides. Each column puts the mission
you focus on first, but In progress puts what needs you before it, and on My Work, To start and In progress keep the
order you put them in, lane by lane. Click a card, or press **Return** or
**Space** on it, for its details, or right-click it for its menu; drag it to another column of its lane, or click it, or
Tab to it, and press **⌘→** or **⌘←**, to change its stage, which says so with **Undo** at the top of its lane, even
once the card leaves the board. Drag one from **Waits** onto **Can merge**, or press **⌘←** on it there, to set it as
next to merge in its lane's mission, where it waits; in another mission's lane, it says where it waits. Where another
mission's order holds it too, it still waits, and its lane says what for, and where: the **Merge After** of its
**Mission** menu in that mission's lane, or of its card's with **Lanes: None**, takes that away; the Board doesn't set it
as next there too, which would only have it wait in the first again. Where its details cover the Board, in a narrow window or with
bigger text, ⌘→ and ⌘← move the pull request they show, or say under its stage why it can't move, but not from a page
over the details or a file's page; the card has the keyboard again once they close. While you drag, the columns that
take it light up, and those that don't say why: only Azure DevOps decides that a pull request is approved, can merge or
merged, its
order what it waits for, and someone else's pull request asks its own reviewers, so **Finished My Review** takes it off
your board instead, there and in its menus. A row's order capsule, such as **Next to merge**, clicked in another sort
shows its mission's lane, and a lane for each mission again if they were None. A line under the Board counts the pull
requests in your lists that aren't on it, such as others' you declined or finished reviewing, and **Show By Status**
lists them, then the missions and stories whose lanes it doesn't show: **3 more in your lists, and 1 mission with no
cards to show, aren't on the board**. GitHub's page, whose pull requests have no stages, offers List and Map, and shows
List where you chose the Board.

Click a column's title to fold it to a narrow strip, and click the strip to open it again: BriefBar remembers which you
folded or opened, and folding changes no stage. A strip shows its column's mark and count, and in each lane its name and
how many of the lane's cards it holds; a count is in a pill where something there needs you: a review waiting on you, a
pull request you can complete, or what Fix next would show you, such as a failed build, or one of yours that needs a
reviewer. A column with no cards folds by itself, and opens once a card arrives, unless you folded it. Where the window
is too narrow for every open
column, as with bigger text, BriefBar folds those you need least: **Completed**, **Merged**, **Waits** and **To start**
first, then those where you wait on others, the one that needs least from you first: **Can merge** while its pull
requests complete by themselves, **In progress** while nothing in it is yours alone, **Teammate's review**, and
**Approved** last. Never a column where it's your move, as **Your review** while a review waits on you, **Can merge**
while you can complete one, or **In progress** while it holds something only you are working on, with no session at it:
your draft, one of yours you set there yourself, or a work item you started, not a teammate's, which waits for its
author; nor one you opened yourself. Only past that does the Board scroll sideways. Right-click a title or
a strip for why it's folded, **Fold** or **Open**, and, once you chose, **Let BriefBar Decide**. While you drag a card, a
strip that takes it springs open as you hold the card over it a moment, as Finder's folders do; once you drop it, each
column folds as it would have, so one you folded keeps the card in its strip, counted, and its title flashes. **⌘→** and
**⌘←** move a card into a folded column too, even while its details cover the Board, and the column opens while a card in
it has the keyboard, so the next key moves the card on; VoiceOver says where it went. **Tab** goes to a lane's strip as
it goes to a card, and **Return** or **Space** there opens its column the same way, with the keyboard on its first card
in that lane. **2 more ›** in Up Next opens its column for the moment.

Hover between two column titles and click the **→|←** there, or choose **Join with** a neighbor in a title's menu, to join
those neighbors into one column, which saves room: the gap you click is the one that joins. BriefBar names the pairs it knows:
**Your review** and **Teammate's review** make **In review**; **Can merge** and **Waits**, **Ready**; **Merged** and
**Completed**, **Done**; and **Teammate's review** keeps its name with **Approved** joined to it, its approved pull
requests wearing Approved's seal. Others are named for what you joined: **Approved + Can merge**, or **In progress + In
review** for In progress joined to In review. A joined column holds each
stage's cards in turn, in their own colors, and folds and opens as one column, which stays open while it holds your move.
Its **←|→**, over its title's marks, or **Split** in the title's menu, splits it again. Right-click **Merged** or
**Completed**, which hold only history, to **Hide** it, and the lanes with no card elsewhere, such as finished missions':
a tab at the end of the titles, an eye over how many cards they hold, shows them again. **Tab** goes to it as it goes to
a strip, and **Return** or **Space** there shows them all.
The title's menu also has **Simple Columns**, five in one click: **To start**, **In progress**, **In review**, with
Approved, **Ready** and **Done**, or four on Pull Requests; and **Reset Columns**, each column back as it came. Both
let BriefBar decide which fold again. While you drag a card, a joined column springs open into its stages as
you hold the card over it, as a strip does, so that you drop it on one stage, the column the card is in too, so that it
can go from **Waits** to **Can merge** in **Ready**; ⌘→ and ⌘← still move a card a stage at a time. **Show Them** shows a
hidden column for the moment where its card is in one. Joining and hiding change no stage, count or Up Next slot, and
BriefBar remembers them, for both pages.

**My Work**, a preview, while **My Work Page** and Pull Request Order are both on in [Settings › Pull
Requests](#settings): Up Next and the Board leave Azure DevOps' Pull Requests page, which keeps List, Map and By Status,
for a page of their own, **My Work**, right before Pull Requests in the window. **Show**, under its title, offers **Pull
Requests**, the Board as it was; **+ Sprint Tasks**, which puts your sprint work on it too: what the Sprint page counts
as yours, done or not; and **+ All My Tasks**, which adds your open tasks and bugs outside the sprint, in your team's
project: from older sprints, later ones, iterations outside your team's sprints, or none. BriefBar remembers which.
Under the header, with either, a line counts yours outside the sprint, such as **5 tasks and 1 bug of yours aren't in
Sprint 42**, so that one left behind in an older sprint doesn't go unnoticed, and **Show Them** shows them: + All My
Tasks, with the Board at the first of them, which has the keyboard, its column opened for the moment if it's folded; or
it says **All your open tasks and bugs are in Sprint 42**. With no sprint going on, for a team you chose on the Sprint
page, it says how many are open instead. What hasn't started, with no pull request linked to it and no
task you sent to Copilot working on it, is in **To start**, a column before In progress; what has started without a pull
request, or has Copilot working on it, has a card of its own in In progress; what's resolved is in **Merged**; what's
done is in **Completed**, a column after Merged; and a pull request's card names the work items of yours it's for, such
as **Task 5112**, or **Task 5181 (Sprint 41)** for one outside the sprint, with the Board's other pull requests for it,
as a task changed in two repositories has, **Task 5152 with !4116**. A work item's card says why it's there: **New**, **Active · no pull request yet**, **New · Copilot
works on it**, **Resolved** or **Closed**, or, when its pull request isn't on your board, what that is: **Sam's !4120**,
a teammate's; **#412 on GitHub**, linked in BriefBar; **!4120 merged · task still open**, in Merged; or **!4120 can't be
read**. An abandoned pull request counts as none, and the card says so, as in **New · !4118 abandoned**. Of several, one
on your board wins, then one that's active, merged, can't be read, then abandoned; the card names the others after it,
but those abandoned, two at most, then how many more, as in **Sam's !4120 · !4122 merged**. A pull request of yours that merged
stays in Merged until it's out and your work on it is done, its card saying what it waits for: **Production waits for
approval** or **1 pipeline running**, while BriefBar follows its pipelines after the merge, or **Task 5112 still open**.
Then it's in Completed, as one with none of your work on it is once it's out. Completed keeps your sprint's done work
all sprint, and a pull request's card for as long as Done lists it; done work whose pull request is still in Merged is
on that card. Each column counts its cards: a pull request's once, with the work items it names. BriefBar puts work
items with their pull requests only through [Show Links](#links)' links, never by their states, so + Sprint Tasks offers
to turn it on until it is; and it doesn't read Azure DevOps' links from a work item to a GitHub pull request, so that
work stays in To start. A work item's card goes in its story's mission's lane; for a story in the sprint whose pull
requests aren't on your board, in a lane of the story's own, which folds to its header once that work is all resolved
or done, as a finished mission's lane does, saying what it holds, such as **1 merged · 2 completed**: click that, or
press **Return** or **Space** on it, to show the lane; otherwise with your pull requests in no mission. A story's lane
whose work is all in columns you hid leaves the Board, as a finished mission's does; the Sprint page still shows it.
With + All My Tasks, those outside the sprint come after the sprint's, each card saying where it is: its sprint, such as
**Sprint 38**, or **No sprint**. Stories, features and epics assigned to you outside the sprint aren't shown; a story of
yours in the sprint whose tasks of yours are outside it has no card of its own then: those tasks are its work. Click a
card, or
press **Return** or **Space** on it, for its details, beside the Board as on the Sprint page, or right-click it for its
menu. It moves by itself, as the work does in Azure DevOps or a pull request is linked to it, and, with **Make Changes
in Azure DevOps** on, as you move it, which sets its state (**Set your work's state**, below); otherwise
dragging it, ⌘→ and ⌘← say so instead.
On My Work, **2 more ›** scrolls the Board to its column, opened if it's folded, a pull request's mission in its details
shows its lane, and **Show By Status** shows Pull Requests by status. To start, Completed and work items' cards are only
on the Board, and in Start next: stages, Up Next's other slots, groups, counts and what agents are told stay as they
were. While My Work shows + Sprint Tasks or + All My Tasks, BriefBar reads your sprint, as it does for the Sprint page,
and your open tasks and bugs in its team's project, through Azure DevOps' Assigned to me query; with + All My Tasks, also
the pull requests linked to them.

**The Map.** My Work's **Board | Map**, in its header, shows the same cards as a graph of what holds what: each pull
request, and with + Sprint Tasks or + All My Tasks each work item of yours with no pull request on the Board, is a node,
and so is each **step**, work with no pull request or work item yet, such as API tests, monitoring, enabling it in
staging or in production, or announcing it. They go in columns from left to right: **Done**, what merged, closed,
resolved, completed or was marked done; **Now**, what nothing still open holds; then **Then**, **Later** and on, a wave
at a time. Uncheck **Done**, at the top of the Map, to leave out what's done, with a band that has nothing else: it says
how many it leaves out, such as **4 left out**, and the Board still shows them. Where the page is too narrow for all of
a graph's columns, as with a card's details beside the Map, the graph folds to fit it: the columns that don't fit go on
below, as text wraps, and a line from one row of columns to the next wraps round, down and back to its start. A line
goes from what comes first to what waits for it: solid where a pull request is stacked on its branch, or where you or a
session said so, and dashed where an order says so, as on the Pull Requests page's Map. Lines run only from the nearest
of what holds each, so a step that waits for everything before it doesn't draw a line from each; hover a node to light
up all it waits for and all that waits for it. A pull request's node names the work items of yours it's for, such as
**Task 5112**; a work item's starts with its state, as a task's line on the Sprint page does, a menu of the states it
can be put in with **Make Changes in Azure DevOps** on (**Set your work's state**, below), and is dashed and gray until
it starts; and a step's has a circle that marks it done, and ✨ where a session added it. **By Mission**, beside it,
draws a graph for each of the Board's lanes, under its header: the Reviews lane's, first, a mission's, with its next
steps, a story's, and what's in no mission, with what its cards are joined to in other lanes, dimmed, naming where they
are. **All** draws every graph together, their columns lined up, each named by the lanes its cards are in, then a grid
of what no line joins, under **Not connected**, as wide as the page.

Edit it as you go, as an order doesn't always say it right: drag from a node onto what waits for it to draw a line,
across graphs too, which joins them; click a line, then **Take Away**, for one that's wrong; right-click a node for its
card's menu, with **Waits For**, which lists what it waits for, checked, and what it could, **Add Step After…** and **Hide
on Map**, for one that isn't your focus now: it leaves the Map, but not the Board, Up Next or any count, and a line that
went through it is dotted, saying so in its node's tooltip. **+ Step**, in a band's header or above All, adds a step on
its own; a step's menu has **Rename…**, **Mark Done** and **Delete Step**. Every change has **Undo**, at the top of the
Map, and only the Map changes: no order, stage, Up Next slot or count, and nothing in Azure DevOps but what you link
there, below. A band's **1 hidden**, or All's, lists what you hid, with **Show** for each and **Show All**.

**Dependencies in Azure DevOps.** With + Sprint Tasks or + All My Tasks, the Map draws the dependencies Azure DevOps
links between work items, predecessors and successors, solid, on the cards of their pull requests where they have one,
as BriefBar reads them with the sprint's links; a line Azure DevOps links all it stands for has a blue link mark at its
middle. With **Make Changes in Azure DevOps** on, a click on a line offers **Link in Azure DevOps**, which links the work
items it stands for, each later one a successor of each earlier one: a work item's node stands for that work item, a
pull request's for the work items of yours it names, such as **Task 5112**, but where you or a session said the line of
one of them, for that one only, and a step for none. One it links all of offers **Unlink in Azure DevOps** instead, and
right-clicking a line offers the same. **Link 3 Lines in Azure DevOps…**, at the top of the Map, links every line it
draws that Azure DevOps doesn't link yet, once you've seen them listed. Each says at the top of the Map how it went,
with **Undo**, or why it stopped, with **Try Again** for the rest. **Take Away** still changes only the Map: Azure DevOps
keeps its link.

**Parents and related work.** The Map shows the parents Azure DevOps gives your work, as Show Links reads them, as high
as **Parents**, at the top of the Map while Azure DevOps gives your work any, says: **Stories**, as it starts, shows a
task's story; **Features** that story's feature too, **Epics** that feature's epic, and so on up your team's backlogs,
as it names them, such as **Key Results** and **Objectives** where it has those; **All** goes on to the top of each
chain, past your team's backlogs too; and **None** leaves them out, and BriefBar reads no more of them. Each is a node
of its own, a wave after all that's part of it, as a parent waits for its children to close, joined to each by a lighter
line, which says so, such as **User Story 5160 is part of Feature 5190 · In Azure DevOps**. A parent the Board has is
its own card, one a pull request names is that pull request's card, and the Map adds a node for up to 30 others. One
that isn't yours shows only with **Others' work** on, faded and outlined dashed, as others' work is; without it, the
line goes on past it, to the next parent up that shows. A story whose tasks are all done still has its node while it's
open, and with **Done** off, a parent that's done leaves the Map, as anything done does. Parents' lines change only in
Azure DevOps: a click on one offers no **Take Away** or **Link in Azure DevOps**. With + Sprint Tasks or + All My Tasks,
work that Azure DevOps links as Related sits together in a faint dashed box, which keeps its rows to itself across its
columns: By Mission, a box keeps to its band, and All draws related work as one graph, whether a line joins it or not.
Hover a node for what it's part of, what's part of it and what's in its box, such as **Part of Feature 5190** or
**Related in Azure DevOps: in a box with Task 5104**. BriefBar never changes a parent or a Related link.

**Others' work.** Check **Others' work**, at the top of the Map, to see a teammate's task that's holding yours: faded,
outlined dashed, with whose it is, such as **Task 5122 · Alex · Active**. It shows the open work items the Board doesn't
have that your work waits for, as Azure DevOps or a line you or a session drew says, what those wait for in turn, and
those that wait right after yours, at most 30, in the band of what they're joined to; one that's done holds nothing back
and doesn't show. It shows the parents that aren't yours too, as high as **Parents** goes, and counts them with the rest.
Without it, your work that waits for one still goes a wave on, and a line through it is dotted.
**+ Task**, in a band's header or above All, adds a work item to the Map: one of the sprint's, anyone's, or of yours
outside it, found by its ID or by words of its title or whom it's for, or any other by its ID, which BriefBar asks Azure
DevOps for. It shows whatever Others' work says, until **Remove from Map** in its menu. **Waits for a Task…**, in a
node's menu, adds one with its line: the node waits for it. A click on one shows its details; with **Make Changes in
Azure DevOps** on, its state, at the start of its node, in its right-click menu and in its details, is a menu of the
states it can be put in, as your own work's is, for one in your team's project (**Set your work's state**, below).

**At a glance.** Under its title, a node says in a line of its own what you'd otherwise open its details for: a pull
request's **Merge conflicts**, how many of its comments are left to resolve, such as **2 to resolve**, who wants
changes, such as **Sam wants changes**, or else who approved it, such as **Priya approved** or **2 approved**, green
once it has the approvals it needs, its builds or checks that failed or expired, such as **Build failed**, and
**Draft**; a work item's state, the hours left on it, such as **3 h left**, and, for one of yours outside the sprint,
where it is, such as **Sprint 41** or **No sprint**. Each shows only where it applies, in that order: red where
something's wrong, orange where it waits on you, as comments a policy wants resolved on yours do, and gray otherwise.
Hover one for all it says, such as which build failed and where. Where they don't all fit, the last of a pull request's
show only their symbols and how many. A node with nothing to say stays as it was, and its graph leaves room under it.
**At a Glance**, at the top of the Map, checks or unchecks each of them; a work item's while the Map has your work, or a
work item you added with **+ Task**.

**✨ Ask Copilot**, in a band's header or over a graph of All, has a Copilot session work out what waits for what there:
**Ask** one of the mission's sessions, or **a Fork** of it, so that its own work goes on as it was, with Send Work to
Copilot on; or **Copy a Prompt for a New Session**. The prompt lists what's there, with links, and what waits for what
now, and asks the session to read the code and the work, find what's missing, the steps left too, and tell BriefBar with
its tools; as it does, the Map shows it, with which session told it, and you can change any of it. Sessions can do the
same whenever you ask them what waits for what, with agents on.

A graph of more than 60 cards and steps shows as a line that offers the Board instead, with its steps, which the
Board doesn't show, in a grid below it. Search shows only the cards that
match on the Map too, and **2 more ›** goes to the Board. BriefBar remembers Board or Map, By Mission or All, Done,
Parents, Others' work and At a Glance, and keeps the cards and steps you hid, the steps and lines you and sessions added or took
away, and the work items you added, in its preferences, by reference and the names you give steps, never a title, until
you change them, choose **Forget All Orders…** or turn Azure DevOps off; a step done two weeks ago goes on its own.

**Search.** On My Work, type in **Search by ID or name**, at the end of **Show**'s row, or press **⌘F** to get there,
and the Board shows only the cards that match, in the lanes that hold one: each word you type has to be in a card's
number, such as **5112** or **!4102** (or **#4102**), its title, its mission's name, or its story's ID or title, in any
case. A pull request's card also matches its repository, such as **shop-web**, and its branch; the work items of yours
it names, and any other [Show Links](#links) links it to, by type, ID and title, so **Task 5112** finds its pull
request's card even with Show: Pull Requests; and the names of the Copilot sessions Show Links links it to, so a
session's name finds the pull requests it works on. A work item's card matches the pull requests it names, with their
repositories, and the sessions linked to it or to them. A link you paste to a pull request, a work item or a Copilot
session, or a session's ID, finds just its card, the card that names it, or those the session works on. With a pull
request's card that matches, the Board shows the other pull requests for the same work item too, faded, such as a task's
pull request in another repository: **!4115** shows **!4116** too. They're related, not matches: VoiceOver says so first,
and the field counts them apart, **1 card · 1 related**. Each column counts what it shows. While you search, no lane
folds; a column with a card that shows opens, even one you folded, a column you hid shows while it holds one, and the
rest fold; what you fold or open meanwhile lasts until you clear the search, and the Board is then as you left it. Up
Next stays as it is. **Return** takes the keyboard to the first card that matches, past those related, and **Escape**
clears the search, then leaves the field. Moving a card in your order moves it only past the cards that show. BriefBar
keeps what you search for only while the window shows My Work, never in its preferences.

**Your order.** On My Work, put the work you do yourself in the order you want to do it, in each lane: drag a card up or
down in **To start** or **In progress**, where a line shows where it goes; or click it, or Tab to it, and press **⌘↑**
or **⌘↓**, the page following it; or right-click it and choose **Move Up**, **Move Down** or **Move to Top**, under
**Your Order**, dimmed where it's first or last already. VoiceOver offers them as actions, and says where it is then,
such as **2 of 5 in To start**. A card moves only within its column and lane: dragging a pull request's card to another
column still changes its stage, as ⌘→ and ⌘← do, and the other columns keep the Board's order. A lane has one order
across both columns, so a task keeps its place once it starts; a story's lane keeps it once the story's first pull
request makes it a mission, and **Lanes: None**'s one lane has its own. Until you move a card in a lane, it keeps the
Board's order; your first move there puts all its cards in your order as they show, work that comes later goes to the
bottom of its column, and work that merges or completes leaves it. **Reset Order**, in the same menu, puts the lane back
in the Board's order at once: the backlog's for work items, BriefBar's for pull requests. BriefBar keeps your order in
its preferences, by reference, never a title, for the 50 lanes you ordered last, and forgets it when you choose **Forget
All Orders…** in [Settings › Pull Requests](#settings) or turn Azure DevOps off: nothing goes to Azure DevOps, whose
backlog keeps its order.

**Start next**, with + Sprint Tasks or + All My Tasks, is Up Next's last slot on My Work, since starting comes after
what needs you to finish: the work item in To start to start next. Your sprint's come first, in its backlog's order, as
the Sprint page lists them; then, with + All My Tasks, once none of the sprint's is left to start, yours outside it, in
the Board's order, each saying where it is, such as **New · Sprint 41**, but for those in a later sprint, as one you
moved to the next, which come last, the nearest sprint's first. In a lane you put in your order, its work comes in your
order instead, in the places the lane's work holds, so that between lanes, the backlog's order still decides, and the
sprint's still comes before yours outside it, a later sprint's last, wherever you put them. It's marked with To start's
dashed ring, in its gray, and its work item wears **Next** on the Board, on a line of its own above the card's number.
Click **Start next ⌄** to choose another, or right-click a card in To start and choose **Make Next**: it shows with ✎
until BriefBar quits, first in its lane's To start too, unless it's in your order there, where it keeps its place, as
Fix next's does in In progress; it waits while that work item isn't in To start, and **Let BriefBar Choose** gives the
slot back to that order. Click the slot for the work item's details, or right-click it for its card's menu; **2 more ›**
shows the next on the Board, with the keyboard on it, its column opened for the moment if it's folded.

**Set your work's state.** With **Make Changes in Azure DevOps** on, in [Settings › Pull Requests](#settings) (off by
default), move a task, story or bug of yours, in the sprint or, with + All My Tasks, outside it, to another column of
its lane on My Work's Board: drag it there, or click it, or Tab to it, and press **⌘→** or **⌘←**. BriefBar sets its
state in Azure DevOps, as you, so that your team sees your work there too: **To start** sets it to **New**; **In
progress**, or any column after it up to **Waits**, to **Active**, though its card shows in In progress, as started work
with no pull request on your board does; **Merged** to **Resolved**, where its type has a resolved state, as bugs and
stories have in the Agile process; and **Completed** to **Closed**. Each is the first state of that kind its type has in
your team's process, as your team's backlog configuration maps them, so that it may be **To Do**, **In Progress** or
**Done** instead. ⌘→ and ⌘← go to the next column, past Merged for a type with no resolved state. Once Azure DevOps has
it, however long that takes, its card shows where its new state, its pull requests and Copilot's work put it, keeping
the keyboard after ⌘→ or ⌘←, which show the column it goes to for the moment if you hid it; the line under **Show** says
what changed, with **Undo**, as on the Sprint page, or why it didn't, with **Try Again** where it may help. Its
right-click menu has **State** too, with every state its type has, which VoiceOver offers as actions while no change is
on its way; on the Map, so does the state its node starts with, as a task's circle does on the Sprint page: click it to
close the task, or set it active. So does any other work item in your team's project that the Map shows, wherever you
open it: someone else's, or one you added with **+ Task**, from the state its node starts with, its right-click menu,
which has **Show Details** and **Open in Azure DevOps** too, and its details, as on the Sprint page, though it's in an
earlier sprint, or none; not one in another project, whose process may give it other states. A key that finishes the
last work in a story's lane, or a finished mission's, keeps that lane open, with the card and the keyboard on it, until
you fold it. As you drag it, a column that wouldn't change it says why: another lane; one whose kind of state it's in
already, such as To start for one still New while Copilot works on it; Merged for a type with no resolved state;
anything while another change is on its way, or with the setting off, which says how to turn it on; and, with no sprint
going on, whose team's process says what states a type has, your work outside it, which says to change its state in
Azure DevOps. A task of yours outside the sprint that you close leaves **+ All My Tasks** once BriefBar reads your work
again, as it lists only what's open. BriefBar sets a state only as you move a card or choose one: not when you send a
task to Copilot, nor when a pull request is linked to it.

**Move a task to a sprint.** With **Make Changes in Azure DevOps** on, in [Settings › Pull Requests](#settings) (off by
default), a task or bug of yours outside the sprint, on My Work with + All My Tasks, or on the Sprint page's All My Open
Work, moves to your team's current sprint or its next: click where its card says it is, such as **Sprint 41 ⌄**, or right-click the card, or Start next, and
choose **Move to Sprint 42…** or **Move to Next Sprint…**; a long sprint name wraps there rather than being cut.
BriefBar asks first, saying where it is, where it goes, with the next sprint's dates, and that it changes its iteration
in Azure DevOps, as you; it changes nothing else of it. For the next sprint, BriefBar reads your team's sprints, with
one request, only as you choose it, and keeps them in memory for an hour, unless a move there fails; it says so when
your team has none after the current one yet, and reads them again next time. A task already in the next sprint, such as
one you just moved there, isn't offered a move there. The card goes where the work item went at once, and BriefBar reads
the sprint and your work outside it again. A line under **Show**, or under the Sprint page's header, says what it did,
staying in sight as you scroll the page, with **Undo**, which moves it back without asking, until you dismiss it, move another, the work item moves some
other way, you quit, or turn the setting off; meanwhile Undo heads its card's menu too. A move goes only as whom
BriefBar read the work item as, and only while BriefBar still reads it where it was when you chose to move it, as it
goes too, once Azure CLI gave it a token; it sends where it was with where it goes, so if someone moved it meanwhile,
Azure DevOps refuses it. If the sprint ends, or you choose another team, before you confirm, it doesn't move. The line
says why one didn't happen, with **Try Again** where trying again may help, and BriefBar reads your work again to show
where it is. A work item in an area your team doesn't own stays off its sprint's board even there, as BriefBar changes
only its iteration. With the setting off, where a card says it is tells how to turn it on; with no sprint going on,
nothing moves.

**Suggested splits**, with Apple Intelligence on: when a mission's pull requests look like they've become different
pieces of work, such as an unrelated fix or a tooling change among a story's feature, a box under the mission's header,
in the List, on the Map and in its Board lane, suggests splitting it. It says which pull requests keep the mission, with
its Focus and the name you gave it, and where the others go: to a new mission of your own, with the name it suggests,
for two or more; out of missions for one; or into the mission you split off it before. Click a number for that pull
request's details. The button says what it does, such as **Split in Two**, **Split in Three** or **Take Out !4120**, and
does it as one change of yours, with **Undo**; **Keep Together** keeps the suggestion away until something new has been
in the mission for three hours: a pull request, a work item or story one is for, or a session that opened one; not one
that merges, closes or leaves, a next you set, a title alone, Show Links or Copilot turned off or on, or a read that
fails for a while; time offline or asleep doesn't count. Undo counts as Keep Together, and so does a session's order
that takes back what a split moved, even one told while BriefBar was closed, so the two don't undo each other.
Meanwhile, **Suggested Split…** in the mission's **⋯** shows it again. A session's order takes back what a split moved
once it puts one of those after one that stayed, or the other way round, so a split never cuts its lines; their rows
say so, and **Put Yours Back** puts all of them back at once, without that line. Apple Intelligence never splits a
mission itself, and nothing moves until you click. It looks at a story's mission, a session's order and the pull
requests opened under a session, with three open Azure DevOps pull requests or more, never a chain, a stack or a mission
of your own; pull requests that merged or closed, GitHub's, those you changed, there or in another mission, and those
another session's order names too, stay where they are, and related ones, such as stacked ones, stay together, and a
story's mission, or a session's pull requests, keeps two open ones at least. It's often quiet, as it suggests a split
only where it's clear, and a split applies whole: to take part of one, Keep Together, then **Move to Mission**.

**Click a pull request on the window's page** to see its details beside the list, without leaving
BriefBar, or over it when the window is narrow: where it stands and since when, its branch and who wrote
it, and **✨ Summarize**, with the actions beside it (below); **What's Left**, as its row's last line says it, with what's
done too, each item saying when it's **Your
turn**, and taking you to its merge conflicts, comments, builds or reviewers; the files that conflict with
its target branch, while it has conflicts (below); its comment threads, by file, in the order
its change lists them, those on the pull request itself first, and in each file the ones that wait on you
first, the resolved ones behind **Show Resolved**; the files its change touched (below); its builds and
checks, what failed first, with where a build failed and its first error; who reviews it, which reviewers
it requires and how each voted; and, with [Show Links](#links) on, the work items, Copilot sessions and
pull requests linked to it, which open in the details too, one of your pull requests with the same details
as its own, **‹**, **⌘[** or **Esc** going back. **↗** opens the pull request in Azure DevOps, at the
comment that needs you, as **Open in Azure DevOps** in its menu does, and ↗ on a thread or a build opens
that one; **⋯** has the row's menu, with Copilot's actions while Send Work to Copilot is on, and **Copy Branch Name**,
to check it out. The details
show what BriefBar already read, and read nothing more but the code that comments are on, its files and
which files conflict (below), and showing them sees the pull request, as opening it does: while they show it, what was new in
its threads stays new, and where it was, rather than folding away as you read it, until you remove it from
Needs You. Drag their left edge to make them wider
or narrower: BriefBar keeps the width, separately from the Sprint page's details, and double-clicking the
edge brings back the usual one. **✕** or **Esc** closes them.

**One click to what you'd look for in menus.** Beside ✨ Summarize, **Open in Copilot** opens the pull request's
Copilot session (below) in the Copilot app, or **Continue in Terminal** goes on with a task BriefBar runs with the
Copilot CLI, as the session's line's **⌄** does, not while Copilot works in it. With Send Work to Copilot or Show
Links on, **Open in VS Code** opens the folder that session works in, such as its worktree, in the editor or terminal
you opened one in last, and its **▾** lists the others on your Mac, from VS Code, Cursor, Windsurf, Zed, Rider,
WebStorm and JetBrains' other IDEs, Xcode, Sublime Text, Nova and BBEdit to Terminal, iTerm, Ghostty and Warp, with
**Copy Path**; **Open in Finder** shows what's in the folder. To review a pull request in the whole window, **Fill the
Page** makes its details cover the list, its parts as wide as reads well, and the pages and files you open from it too,
until you close them or click **Show the List**, or a file's **⤡**; it's there while the details are beside the list,
which they cover already in a narrow window.

**Open a pull request from anywhere else** and its details show here too, at the comment or the run it's
about, or, for a review you're asked for or one that waits on its author for the changes you asked for, at
its **Reviewers**, where your vote is: from the window's **Overview** and its brief, the **Notifications** page, and the **Pipelines**
page, whose **Your Pull Requests** cards show the run you click, or the first that failed, and **After
Your Merges** the run that failed or waits; from a link to it, or a task you sent to Copilot about it; and, as pages over a work item's details on the Sprint page,
the same details for each of your pull requests, the way there in their header, such as **Bug 5110 ›
!4091**. Opening it in BriefBar sees it, as opening it in Azure DevOps does. In the menu bar's list, widgets
and notifications, a click opens a pull request in Azure DevOps, unless you turn on **Open Pull Requests in
BriefBar** in **Settings › Pull Requests**: then those show its details in BriefBar's window too, at what it's
about, while a window shows the Pull Requests page. Either way, its menu has both: **Show in BriefBar**, or
**Show Details** in the window, and **Open in Azure DevOps**, which opens it where its row does, at the comment
that needs you or the run after its merge, from the Pipelines page's cards too. With VoiceOver, the details
take you there too, every time: to the thread, the build or check they point out, or the heading of the part they go
to, such as **Comments** from What's Left, rather than their title.

**Its Copilot session.** With Send Work to Copilot on, a line under the heading, in its details and on its
page over a work item's, names the Copilot session the pull request's work goes to, why it's its, and how it
stands, in its state's color, such as **Copilot · ‘Retry backoff’ · on its branch · Finished 1d ago**: the
session you chose for it; else its last task's; else the session of the work item's task that opened it;
else the Copilot app's session that Copilot recorded with it, that told BriefBar it's working on it or opened
it, that you linked to it with Show Links, or
that's on its branch. When two of those go with it as well as each other, the line asks **Which session is
this pull request's?** instead of guessing, and its work goes to the one you choose. One whose log only has
a link to it may have opened it, but that's a guess, so it's offered in the line's menu, never chosen for
you. Click the line to see the session's page in the details, with Show Links on, or else to open one of the
app's sessions in Copilot; while it waits for your answer, the line is orange, and a click opens it in the
Copilot app, where you answer it. While Copilot works in it, or in its checkout, for a task BriefBar sent,
nothing more goes there until that's done. **⌄** says first how work would get there, as the Send to Copilot
window would send it: with the Copilot CLI, for a task BriefBar runs; or in the Copilot app, where BriefBar
sends the prompt itself with [Send Prompts to Copilot Sessions](#agents) on, or copies it for you to paste.
It opens the session in Copilot, or **Continue in Terminal** for a task BriefBar runs with the Copilot CLI;
with Show Links on, **Show Details** shows its page, and **Ask…** opens it with a field to ask the session where it
stands, or anything else, aside ([Asking a session where it stands](#asking-a-session-where-it-stands)); and, under **Use for This Pull Request**, lists the sessions that go with it, each with why and how it
stands, the app's other sessions, and **New Session**: the one you check is where the pull request's work
goes from then on, in the Send to Copilot window too, until a task starts on it in another session, or, with
Updates from Copilot Sessions and Show Links on, another session starts telling BriefBar it's working on it. **Let
BriefBar Choose** goes back to BriefBar's choice. BriefBar reads the Copilot app's sessions for the line only
while the details show in a window you can see: as they come on screen, then every ten seconds. Without Send
Work to Copilot, the line shows only the sessions Show Links links to it, to look at, and BriefBar reads only
the folder the one it names works in, the same way, to open it from beside ✨ Summarize.

**Each comment thread shows as its reviewer saw it in Azure DevOps.** A thread on code shows the lines it's
on, with a few around them, as they were in the update it was made on: their numbers, before and after the
change when lines were removed, what was added in green and removed in red, and the lines it's about marked in
your accent color. Select the code to copy it, without the numbers. A long line scrolls sideways rather than
wrapping, and while the details are beside the list, **⟷** makes them wide enough for it. When the file
changed after the comment, the thread says **The code changed since this comment**, or that it may have when
BriefBar can't tell, with **↗** to see what changed in Azure DevOps. Each comment shows in full, formatted as
it was written, with who wrote it and when; in a thread of more than three, the first and the latest show, and
**Show 2 more comments** shows the rest. Each thread says how it stands, **Active**, **Resolved**, **Won't
fix** and so on, and who it waits on: **Waits on you**, or someone else, such as **Waiting on Sam**, for
whoever the latest comment mentions, or else whoever has to answer; when the latest comment mentions you, it's
your turn. BriefBar reads a thread's code only as it comes on screen, in a window you can see, and stops if
you scroll past it first or minimize, hide or cover the window; it keeps it in memory only, while the details
show that pull request. VoiceOver reads the code a line at a time, with each line's number, whether it was
added or removed, and whether the comment is on it. When it can't show a thread's code, such as a file that
isn't text, it says why in a few words, with **↗** to see it in Azure DevOps, and, when reading it again may
help, as when you were offline, **↻** to try again.

**Mark a thread as read, and show only the active ones.** A thread that waits on you has **✓** beside its **Waits on
you**: **Mark as Read**, which its right-click menu and VoiceOver's actions have too. It doesn't wait on you anymore, up
to its latest comment, so its pull request leaves Needs You once nothing else there does, and a newer comment in it waits
on you again. It's BriefBar's own, like what you've seen: nothing goes to Azure DevOps, and it works without Make Changes
in Azure DevOps, on your pull requests, the ones you review and the ones sent to you. Its chip and dot go at once, and the
thread stays where it is while the details show its pull request; **Mark as Unread**, in its right-click menu, puts it
back until they show another. A new comment in a resolved thread, such as a bot's note that it updated the description,
waits on you only until you've seen it (**New since you last looked**, its chip's tooltip says), and since the details
keep it as it was while you read, Mark as Read is how to end that before you close them. **Active | All**, beside
**Comments**, chooses which threads show, in every pull request's details and on their files' pages, and BriefBar
remembers it: **All** shows every thread, the resolved ones folded, and **Active** only those whose status is active or
pending, as What's Left counts them, without the closed, fixed, won't fix and by design ones, even one that waits on you,
or those without a status, saying how many it leaves out, such as **4 closed or resolved comments hidden**, with **Show
All**. A thread you're taken to, as from a
notification, shows either way. What's Left, Needs You and the lists count every thread all the same.

**Ask Copilot about a comment.** With Send Work to Copilot on, each open thread ends with
**✨ Explain** and **Fix**, side by side, in the comments and on its file's page. Each opens a small composer under the comment, rather than a window: a field for
what you want in your own words, where it goes, and its button, which Return presses, so a plain explanation or fix takes
two clicks. One composer is open at a time, and each keeps what you wrote until you send it, while BriefBar runs, in memory
only, as a reply does: as you open another, go to a page over the details or a file's page and back, where the same
thread's composer has it too, or look at another pull request; a file's page closes the one that was open, so **‹**
comes back to where you were rather than to it. The same composer open in two windows shows what you write in either.
Turning Send Work to Copilot off, or someone else signing in to the Azure CLI, forgets it. **Explain** asks the session
that worked on the thread, or else the pull request's own (its Copilot session, above), what you want to know, or else
why you got the comment: why the reviewer wrote it, what they want, how the code relates, and a few ways to address it,
with what each would change. The answer shows under the comment, a long one's first dozen or so lines until **Show More**,
with **↗** to the session. It's asked aside, in a copy
of the session's conversation that the Copilot CLI makes with no tools and deletes after, so it changes no file and the
session's history stays as it was; it sends the conversation, with the comment and its code, to GitHub Copilot, as one
premium request, and needs the Copilot CLI 1.0.95 or later. Once it answered, **Ask More** follows up on what it said,
and **Fix** takes the answer along (**Include the answer above**), so you can say which way, such as "the second way,
with 45 seconds". Without a session that goes with the pull request, Explain has nobody to ask, and says so. When the CLI
can't ask aside, or doesn't have the session, the thread says why, and **Ask in the Session** sends the question to the
session as a prompt instead, the way Fix sends its own, where it stays in the session's history. **Fix**, on your own
pull request, has Copilot address that thread alone, as you say in **Tell Copilot how (optional)**, which it quotes as
yours, then build and test; it doesn't commit, push or reply, and the thread leaves Needs You as with Fix Comments,
below. Check **Push and reply once it's fixed** to have it then do what **Push & Reply** does, in the same turn: commit,
push the branch (never with force), and reply on the thread and resolve it, as you. Like Push & Reply, it commits all the
session changed, so other fixes there that you haven't pushed go too, without a reply, though you had one fixed again in
another session since, as does what an earlier fix there changed and didn't push, because it was sent to push and reply
and didn't, failed or was stopped, or, in a fork of a busy session, is still under way, and, in a fork, what it has of
the session it forked, and, for a fork of a fork, of each before it. The composer names those as you send it, as the
Send to Copilot window does, but not a fix whose line you cleared, and, for a fork, only when BriefBar made it; a fix
still waiting for its turn there, or copied for you to paste, changed nothing yet, so it names what the one before it
changed. When it changed nothing for the thread, it
doesn't commit or push, but replies why, and leaves the thread active.
It goes as a Push & Reply goes, with the same checks, below, so it doesn't wait in a session of the Copilot app that's
running a turn: BriefBar says to send it once that's done. A new session, or a fork the Copilot CLI makes, that it
starts is named for it, **Fix, Push & Reply: !4102 Add retry with backoff**. Once it's sent, it's Copilot's to finish:
turning off **Send Work to Copilot**, or quitting BriefBar, doesn't stop it, and it still pushes and replies; **Stop**,
below, does. The box stays as you last left it, for the next Fix or Fix All. A comment can suggest a change, which shows
as **Suggested change**: **Apply ‹name›'s suggestion as written** has
Copilot make it as it's written, and is checked when the suggestion is the thread's last word. Where it goes is one
**▾** away: the session that worked on the thread, if one did, else the pull request's, first and chosen; for a fix, a
fork of it, with its history, in a worktree of its own, while it stays as it is, which goes first while one of
BriefBar's tasks is busy, and a new session; then the other sessions that go with the pull request, and the rest of the
Copilot app's. Each says how a prompt would get there, with the CLI or in Copilot, to paste when BriefBar can't send it
itself, or that it's busy, and the composer says what happens once you send it, as the Send to Copilot window would send
it ([below](#sending-to-a-session-thats-already-there)). **Edit the Whole Prompt…**, last in **▾**, opens that window
with it, for the whole prompt, the model and more. **Fix All**, at the top of the comments, is Fix Comments, through the
same composer; it says **Fix 1 Comment** when others wait on someone else, which it leaves, and has the same box, which
has it reply on each thread it fixed. Once Copilot works on a
thread, a line above its buttons says so, in its state's color, with since when and the step it's at: **Copilot is
explaining this in ‘Retry backoff’ · 1m**, **Fixing this in a fork of ‘Retry backoff’ · 2m**, **Fixed in ‘Retry
backoff’, not pushed** or **Couldn't fix it in ‘Retry backoff’**, with what Copilot said under it, such as why it
couldn't; click it to see the session. A fix sent to push and reply says **Copilot is fixing this in ‘Retry backoff’, to
push and reply**, then, once its turn is done, **Fixed, pushed and replied in ‘Retry backoff’** when the session pushed
a commit of its own, as git tells in the checkout it works in; when it didn't, as when it changed nothing for the
thread, or stopped before it pushed, as when the tests still failed, the pull request was retargeted, completed or
abandoned meanwhile, or someone else pushed first, **Done in ‘Retry backoff’, but not pushed**, with what Copilot said
under it. BriefBar tells once, as the turn ends, so a push since, from anywhere, doesn't change it, and its notification
says the same. One of BriefBar's own tasks, named for what it does, is called a task there,
**Fixed in the ‘Fix Comments’ task, not pushed**. Sent with **Send to Session** or **Send to a Fork**, BriefBar's
extension in the session tells BriefBar how its turn goes, and what Copilot said as it ended, so the line follows it
however long that takes, and a notification says when the session waits for your answer and when it's done, failed, or
stopped by something else than you, such as the session closing or autopilot reaching its limit; none comes when you
stop it. Otherwise, as for a prompt you paste, when you send a
session something else before it's done with what you sent it, BriefBar can't tell from the session which of them ended
how, so the earlier thread says **Sent to ‘Retry backoff’ · see the session** instead, as it does once a session hasn't
finished in twelve hours, such as one that waited overnight for your answer, or once the extension that sent it stopped
before it said. A line's **⋯**, or its right-click menu, has what it allows:
**Stop**, while Copilot is at it, which stops one of BriefBar's tasks, or the session's turn in the Copilot app, or shows
the session to stop it there when BriefBar's extension in it can't; **Try Again**, for a fix that failed or stopped,
which sends it again with the same words, pushing and replying or not as it did, to where it went, or, when it can't go
just as it did, opens it there for you to check and send, saying why; once BriefBar restarted, or for a thread Fix All
took on, whose words it doesn't keep, it opens Fix going there for you to write and send, with **Push and reply once
it's fixed** as that fix had it, which stays as you last left it for the next fix; and **Clear**, which
lets the line go. **Fix** waits while Copilot fixes the
thread. Once fixes are done, of comments or of a build
(below), a bar at the foot of the details, or of a pull request's
page over a work item's or another pull request's, says what's ready, by what it fixed, **2 fixes ready in ‘Retry
backoff’** or **1 fix and the conflicts' resolution ready in ‘Retry backoff’**, which takes you to what they fixed,
with **Push & Reply…**, which opens the Send to Copilot window to commit them, push, and reply on the threads they
fixed, from that session, or **Push…** when they fixed no comment; they stay in the bar when Push & Reply fails or is
stopped, to try again. A fix sent to push and reply that fails or stops isn't in the bar, since it may not have fixed
anything: **Try Again** sends it again; nor is one that wasn't pushed, since it may have replied: **Fix** it again. Push & Reply commits all that session changed, so a comment it fixed before that Push & Reply
doesn't list says **Pushed from ‘Retry backoff’, without a reply**, and stays so after a later push fails; so does one
fixed before a fix sent to push and reply that pushed, from that session or from a fork of it made since, which has the
session's changes, but a fork with the CLI only the conflicts' resolution, which its task committed; and so does a fix
sent to push and reply that wasn't pushed, once a later push from its session, or from a fork of it made since, takes
it along. What's Left says
**Copilot's on it** while Copilot fixes, or pushes, its comments, a build or its conflicts, whether with one of
BriefBar's tasks or a prompt to one of the Copilot app's sessions, and **Copilot asks you** while that session waits for
your answer in the app. **Esc** closes a composer, then the details; closing a composer while it sends calls the send
off, unless the session has it already. VoiceOver hears what becomes of each, once, though it shows in two windows, or on
two rows of a build that two policies run.

**Reply and set a thread's status.** With **Make Changes in Azure DevOps** on, in **Settings › Pull Requests** (off by
default), each thread on an open pull request ends with **Reply** and its status, in the row with Explain and Fix, in
the comments and on its file's page. On a pull request that's completed or abandoned, or that left your lists and
BriefBar doesn't read anymore, a lock takes their place: point at it, or ask VoiceOver, to hear why. One sent to you in
a chat leaves your lists once you've seen it, but BriefBar still reads it while it's open, so you can still reply there,
and what you do shows; its heading says so. **Reply** opens a field under the thread, in place, as Explain and Fix do,
one at a time with them: write in Markdown, Return starting a new line, then **Reply**, or ⌘Return, sends it to the
thread in Azure DevOps, as you, and **Reply & Resolve**, or ⇧⌘Return, sends it and resolves the thread; on a resolved
thread, **Reply & Reactivate** reactivates it. ✕ or Esc closes the field, and what you wrote stays, until you send it,
while BriefBar runs, in memory only; the keyboard's focus goes back to **Reply**, as it does once your reply is sent,
unless you've moved on to another composer meanwhile. **Resolve**, beside Reply, resolves the thread, and **Reactivate**
reactivates a resolved one; its **▾** has the statuses Azure DevOps' own menu offers, **Active**, **Pending**,
**Resolved**, **Won't Fix** and **Closed**, and **By Design** for a thread that has it already. A status changes at
once, without asking, since the same menu sets it back; a thread's right-click menu has Reply and its statuses too. The
thread shows what you did as soon as Azure DevOps answers, as it answered, and stays where it is in the details while
they show that pull request, however it stands now, as pages open over them and you come back, and on its file's page;
once they show another, or close, or you go back from its page, it shows where it stands, with the resolved ones once
you resolved it; then BriefBar reads the pull request again, so Needs You, What's Left, the brief and the counts follow:
a thread you replied to, or resolved, doesn't wait on you anymore. When it can't, the thread says why in a sentence,
such as **Azure DevOps says you may not reply here**, **You're offline**, for a pull request that's completed or
abandoned, when the thread was deleted meanwhile, or when someone else signed in to the Azure CLI since, which sends
nothing as them, with what may help, such as **Try Again** or **Sign In…**; a reply that didn't go keeps what you wrote,
in its field, and one that Azure DevOps didn't answer in time is read again before you send it twice. **Fix Grammar**,
in the field, corrects your reply's spelling, grammar and punctuation, and only those, in the language you wrote it in,
keeping your words, your Markdown, and your code, links and @mentions, which the model never sees; when a model does
more, such as translate your reply or answer what it asks, it suggests nothing, and says so. It uses Apple Intelligence,
on this Mac, free, unless you choose a Copilot model in its **▾**, from those summaries offer, which BriefBar remembers:
each fix is then one premium request, and sends your reply's text to GitHub Copilot, through the Copilot CLI. It shows
the correction under the field, what it changes marked, with **Use It**; once you use it, **Undo** puts back what you
wrote. It never changes your reply without you, and never sends it. Where Apple Intelligence is turned off or can't run,
it says so, with **Choose a Model**. The demo changes only its own made-up pull requests, and sends nothing.

**Edit or delete your comments.** With **Make Changes in Azure DevOps** on, a comment you wrote, on an open pull
request, has **⋯** at the end of its line, with **Edit** and **Delete…**, which its right-click menu has too, before its
thread's, and so do VoiceOver's actions on it: not someone else's, nor a comment Azure DevOps added for a code change.
**Edit** opens what it says in place of it, in a field like Reply's, its @mentions as the names they show, which go back
as mentions: **Save**, or ⌘Return, saves it in Azure DevOps, as you, and it shows as soon as Azure DevOps answers, with
**· Edited** after when you wrote it; **Cancel** keeps it as it was, and forgets what you changed. **✕** or Esc closes
the field and keeps what you changed, as for a reply, and so does opening something else: it stays while BriefBar runs,
until you save it or cancel. If the comment changes meanwhile, in Azure DevOps or another window, your edit says so once
BriefBar has read the change, with all of what it says now, and **Save** is dimmed, since it would replace that without
you seeing it: **Start Over** (⌥⌘R) puts what it says now in your edit, in place of what you wrote, and **Save Anyway**
(⌥⌘Return) replaces it with your edit. If you haven't changed anything, your edit just shows what it says now instead.
**Fix Grammar** is there too, as in a reply. **Delete…** asks first, under the
comment, saying that Azure DevOps deletes it, as you, and that it can't be undone: **Delete** deletes it, and
**Cancel**, or Esc, keeps it. Azure DevOps keeps a deleted comment, marked deleted, and doesn't show it, and deletes its
thread once none of its comments is left, so the comment leaves its thread at once, and the thread leaves the details
then. After each, BriefBar reads the pull request again, as after a reply. While a comment is open to edit or delete,
its thread's comments don't fold, and once it closes, the keyboard's focus goes back to its **⋯**, or to **Reply** once
it's deleted. When an edit or a deletion can't go, the thread says why, as for a reply, such as **Azure DevOps says you
may not edit this comment**, **You're offline**, or until when Azure DevOps asked BriefBar to slow down, with **Edit…**,
**Try Again** or **Sign In…**; an edit that didn't go keeps what you wrote, and one that Azure DevOps didn't answer in
time is read again before you save or delete it twice. The demo changes only its own made-up pull requests.

**Spelling.** In your reply, and in a comment you edit, the Mac checks your spelling as you type, in the languages
your Mac uses: it underlines the words it doesn't know, and a right-click on one suggests others. It never corrects
anything by itself, though, nor makes quotes curly or dashes long, nor replaces text, so your code, links and @mentions
stay as you type them, whatever your Mac's settings for them, even as they change; and it leaves grammar to **Fix
Grammar**.

**See and change a pull request's tags.** A pull request's tags show under its heading in its details, after its branch
and who wrote it, as a work item's details show its own, in the order of their names: those of your pull requests and
the ones you review come with the lists BriefBar reads anyway, and those of a pull request sent to you or that you watch
are read on their own, one request, as its details show on screen. With **Make Changes in Azure DevOps** on, while it's
open, **✕** on a tag removes it, and **Add Tag**, after them, opens a field. As you type, it suggests the tags you added
in that project, the latest first, then those on the pull requests BriefBar read there, the most used first, but the
pull request's own: the tag that's what you typed first, then those whose names start with it, then those with a word
that does, such as `eu` in `deploy-eu`, then those that have it anywhere, ignoring letter case. What you typed, when
it's none of them, is a new tag, last; the best match is chosen as you type, and VoiceOver says which as it
changes, not again at each key as a new tag grows; but nothing is
when the pull request has that tag already, which the field says; as its tags change while the field is open, as when
someone else adds one, the same one stays chosen, or nothing, when it's the one they added. **↑** and **↓** choose
another, **Tab** completes the one chosen in the field, without sending anything, and **Return** adds it, or what you
typed, and the field stays open for another; **Esc** or its **✕** closes it, and it's one at a time with Explain, Fix
and Reply. BriefBar remembers the tags you add, up to 20 for each project, in its settings, to suggest them, until you
turn the setting off. It doesn't suggest from Azure DevOps' own list of a project's tags, which it shares with work
items and can hold many thousands, more than one request can read in time. The tags show what Azure DevOps answered, as
it spells the tag in that project, as soon as it answers, and BriefBar reads them again, for anyone else's change
meanwhile. Nothing asks first: after you remove one, **Undo**, under the tags, adds it back, until you change them
again, dismiss it or close the details, or someone else adds it back. When it can't, a sentence under them says why,
such as **Azure DevOps says you may not change this pull request's tags**, **You're offline**, or that the pull request
is completed, abandoned or no longer in your lists, with **Try Again** where trying again may help, or **Sign In…** when
the Azure CLI isn't signed in. Without the setting, or on a pull request that's completed, abandoned or no longer in
your lists, they show without ✕ or Add Tag, and the tag glyph's tooltip says why. The demo has made-up tags, such as
`deploy-eu`, `deploy-us` and `hotfix`, changes only those, and sends nothing.

**See the whole change, file by file.** Under the comments, **Files** lists the files the pull request
changes, folder by folder as Azure DevOps' Files page lists them, a click on a folder folding it: each with
what happened to it, added, edited, renamed or deleted, how many lines it adds and removes, and how many
comment threads are on it, the open ones in your color while one waits on you; a file that changed in more
places than BriefBar lines up exactly, as a lock file of packages can, says about how many, **~+1249 −1249**,
and its page says why. Once you've looked at the
pull request before and it changed since, the menu beside **Files** shows only what changed since you last
looked. Click a file to see its changes in place of the details, as their trail says, **!4102 ›
PaymentsClient.cs**: what changed, with three lines around each change and the rest folded, **⌃ 20**,
**⌄ 20** and **All** unfolding more; its comment threads under the lines they're on, the resolved ones
folded to a line; and, above, those on the whole file, and those on an earlier version that Azure DevOps
didn't follow to this one, with the code they were made on. **‹** and **›**, or **⌥⌘↑** and **⌥⌘↓**, go to
the files before and after it, **4 of 9** lists them all, and **⌃⌘↑** and **⌃⌘↓** go through its open
comments, on to the next file's, from a bar that stays at the top as you scroll. While the details are
beside the list, **⤢** makes them fill the page,
for long lines, until you go back to the details or click **⤡**, which ends **Fill the Page** (above) too. A file that isn't text, or is longer than
1 MB, says so, with **↗** to see it in Azure DevOps, as **↗** on each file's page does. A file's comments
open its page too, with **🔍** beside its name in the comments, at the first of them, or **Show in Its
File's Changes** in a thread's menu, at that one, in all of the change, whatever **Files** shows. **‹**, **⌘[** or **Esc** go back to the details, at the
file's row, or at the comment it opened from; a pull request's page over a work item's details shows its
files the same way, **Bug 5110 › !4091 › Rounding.cs**. BriefBar reads which files changed as **Files**
comes on screen, and each file before and after the change, one file at a time, as its row comes on screen,
to count its lines, or as you open it, and keeps them in memory only, while the details show that pull
request.

**Click a build that failed** in a pull request's details, or **Build failed** in What's Left, to find out why
without leaving BriefBar: it opens under its row, as it does when the pull request opens at it from elsewhere, such
as the Pipelines page, and only then does BriefBar read its run. You see its stages,
where it failed, from its stage to its task, and whether it's the change's doing: that it built an older commit
than the pull request's latest, that it passed on the very same commit before, so it may be flaky, that it
passed on this commit before the target branch changed, or that the pipeline's latest run on the target branch
failed too or passed, each opening the run it names. Then its errors, the tests that failed, with what each said,
all of it with **Show More** when it's long, and its stack trace when you ask, and the last lines of the failed
step's log, which you can select and scroll sideways, all of the 200 BriefBar read with **Show All**. **Open Run**,
**Open Log** and **Open Tests** open the rest in Azure DevOps. A build that's still going opens the same way, to show
its stages as they are and what it runs now. **↻**, beside
when it was read, reads it again, as BriefBar does once it finished or runs again, or once someone pushes to the
pull request or retargets it; it keeps what it read in memory, so opening it again soon after reads little. When it
can't read it again, what it read stays, with why, unless the run ran again since, or it's gone or no longer yours
to read.

**Ask Copilot about a failed build, where you read it.** With Send Work to Copilot on, a build that failed has
**✨ Explain the Failure** and **Fix** under where it failed, above **Open Run**, and each opens a small composer in their
place, as a comment's do: your words, where it goes, one **▾** away, and its button,
which Return presses. **Explain the Failure** asks the Copilot session that worked on the build, or else the pull
request's own, what you want to know, or else what failed and why, and whether it's this change, a flaky test, the
target branch or the build's infrastructure, from what BriefBar read of the run: where it failed, its errors, the tests
that failed with what each said, the last 40 lines of the failed step's log, and what tells whether it's this change.
Its answer shows under the run, asked aside as a comment's is, so nothing changes; **Ask More** follows up on it.
**Fix**, on your own pull request, has Copilot reproduce the failure and fix it, as you say in **Tell Copilot how
(optional)**, building on the answer if you like, in the pull request's session by default, a fork of it, a new
session or another; it doesn't commit, push or touch pipelines. The build then says what Copilot does about it, in its
state's color, above its buttons while it's open, under its name while it's closed, such as **Copilot is fixing this
build in ‘Retry backoff’ · 2m** or **Fixed in ‘Retry backoff’, not pushed**, with what Copilot said once it's done; and,
closed, that a session is explaining it, with **Stop**, or answered, with **Show**, which opens it. The fix counts in the
bar at the details' foot, whose **Push…** pushes it, or **Push & Reply…** with comments' fixes; a rerun, or a push, that
passes ends it, and so does a run that fails after its push, for you to fix it again.

**See which files conflict.** When Azure DevOps says a pull request has merge conflicts, its details list them
right under **What's Left**, whose **Merge conflicts** takes you there: each file that conflicts with its target
branch, and what each branch did to it, such as **Changed on both branches**, **Changed on rename-order-status,
deleted on main**, or **Renamed to order-statuses.md on rename-order-status, and to docs/orders/states.md on main**.
One someone resolved in Azure DevOps, which hasn't committed it yet, says so. Click a file to see what the pull
request changed in it, as from **Files**, and **‹** comes back; a folder, or a file in a folder, where the other branch
has a file, opens in Azure DevOps. **↗** opens the pull request in Azure DevOps, to resolve them there. With Send Work to Copilot on, under them, **✨ Explain** asks the session that worked on the pull
request why its files conflict and how it would resolve each, aside, as for a comment, until someone pushes to it or
retargets it, and, on your own pull request,
**Resolve** has Copilot merge the target branch in and resolve them, as you say in **Tell Copilot how (optional)**,
through the same composer in place, where it goes one **▾** away. Its prompt, and that of **Resolve Conflicts with
Copilot…** in the pull request's menu while its details show it, lists the files and how each conflicts. It may commit
the merge, but doesn't push: once it's done, **Push…**, in the bar at the foot of the details, does. A line
under them says what Copilot does about them, such as **Copilot is resolving the conflicts in ‘Rename the order status
enum’ · 2m** or **Resolved in ‘Rename the order status enum’, not pushed**, until they're gone, or the pull request
targets another branch: a resolution of the old ones isn't offered to push, or to resolve them in, once it conflicts
again. BriefBar reads which files conflict with
one request as the details show a pull request with conflicts, in a window you can see, and again once its branch or
its target moves, and keeps them in memory only, while the details show that pull request.

**Needs You** is what waits on you, and a dot marks what's new. Opening a pull request from BriefBar, its
details in the window, or **Mark as Seen**, sees it: what's new moves on until something new happens, but
a comment that waits on you, such as a reply to you, a mention or a comment on your pull request, stays
there and in the menu bar's count, no longer marked new. It leaves once you reply in its thread or the
thread is resolved, once you mark the thread as read in the pull request's details, once you send the comments
to Copilot with **Fix Comments** or **Push & Reply**, or when you choose **Remove from Needs You** in its menu
(right-click it, or its **⋯**); anything after that needs you again. A pull request without activity for two weeks goes to Idle, as
before. The first time, only the last three days count as new, and each account you sign in to the Azure
CLI with has its own. Notifications announce new replies, mentions, comments, review requests, votes, new
commits, failed builds, pull requests that become ready or complete, and, after you merge one, a pipeline
that fails or waits for an approval, all of them passing, or one canceled; and, for a prompt about a pull request
that you send to one of the Copilot app's sessions with **Send Prompts to Copilot Sessions** on, that the session
waits for your answer, then how its turn ended ([below](#in-the-github-copilot-app)). Clicking one opens the
comment, or the run, it's about: in Azure DevOps, or in the pull request's details in BriefBar's window
with **Open Pull Requests in BriefBar** on. The first time, BriefBar finds the organizations where you have pull
requests; **Organizations** in its settings changes them.

**Watch a Pull Request…**, in **Settings › Pull Requests** and Azure DevOps' gear menu, follows a pull
request you're not on, such as one your team was asked to review, by its link: it's listed as if you
reviewed it, under **To Review** as **Watching**, with replies and mentions needing you there as on any
review, until it closes or you stop watching it (right-click it, or **Watched Pull Requests** in either
place). Once you vote on it, you're its reviewer.

**Pipelines after your merges.** When a pull request of yours completes, BriefBar follows the pipelines
that run on its merge commit, and the ones those start, such as a deployment, for as long as Done keeps
it. Its row says how they're going ("Merged into main · 2 pipelines running"), moves to **Failing** if
one fails, saying where, and to **Waiting for approval** while a stage waits for one; the Pipelines page
lists them under **After Your Merges**. **Follow Pipelines After You Merge**, in **Settings › Pull
Requests**, turns it off.

**Pull Requests Sent in Chats**, off by default, lists a pull request as needing you when someone
sends you a link to it, in Teams, Slack, an email or any other app, as "Dana sent this in Teams",
even if you're not on it. In Teams, only chat messages count, not channel posts or reactions, and
emails from Azure DevOps itself don't count. It reads the notifications that every app posts to
Notification Center, keeps only the links, with who sent them, in which app and when, never the
messages but those that name a pull request by its title alone, below, and needs Full Disk Access,
like Teams. Right-click the pull request to open the message. A
link needs you until you open the pull request from BriefBar, vote or comment on it, it closes, or a
week goes by. BriefBar keeps the links in memory only, so after it restarts, it finds only those whose
notifications Notification Center still has (for Teams, about a couple of days' worth), and one you'd
opened but not voted or commented on needs you again.

A pull request's title as Azure DevOps shows it, "Pull request 123: Retry with backoff", counts as a
link too: it may be all that a link pasted into Teams leaves in its notification. A title doesn't say
which organization the pull request is in, so it counts only while **Organizations** has just one.
And as a title is easily mentioned in passing, **Check Titles**, under **Pull Requests Sent in Chats**
in **Settings › Pull Requests**, first asks a model whether the message asks you to review it, and
leaves the pull request out only when it says no: **Apple Intelligence**, on your Mac, for free, the
default, which lists titles without asking where it can't run; a model through GitHub Copilot, which
gets the message, at a premium request for each, and for each again after BriefBar restarts; or
**Off**, which lists every title without asking. Links are listed without asking. BriefBar keeps the
messages that name a pull request by its title alone, and what the model said of each, in memory only.

**Sprint** shows your team's current sprint at a glance: how much is done, how many days are left and
where your own work stands, then each story and bug with its tasks, in **In Progress** (when they, or
any of their tasks, have started), **Not Started** and **Done**. Tasks without a story in the sprint
are in a card of their own, and your avatar has a blue ring. **Just Mine** shows only yours, and the
team menu shows another team's sprint. Its widget and menu-bar item list your own work; in the list,
its title opens this page, and **Open Task Board** the sprint's task board in Azure DevOps.

**Another sprint.** The page's title, such as **Sprint 42 ⌄**, is a menu of your team's sprints, the latest at the top:
those to come, the one going on and the four before it, and the rest under **Earlier Sprints**, each with its dates.
**‹** and **›** after the title, or **⌥⌘←** and **⌥⌘→**, show the sprint before or after the one shown. Another sprint
shows as the one going on does, Just Mine too, with its stories, bugs and tasks by where they stand, which you open and
change as you do the current one's; its summary says **Sprint is over**, with how long it ran, or when it starts, such as
**Starts in 5 days**, and **↗** opens its task board. **Back to Sprint 42**, beside **Everyone** and **Just Mine**,
brings back the one going on. Which sprint shows is the page's own, in memory only: starting BriefBar again, choosing
another team, or signing in as someone else brings back the one going on, which the sidebar, the widgets, the menu bar
and My Work always show. With no sprint going on, the menu and **‹ ›** go from today. Until your team's sprints are
read, the menu says so, or why they couldn't be.

**All My Open Work**, at the top of the same menu, shows your open tasks and bugs in every sprint of your team's
project, and in none, as Azure DevOps' Assigned to me query finds them, with the sprint's: how many are in progress and
to do, with the hours left, and where they are; then a section for each place, the sprint going on first, then each
sprint that's over, the latest first, its name and when it ended in orange, as what's left of yours there was left
behind, then each sprint to come, the soonest first, then **No Sprint**. In each, your tasks are under their story or
bug, as on the sprint's board, with a card of their own for those whose story isn't known, and each bug of yours has a
card of its own. A story none of whose open tasks is anyone else's lists its closed tasks too, crossed out, with how
many of its tasks are done, as yours are all that's left of it. Done work isn't shown. **↗** opens your work items
assigned to you in Azure DevOps. With **Make Changes in Azure DevOps** on, a task or bug of yours outside the sprint
moves to it, or to the next, from its right-click or **⋯** menu, as on My Work ([Move a task to a
sprint](#azure-devops)).

Click a story, bug or task to see its details beside the board, without leaving BriefBar: its state,
who has it, its description, acceptance criteria or repro steps, its fields, its tasks and related work
items, its attachments and its discussion. Its parent, its tasks and related work items open the same
way, and **‹** goes back.

With [Show Links](#links) on, the details start with **Where It Stands**: the pull requests, their
pipelines and the Copilot sessions that go with the work item, what needs you first, each saying where
it stands in a sentence. Under its title, **Waiting on** says who it all waits on, you first, such as
**you, to complete !4091 · Copilot, on task 5103**; click the title to fold it to just that line. Click
one, and its page shows what's known of it, right in the details: for one of your pull requests, the same
details as on the Pull Requests page, with what's left, its comment threads, builds and checks, and
reviewers, and how it's linked to the work item; for another, its reviewers and their
votes, its open comments and the ones waiting on you, conflicts, and each build or check that ran on it,
with where a failed one failed; a Copilot session's question or plan, and what Copilot recorded of its
work as it went: the story so far, a line for each of its checkpoints, what it did, what's next, and
what it said last, with what else is linked to it, such as a pull request's sessions. The header shows
the way back, such as **Bug 5110 › !4091**, and **‹**, **⌘[** or **Esc** goes back. A pull request in a
card's links, its capsule or **Links** when you right-click it, or in the **⋯** of the details, opens the
same way, with **Show Details**, a teammate's too, rather than only in Azure DevOps. BriefBar doesn't
write or reword any of it: Copilot's notes show as Copilot wrote them, and nothing more is read from
Azure DevOps for it.

Turn on **Summaries** in **Settings › Links & Summaries**, under Show Links, or with **Turn On…** where Where It
Stands offers them, and, once something's linked to a work item, opening its details writes a few lines on
where it stands at the top of Where It Stands: a headline, the next step and whose it is, and a few
points, a bullet each, on what reviewers asked and whether it's answered, what Copilot did and said is
left or risky, what's blocking, and where what was built differs from what the work item asks, never what
the rows say already. For it, BriefBar reads more of each thing than its row shows: the work item's description and
comments, each Azure DevOps pull request's description and comment threads, and what you asked in each
Copilot session and what Copilot answered, so you needn't open them or ask a session what it did. As the
details open, its card shows at once, "Summarizing in a moment", with **Not Now**; two seconds later it
starts writing. One that's still current shows again as it was; once something it summed up changes, it
says **Out of date**, and what changed, and **↻** or **Summarize Again** writes another, as opening it
does once that summary is ten minutes old, saying so first, with **Not Now**, while the one before stays
on screen until the new one's ready. With **Writes** set to
**Only when you ask**, it waits for **✨** instead; if you turned summaries on before **Writes** came,
that's what you keep until you change it.

Unless you choose a model, Claude Haiku 5.5 writes it through Copilot when the Copilot CLI is installed,
and Apple Intelligence on your Mac when it isn't. In the picker, you can choose any model through Copilot,
from Claude Haiku 5.5, the cheapest, to Claude Opus 5.5, the most capable, which costs the most: it gets
those details through the Copilot CLI, one request on your Copilot plan, at the model's rate, each time
one's written, and the card says so as it opens. Or choose Apple Intelligence, free: it needs Apple
Intelligence on and ready, uses no Copilot requests or subscription, and never Private Cloud Compute,
but it can take less, so it reads a shorter cut of each thing, and, being a small model, it often gets
details wrong, even in short histories. Neither gets tools, so it can only write. The card says
when it was written, and its tooltip by which model and from what. When one can't be written, it says
why and what would help: Apple Intelligence isn't available or the item is too long, the Copilot CLI
isn't signed in, the model isn't on your plan (**Choose Model…**), or your premium requests ran out; one
that couldn't be written again keeps the one before. When Apple Intelligence can't write one, BriefBar says
why and never tries Copilot instead.

The lists have it too, when you ask: point at a pull request or a Copilot session, in Azure DevOps',
GitHub's or Copilot's list, or give it the keyboard's focus, and **✨** takes its time's place, or right-click it for
**Summarize** with
the model you chose. Its summary shows under its row, as a chat's does, from what's known of it and
what's linked to it: its headline, what's next, and the first three lines of its points; **Show More**
shows all of them. **✕** hides it, and **Show Summary**, in its menu, shows it again without writing
another. A pull request's or a session's page writes the same summary as it opens, as a work item's
details do. Widgets never show one.

**Open in Azure DevOps**, or **↗** at the top of its details, as on a pull request's, opens the work item there,
to change it; right-clicking it on the board does too. Drag the details' left edge to make them wider, to read a long description or summary, or
narrower again: BriefBar keeps the width, as far as the window has room for it beside the board, and
double-clicking the edge brings back the usual one. In a narrow window the details cover the board,
until **✕** or Esc closes them. Clicking one of your work items in the Sprint list or widget opens its
details here, in BriefBar's window.

**Open its session or its pull request.** A work item's Copilot session and its pull request are a click away: in its
right-click and **⋯** menus on the board, in its card's and its node's menus on My Work, and beside **Open in Azure
DevOps** in its details. **Open in Copilot** opens
its session in the Copilot app: a task you sent it, or a session [Show Links](#links) links to it, directly or through
its pull request; for a task BriefBar runs with the Copilot CLI, it's **Continue in Terminal**, once Copilot is done in
it. **Show Pull Request** shows its pull request over its details, as Where It Stands does, with **Open in Azure DevOps**
there. With two or more, each is a menu of them. Without Show Links, only the tasks you sent it are known.

**Change its state.** With **Make Changes in Azure DevOps** on, in [Settings › Pull Requests](#settings) (off by
default), a task's state, the circle at the start of its line, and a story's or bug's, on its card, are menus, and so
is the state in a work item's details: choose **New**, **Active**, **Closed** or another of the states its type has in
your team's process, and BriefBar sets it in Azure DevOps, as you, and shows it at once. **State** is in the right-click
and **⋯** menus too. The states are those your team's backlog configuration maps, which BriefBar reads for the board
already; **Removed** isn't offered, since it takes a work item off the board: remove one in Azure DevOps. It changes
only from the state BriefBar read it in: when someone changed it meanwhile, Azure DevOps refuses it, as it does a
change its process doesn't allow, and the line under the Sprint page's header says why, with **Try Again** where it
may help. Once it changed, the line says so, with **Undo**, which sets it back while it's still in that state. On My
Work, moving its card to another column on the Board sets its state too, and its node on the Map starts with the same
menu ([My Work](#azure-devops), **Set your work's state**).

**Pipelines** shows the pipelines that ran after your merges, then the pipelines you pin, from any of
your projects: how each one's latest run is going stage by stage, where it failed, and how its recent
runs went. **Add Pipeline** searches a project's pipelines by name or number, or takes a link to a
pipeline or to one of its runs, which pins the pipeline showing that run's branch; a pinned pipeline's
menu shows only one branch's runs, moves it, or unpins it.

Both start in BriefBar's window only, and read Azure DevOps only while something shows them on screen:
the window's page while it isn't minimized or hidden behind other windows, a widget that isn't
covered, a menu-bar item or its list. The pipelines after your merges are the exception: they're read
with your pull requests, so that you hear when one fails. Click a pipeline or a run to open it in Azure
DevOps, a work item to see its details, and a pull request, or one of its runs under **Your Pull
Requests**, to see its details on the Pull Requests page.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="images/window-azureDevOps.sprint-dark.jpg">
    <img src="images/window-azureDevOps.sprint-light.jpg" width="800" alt="The Sprint page in BriefBar's window: rings for the tasks done and the days left, your own work, then each story in progress as a card with its tasks">
  </picture>
</p>

**Send Work to Copilot**, in **Settings › Send to Copilot** and off by default, hands a sprint's work item to Copilot on
your Mac, the way you'd ask Copilot yourself, with your sign-in, tools, MCP servers and instructions: to a new session
in the GitHub Copilot app, where you can follow and steer it, or to the
[Copilot CLI](https://docs.github.com/copilot/how-tos/copilot-cli), which works on its own. Point at a task
and click ✈︎ to see the prompt, which you can change, and choose where it starts, the model, how hard it
thinks and the repository the change goes in, then **Send**. Or right-click a task to send it right away,
with your model or with the one for easy work.

**In the Copilot app**, where a new session starts unless you choose otherwise in the window or in
Settings' **New Sessions**, the app makes a new worktree of the repository, on a branch of its own, and
starts the session there in autopilot, with the prompt as its first message and the model you chose; then
BriefBar shows it in the app. It needs **Send Prompts to Copilot Sessions**, in Settings › Agents, since
BriefBar's extension in another of the app's sessions starts it, with the app's own tool for starting
sessions: that session gets no message, but its history records the request, prompt included, as it does
each tool call. The app needs the repository among its own, as a repository rather than a folder; when it
can't start the session, the window says why, and runs it with the CLI instead. The session is the app's own:
you follow it there, and it isn't listed as one of BriefBar's tasks.

**With the CLI**, BriefBar fetches the repository, makes a new worktree of it at the latest base
branch, in `copilot-worktrees` next to it, and starts Copilot there, on its own: in autopilot, with
every tool allowed and no questions. Nothing opens, so a notification says Copilot is on it as you send
it. The task shows Copilot working, then **PR** once it has opened a pull request, published and linked
to the work item, which you'll find under Pull Requests as your own; a notification says when it's
done, or why it stopped. While **GitHub Copilot** is on, each task you sent is listed with your Copilot
sessions too, marked ✈︎ ([below](#github-copilot)). The badge's menu, and the task's there, show the pull
request in BriefBar's window with **Show Pull Request in BriefBar**, or open it with **Open Pull Request in
Azure DevOps**, or **on GitHub** for one Copilot opened there, go on
with the session in Terminal, show the worktree, stop Copilot or remove the worktree, and the ✈︎
menu at the top of the Sprint page lists every task you sent. Copilot keeps going if BriefBar quits.

The standard prompt asks Copilot to read the work item with your Azure DevOps tools, branch the way the
repository does, build and test what it changed, then push and open the pull request. In the Copilot app,
whose session is on a branch the app made, it asks Copilot to bring that branch up to date with the base
branch first instead, unless you changed the prompt in Settings, which then goes as you wrote it. A work item's
text is written by whoever wrote it, and goes to an agent that may run any command: send only work you'd
hand to Copilot yourself.

With it on, **your pull requests' menus send them to Copilot too** (right-click one):

| Action | On | What Copilot does |
|---|---|---|
| **Fix Comments with Copilot…** | your pull request with unresolved comments | addresses each one that waits on you, quoted word for word, with its file and line, then builds and tests; it doesn't commit, push or reply |
| **Fix the Build with Copilot…** | your pull request whose build failed | reproduces the failure, from where it failed and the run's errors, and, for a build you opened in its details, the tests that failed and the end of its log, and fixes it, or says it's infrastructure or flaky; it doesn't push, or touch pipelines |
| **Resolve Conflicts with Copilot…** | your pull request with merge conflicts | merges the target branch in and resolves the conflicts, with the files that conflict once its details read them; it may commit the merge, but doesn't push |
| **Push & Reply with Copilot…** | your pull request, once one of those is done | goes on in the session the fixes are in, one session at a time: commits, pushes the branch (never with force), replies on the threads they fixed and resolves them; **Push with Copilot…** when they fixed no comment. Nothing goes while the session holds a merge of what the branch the pull request merges into doesn't have, as when it was retargeted after Copilot resolved its conflicts, while Azure DevOps or the list says it merges into another branch than the prompt names, or that it was completed or abandoned, or, for a Copilot app session, while a turn runs in it or in its checkout: BriefBar says why. Right before it pushes, Copilot checks the pull request again, and stops if it was completed, abandoned or retargeted meanwhile. In BriefBar's own tasks, with Copilot CLI 1.0.57 or later, BriefBar checks the push itself too, as Copilot makes it: only the commit the worktree has goes, to the pull request's branch, once Azure DevOps says it's still active and merges into that branch, and nothing in it merged in what that branch doesn't have; Copilot is told the exact command for a push in another form, and a push that would force, delete or push more, or that BriefBar can't check, is stopped, and the task fails with why |
| **Pre-review with Copilot…** | a pull request you review | reads the change and drafts your review, with each comment's file, line and how much it matters; it changes and posts nothing |

The Copilot CLI refuses what an action shouldn't do, whatever a comment asks: only Push & Reply may push, which a
comment's fix sent to push and reply goes as, and a review can't change files or commit. Each works in a worktree detached at the pull request's latest
commit (`copilot-worktrees/<repository>/pr-<id>`),
in the clone of its repository you choose the first time, and a later one goes on with the last one's
session, in its worktree, unless you start a new one. As with a work item, a notification says Copilot is
on it, and the task is listed with your Copilot sessions. The pull request's row shows how its task is
going, and its menu has the task's own menu. Once **Fix Comments** or **Push & Reply** starts, or you send
it to a session in Copilot ([below](#sending-to-a-session-thats-already-there)), or paste it there once BriefBar copied
it for you, and BriefBar sees what you pasted, the comments its prompt quotes are off **Needs You**; one that comes while you check the prompt, in a thread you take out of it, or in one
reopened meanwhile, still needs you. Comments are written by whoever wrote them, and go to an agent that
may run any command: send only what you'd hand to Copilot yourself.

**Fix with Copilot…** on a notification does the same from Notification Center: on one that says your
pull request's build failed, it has merge conflicts, or someone commented, replied, mentioned you or wants
changes, it opens this window with **Fix the Build**, **Resolve Conflicts** or **Fix Comments**, going
where that pull request's work goes, as its menu would. It's there only while its menu would offer that
action, so not while Copilot's last task on the pull request is still under way; and if that changed since
the notification came, clicking it opens the notification instead. A click that starts BriefBar opens
the window once BriefBar has read your pull requests. The pull request is seen, as opening it would see it.
Nothing goes to Copilot until you send it from the window.

#### Sending to a session that's already there

A task doesn't have to start a new session. The window's session menu, under **Where It Goes**, lists the ones it can go to
instead: BriefBar's earlier tasks on the work item or pull request, and the task of the work item that
opened the pull request; then your Copilot app's sessions that go with it, such as the one on the pull
request's branch, one the app records with it, one you linked to it with [Show Links](#links), or one
whose log links to it; and, under **Other Copilot Sessions**, the rest, the most recently active first.
A pull request's task goes where its details say its work goes ([above](#azure-devops)): to the session you
chose for it there, unless a task started on it since, or another session started telling BriefBar it's working on it
since; else on with its last task's session, as before; without
one, to the session of the work item's task that opened it, or to the app's session that goes with it best. When
two go with it as well as each other, it starts a new session unless you choose one, as its details ask which; and so
it does while the session they name is busy, rather than go to another.
Choose **New Session** for a new worktree instead.

| Send | What happens |
|---|---|
| **Send to Session** | BriefBar sends the prompt to the session in the Copilot app, as your own message, and opens it there. Copilot works on it in that session, with the session's own model, mode and permissions, where you can follow it; a session that's working takes it once it's done. The default for the app's sessions. |
| **Send to a Fork** | The Copilot app forks the session, with its history and the changes it hasn't committed, into a worktree and branch of its own, and BriefBar sends the fork the prompt. The session itself stays as it is, with a note that it forked. For the app's sessions, but not chats, nor **Push & Reply**, which pushes what its last task changed from that task's own session. A comment's fix sent to push and reply can go to one, and pushes from the fork, with the changes the session hasn't committed. |
| **Run with the CLI** | The Copilot CLI goes on with the session now, on its own, in the folder it works in, and BriefBar follows it as it does a new task, with the same limits on what the action may do. The default for BriefBar's own tasks. |
| **Fork with the CLI** | For BriefBar's own tasks: the Copilot CLI forks the session, with its history, into a worktree of its own, at the commit its checkout has, without the changes it hasn't committed, and goes on with the fork on its own, while the session stays as it is. Not for **Push & Reply**, but for a comment's fix sent to push and reply, which pushes from the fork. |

To send prompts to the app's sessions itself, BriefBar needs **Send Prompts to Copilot Sessions**, off until
you turn it on in Settings › Agents, which adds BriefBar's extension to the sessions that start afterwards.
Before you send it, the window says what will happen: the prompt goes at once; or the app opens the
session, which loads it with the extension, and the prompt goes then; or, for a session that's been open
since before the option was on, that you need to restart the session. Until then, and whenever BriefBar
can't send it, it copies the prompt and opens the session, for you to paste and send; when the window
knows that beforehand, its button says **Open in Copilot**. For a fork, it copies `/fork` and the prompt,
which the app's own `/fork` takes: paste it in the session and send it, and the app forks the session and
sends the fork the prompt. When a Copilot CLI has the session open in a terminal, BriefBar brings that
terminal up instead, and the window stays open, since it can't pick the session's window or tab there: find
it, and paste the prompt. For a fork, fork the session there with `/fork` first, which takes a name for the
fork rather than a prompt, then paste the prompt in the fork.

**Run with the CLI** is only there while the Copilot app doesn't have the session open: the app keeps an
open session's history in memory and wouldn't see a turn the CLI runs in it, so the session's history
would fork. For the same reason, don't open the session in the app until Copilot is done; and a session
that a task of BriefBar's still works in, or one that shares its checkout, shows as working, and can't be
chosen until it's done. Nor is **Run with the CLI** there while another of the app's sessions runs a turn in
the same checkout, wherever in it each works. The window looks again every few seconds while it's open, and BriefBar
once more as the task starts. For a pull request, the session's folder has to be a clone of its repository. **Send to Session** and
**Send to a Fork** need the Copilot app, and the comments the prompt quotes leave **Needs You** only once
it's sent, or once the session has opened with the prompt copied for you to paste.

The prompt fits where Copilot works. In a session that's already there, which may be on another branch
or hold work of its own, a pull request's prompt asks Copilot to check out the pull request's latest
commit only if that's safe, and to ask you first otherwise; a work item's is BriefBar's own, which checks
the same way before it branches, rather than the one in Settings, which is for a new worktree. Once you
choose a session or change the prompt, BriefBar doesn't change where it goes. A prompt you changed stays
as you wrote it when you choose another session, and **Reset** goes back to the one for that session.
**Copy**, above the prompt, puts it on the clipboard as it stands, with your changes, whatever you chose
under **Where It Goes**, to paste where you like. It sends nothing, so the comments it quotes stay on
**Needs You**.

### GitHub Copilot

| Group | Status | When |
|---|---|---|
| **Needs you** | Waiting for your answer, Plan ready for review, Needs permission | The agent asked a question, finished a plan, or waits for a tool call's permission |
| **Running** | Working, Starting…, Answer in “…”, Waiting for child sessions | A turn is in progress (the current step is shown), or, with **Show Relayed Questions Once**, the session coordinating it asks you its question or plan for it, or, with **Nest Sessions Under Their Parents**, it finished while sessions it started still run |
| **Done** | Finished | The turn ended normally; shows the agent's summary if there is one |
| **Stopped** | Interrupted, Error, Stopped responding | You cancelled the turn, it failed, or it went silent mid-turn for 90 s |
| **Idle** | Idle | Everything else |

**Done** and **Stopped** sessions stay highlighted until you click **Clear** on their group or
**Keep Finished Sessions For** passes. **Move Viewed Sessions to Idle**, off by default, also hides
them after you open or view them in Copilot; turning it off shows recent viewed completions again,
but never ones you explicitly cleared. Click a session to open it in the
Copilot app.

Without the Copilot app, as on a Mac with only the Copilot CLI, the list has the CLI's sessions that
changed in the last day, and there's no app database to miss. Click one to open it in a terminal: one
the CLI still has open brings up the app it runs in, such as Terminal, and any other opens in Terminal
with `copilot --resume`, in the folder it worked in. With the app installed, nothing changes.

When a session that another session started and coordinates has a question or a plan for you, the app
tells the coordinating session, which then asks you too. Answer where it asks: it passes your answer
on, while a plan you approve in the session itself leaves the coordinating session's question waiting,
and its approval then fails. **Show Relayed Questions Once**, off by default, shows such a question
once: as soon as the coordinating session asks, it's in **Needs you** on that session's row only. The
session it's for moves to **Running** as **Answer in “…”**, naming the coordinating session, and
clicking it opens that session; right-click it to open the session itself. Until the coordinating
session asks, the session needs you on its own. Off, both need you once both ask, and a session
passing on a question shows as **Working**.

The Copilot app's sidebar shows the sessions that a session started under it. **Nest Sessions Under
Their Parents**, off by default, does the same within each group: a session in the same group as the
session that started it shows right under it, indented, and the two move together to where the one
waiting longest, or the most recent, would be. A session that finished while sessions it started still
run stays with them, in **Running**, or in **Needs you** when one of them needs you, as **Waiting for
child sessions**, saying how many need you and how many are running. A session whose parent is in another group stays in its
place, with a **↳** tag that names the session that started it; click the tag to open that session.
Counts don't change. **Everything by State** mixes every section's items, so it doesn't nest sessions,
and shows the tag on each one that another session started.

The list has the tasks you sent to Copilot from Azure DevOps too, with ✈︎ before their names, such as
"Fix Comments: !4071 Fix the checkout total": they run in the Copilot CLI, not the Copilot app, so the
app doesn't list them. Each is in **Running** while it gets ready and works, then in **Done** or
**Stopped**, as a session is; one you stopped yourself goes straight to **Idle**. Click one to see its
pull request, as the pull request's own row shows it: its details in BriefBar's window, from the window,
and from the menu bar and widgets with **Open Pull Requests in BriefBar** on; otherwise in Azure DevOps, as
a work item's task opens its work item, or on GitHub, for a pull request Copilot opened there, which the menu
says too. Right-click it for the other way to its pull request, where there's one, **Show Pull Request in BriefBar**
or **Open Pull Request in Azure DevOps**, then the task's own menu. The same **Move Viewed
Sessions to Idle** setting controls whether opening a finished task dismisses it.

#### Asking a session where it stands

With **Send Work to Copilot** on, in [Azure DevOps](#azure-devops)' settings, you can ask any of your
sessions, a task BriefBar sent too, where it stands, or why it changed something, without opening it. Right-click
it, or use its **⋯**, and choose **Ask…**: a field opens under its row. Write your question and click **Ask**, or
press Return; left empty, it asks **Where do you stand?**, which has it say what's done, what's left, and what or whom
it waits on. While it's asked, a line under the row says so, with **Stop**; then its answer shows there, as
Explain's does under a comment, its first few lines until **Show More**, with **Copy**, **↗** to open the session,
and **✕** to dismiss it; a task's has no **↗**, as its row opens its pull request or work item instead. **Ask More**
follows up on what it said; left empty, it asks where the session stands now. When it can't answer, the line says
why, such as that you're out of premium requests, with **Try Again**, which its menus call **Try Asking Again**. A
session's page, from a work item's or a pull request's details with Show Links on, has **Ask…** in its heading,
and its answer shows under it; and **⌄** on a pull request's Copilot line has **Ask…**, which opens that page
with the field ready, or **Stop Asking** while the session is asked. One field is open at a time, and **Esc** or
its **✕** closes it.

It's asked aside, as Explain asks about a comment: in a copy of the session's conversation that the Copilot CLI
makes with no tools and deletes after, with the session's own model, so it changes no file and the session's
history stays as it was. It sends the conversation, with your question, to GitHub Copilot, as one premium
request, and needs the Copilot CLI 1.0.95 or later. What you asked and what it answered stay in memory only,
wherever the session shows, until you dismiss them, BriefBar quits, or Send Work to Copilot is turned off;
turning GitHub Copilot off stops and forgets them too, but for the tasks BriefBar sent. The
widgets show neither, and the demo makes its answers up.

#### Your sessions on a Razer Naga

**Show Sessions on a Razer Naga**, off by default, lights a Razer Naga Trinity by what your sessions do, while BriefBar
runs. While a session needs you, all three of its lights are yellow: the side buttons', the scroll wheel's and the
logo's. Otherwise the side buttons are blue while a session runs, else green when the latest session to end finished,
or red when it stopped: it failed, was interrupted or stopped responding. As each session ends, the one that ended
before it moves to the scroll wheel, and the one before that to the logo, so they show the last three to end, the
newest on the side buttons; while a session runs, the scroll wheel and the logo show the last two. A session counts by
its latest turn, and keeps counting once it's no longer in **Done** or **Stopped**, until newer ends push it off. One
that finished while sessions it started still run counts as finished, though **Nest Sessions Under Their Parents** lists
it in **Running**, waiting for them. The side plate's seven or twelve numbers light as one.

It needs no permission, and without the mouse it does nothing: a second after you plug the mouse in, or switch a KVM
back to your Mac, the lights show your sessions again. The mouse may go back to its own lighting by itself, as it may
when you log in after your Mac slept; BriefBar sets the lights again as soon as a session changes, and every two
minutes. It turns them off when you turn this off, turn GitHub Copilot off or quit; unplug the mouse and plug it in
again for its own lighting.

While it's on, choose each color under it, with the Mac's color panel: **Needs You**, **Running**, **Finished** and
**Stopped**, yellow, blue, green and red at first. **Reset Colors** brings those back. The logo's and the side buttons'
LEDs show colors differently from the scroll wheel's, so BriefBar tunes each color for them, to look as it does on the
scroll wheel: yellow, say, takes less green there.

### GitHub

The item shows a symbol and count for each group you can act on: orange 👁 to review, orange ✋ changes
requested, red ✕ failing, and green ✓ ready to merge. It lists open pull requests on github.com that
ask for your review by name, and your own open pull requests, up to 50 of each, the most recently
changed first: those of every account the GitHub CLI is signed in to, whose logins its foot shows.

| Group | When |
|---|---|
| **To Review** | Someone asked you, by name, to review it |
| **Changes Requested** | Yours, and a reviewer asked for changes |
| **Failing** | Yours, and its checks fail or it has merge conflicts |
| **Ready to Merge** | Yours, and approved, with its checks passing or none |
| **Waiting** | Yours, and a draft, waiting for its checks to finish, or waiting for reviews |

One that asks for your review shows its author at the end of its title line, as Azure DevOps' do: their login's
initial, on a circle of a color that's always theirs, and their login, such as **priya**; By Mission, on the Map too.

A pull request that's both yours and asks for your review shows once, as yours, even when it's one of
your accounts' and asks another of them. Click one to open it on GitHub. If an organization uses SAML
single sign-on and the GitHub CLI isn't authorized for it, the list says to authorize it, and shows the
rest. When one of your accounts can't be read, the list says why and shows the others' pull requests,
with what it last read of that one, unless it takes signing in to that account again. When none can be
read, it shows what it last read of each, on the same terms, unless every one takes signing in again.

To add an account, click **Add Account…** on GitHub's page in Settings, or run `gh auth login` in
Terminal; to stop reading one, sign the GitHub CLI out of it (`gh auth logout --user <login>`). BriefBar
asks the GitHub CLI which accounts it's signed in to every half hour, and as you click **Refresh Now**;
after **Sign In…** or **Add Account…**, every minute, until the account you sign in to shows.

## Agents

Agents can ask BriefBar too, once you let them. `BriefBar --mcp` is a
[Model Context Protocol](https://modelcontextprotocol.io) server, so the Copilot CLI, or any agent that
speaks the protocol, can answer "what needs me?" or fix a pull request's comments with what BriefBar
knows. It's off until you turn it on in **Settings › Agents**, which says what agents get first.
Turning agents on adds BriefBar to the Copilot CLI's MCP servers (`copilot mcp add briefbar`), which
the GitHub Copilot app's sessions use too, and turning them off removes it. **Install**, on the same
page, adds BriefBar to Visual Studio Code or Cursor, whichever are on your Mac, with each app's own
install link: the app shows what it would add and asks you first. Its **GitHub Copilot** adds BriefBar
to the Copilot CLI, as turning agents on does, and is checked once it's there. For any other agent,
**Copy Command** copies the command to add.

| Tool | What the agent gets |
|---|---|
| `needs_me` | What the menu bar counts, in each source: pull requests that need you, fail or are ready to complete, pinned pipelines that failed, Copilot sessions waiting for you |
| `pull_requests` | Your pull requests by group, each with why it's there and its link |
| `pull_request` | One pull request: its work items and the story each is for, the branch it merges into, as Azure DevOps says when you ask, votes, checks and where a build failed, conflicts, the pipelines after its merge, what's new, and its unresolved threads word for word; with **Send Work to Copilot** on, its session too: the Copilot session BriefBar sends its work to, as its details show it, and why, or the ones it asks you to choose from |
| `pull_request_prompt` | The prompt of **Fix Comments**, **Fix the Build**, **Resolve Conflicts**, **Pre-review** or **Push & Reply**, for the agent to follow where it works |
| `pipelines` | Your pinned pipelines, and the ones after your merges |
| `sprint` | Your team's sprint, or only your part of it |
| `work_item` | One work item and what goes with it: where it stands and who it waits on, its tasks in backlog order with their pull requests, each pull request linked to it with its votes, comments and pipelines, the Copilot sessions on those pull requests with what Copilot recorded of their work, the work BriefBar sent to Copilot for it, and its description and latest comments |
| `copilot_tasks` | The work BriefBar sent to the Copilot CLI, and how it's going |
| `copilot_sessions` | Your Copilot app sessions, as BriefBar shows them |
| `watch_pull_request`, `stop_watching_pull_request` | Watches a pull request by its link, or stops |
| `pin_pipeline`, `unpin_pipeline` | Pins a pipeline by its link, or a run's, or unpins one |

It serves only the sources that are on in BriefBar, reads as the app does, with your Azure CLI sign-in
and only GET requests, and changes nothing in Azure DevOps, even with **Make Changes in Azure DevOps** on,
which is only for what you click in BriefBar's window: only BriefBar's own lists of the pull requests you
watch and the pipelines you pin, which a running BriefBar picks up at once. It leaves
Teams and GitHub out. A source's tool asks the others what they know of what it names, and each
answers only while it's on: `work_item` gets the Copilot sessions on a work item's pull requests from
Copilot, on their branches or as the Copilot app records them, or a line saying Copilot is off. What it
answers goes to the agent's model, which may run in the cloud, so let only agents you'd show your pull
requests to use it. Titles, comments and Copilot's notes come word for word from whoever wrote them,
and an agent may act on what they say: keep its permissions to what you'd allow anyway. If an update gives agents more, they wait until you've seen what they get now, as a source
does. `BriefBar --mcp --demo` answers with made-up data, whatever your settings.

**Waiting on a pull request.** For one of your open pull requests, `pull_request` also gives the
command that waits on it, `BriefBar --wait <link> --timeout <minutes>`, for an agent to start in the
background. It reads that pull request every minute, with GET requests as the app does, and ends on
its next build's result, comments that wait on you, merge conflicts or its closing, and prints what
happened, with the prompt to fix it, as `pull_request_prompt` gives it; or at its timeout, 90 minutes
unless it says otherwise and two hours at most. Its exit code says which: 0 the build passed, 1 it
couldn't read it, 2 wrong usage, 3 the timeout, 4 a build failed, 5 comments, 6 conflicts, 7 completed or
abandoned. It works only from a shell, like `--mcp`, and only while agents and Azure DevOps are on in
BriefBar. A session that waits stays busy, and wakes up whatever the result, so BriefBar's skill waits
only on a short build that the next step needs: for a pipeline that runs an hour, the session ends its
turn, and the notification brings you **Fix with Copilot…** if it fails ([above](#azure-devops)).
`BriefBar --demo --wait 4091` waits a second for a made-up comment.

### In the GitHub Copilot app

Once agents are on, **Install** in **Settings › Agents › Copilot plugin** adds BriefBar's plugin to
the Copilot CLI, which the GitHub Copilot app loads too. It's off until you install it, and turning
agents off removes it; if Copilot can't, the page says so, with **Try Again**. Its one skill,
**/briefbar**, works in the app and the CLI:

- **/briefbar** on its own, or "what needs me?", shows what the menu bar counts, in the app as an
  inbox you can search, sort and group, with each pull request's and pipeline's link, and a link to
  each Copilot session that waits for you. A source that's off in BriefBar is listed as off.
- "Fix the comments on !4102", or its build, its conflicts or a review, goes to a session in the app
  that you can follow and steer. With **Send Work to Copilot** on, BriefBar names the pull request's
  session, the one its Send to Copilot window would send the work to, such as the one on its branch or
  that opened it, and you choose: that session, or a new one, in a worktree of your clone of that
  repository. Asked in that very session, it can also fork it, so the work goes another way while the
  session stays as it is; for another session, **Send to a Fork** is in BriefBar's Send to Copilot
  window. It asks unless you've said which, and never does both. The session asks BriefBar for the
  prompt of the same Copilot action, and does what it allows: it changes files there, resolving
  conflicts commits the merge, and only **Push & Reply**, sent to that same session, pushes and replies
  as you. In the Copilot CLI, the work happens where you are.
- Once a session pushes, it ends its turn rather than wait on the pipeline. It waits, with
  `BriefBar --wait` and a timeout, only on a short build that its next step needs, and doesn't start
  waiting again on its own.
- **/briefbar 5101**, or "how's 5101 going?", answers in four short lines, with their links: where the
  work item stands and what you can do now, what's done, by people and by Copilot, what's left and who
  has it, and who it waits on. Then it offers a next step, and starts nothing until you say so.
- It never answers a session's question, plan or permission for you: it offers to open the session.

The plugin comes with BriefBar.app, which the Copilot CLI loads it from, so it updates with BriefBar
and nothing is copied. It gives agents nothing BriefBar didn't already: it uses BriefBar's MCP server,
so add BriefBar to the Copilot CLI too. BriefBar changes only its own plugin marketplace, by the
bundle identifier of the app it's in, and leaves any other named `briefbar`, with its plugins.

**Send Prompts to Copilot Sessions**, on the same page, is off until you turn it on. Then BriefBar
installs its other plugin, an extension that runs in each of the app's sessions, so that BriefBar's Send
to Copilot window can send a prompt to a session itself, with **Send to Session**, or fork the session and
send the prompt to the fork, with **Send to a Fork**, rather than copy it for you to paste. For a prompt
about a pull request, it then tells BriefBar how the session's turn goes and what Copilot said as it ended,
which the pull request's line shows, and BriefBar notifies you when the session waits for your answer and
when it's done, under Azure DevOps' **Notifications**. The extension
does nothing else: it acts only on what BriefBar asks of its own session, never logs a prompt, and runs
as a process of about 46 MB in each session the app has open.
Sessions that are already open get it once they start again. Turning it off, or turning agents off,
removes it, and BriefBar stops sending prompts to sessions at once, though the sessions that are open
keep the extension until they start again.

## Install

BriefBar needs macOS 26 or later, on Apple silicon (M1 or later). Intel Macs aren't supported. A Mac
on an older macOS keeps the version of BriefBar it has: the updater doesn't offer it newer ones.

To install it with [Homebrew](https://brew.sh), run:

```sh
brew install --cask mnsn/tap/briefbar
```

Use this full name: Homebrew 6 and later refuse third-party taps you haven't trusted, and installing
by the full name trusts just this cask. It puts BriefBar in Applications, so continue from step 3.
Or download it yourself:

1. Download [**BriefBar.zip**](https://github.com/mnsn/brief-bar/releases/latest/download/BriefBar.zip)
   from the [latest release](https://github.com/mnsn/brief-bar/releases/latest) and unzip it.
2. Drag **BriefBar** to your Applications folder before you open it. Opened from Downloads, macOS runs
   it from a temporary location, and Full Disk Access, Launch at Login and updates may not work.
3. Open it. The app isn't notarized by Apple, so the first time, macOS won't open it because it can't
   verify it, whether you installed it with Homebrew or downloaded it. Click **Done**, then go to
   **System Settings › Privacy & Security**, scroll down to the message that BriefBar was blocked,
   click **Open Anyway** and confirm.
4. Settings opens: turn on the sources you want, as [above](#turning-a-source-on). Changing the Full
   Disk Access list asks for your password or Touch ID, and an administrator's on a standard account.
5. Turn on **Launch BriefBar at Login** in Settings › General. If macOS asks you to allow it, use
   **Allow in Login Items Settings…**.

The second time you open it, BriefBar asks whether to check for updates automatically. If you allow
it, it checks once a day and offers each new version, which it installs and reopens without the
Gatekeeper step. Updates keep its Full Disk Access. **Check for Updates…**, in Settings and in each
list's gear menu, checks right away. If you installed it with Homebrew, BriefBar still updates itself,
so `brew upgrade` skips it unless you add `--greedy`.

To remove BriefBar, quit it, move it to the Trash and remove it from the Full Disk Access list. If you
installed it with Homebrew, run `brew uninstall --cask briefbar` instead of moving it to the Trash;
`brew uninstall --zap --cask briefbar` also deletes its settings and saved data.

On a Mac that your organization manages, check your organization's policy first: security software
may flag an app that reads Notification Center's database. If **Open Anyway** is missing, [build
BriefBar from source](#build-from-source) instead: an app you build yourself opens without the
Gatekeeper step. If a profile keeps you from granting Full Disk Access, your IT department can grant
it for you, as described below. For a copy you build, that grant applies once it has updated itself
to a release.

### Moving from the Pulse apps

BriefBar doesn't read the Pulse apps' settings: each source starts fresh. Quit Teams Pulse, ADO Pulse
and Copilot Pulse before you turn on the same source in BriefBar (two copies of Azure DevOps would
notify you twice), turn off their Launch at Login, and remove them from the Full Disk Access list.

### For organizations: no Full Disk Access step

On Macs your organization manages, IT can grant BriefBar Full Disk Access ahead of time, so its users
never see that step. With this repository cloned, `scripts/make-pppc-profile.sh /Applications/BriefBar.app`
writes a configuration profile for a release, to deploy with your MDM (for example, in Intune, as a
custom macOS configuration profile). macOS ignores it if it's installed by hand. The profile names the
app's signing certificate, which every release shares, so it covers later versions too. For copies
you build yourself with a certificate of your own ([below](#keeping-full-disk-access-across-rebuilds)),
`make pppc-profile` writes one for it instead. The access is the app's, but BriefBar reads nothing
with it until someone turns on a source that needs it.

### Build from source

You need Swift 6, from Xcode or the Command Line Tools (`xcode-select --install`). An app you build
yourself opens without the Gatekeeper step.

```sh
git clone https://github.com/mnsn/brief-bar.git
cd brief-bar
make install     # builds BriefBar.app, copies it to ~/Applications and opens it
```

Then turn on the sources you want, as above: BriefBar is in `~/Applications` (press ⌘⇧G in the file
dialog to type the folder). To remove it, run `make uninstall` and remove it from the Full Disk
Access list.

It's signed ad hoc, so macOS ties Full Disk Access to that exact build, and you allow each rebuild
again. Turning BriefBar off and on in the list keeps the old build's signature, so first run
`tccutil reset SystemPolicyAllFiles com.asaf.BriefBar`, which resets only BriefBar's entry (or remove
it with −), then add it again with +, and choose **Quit & Reopen**. If you have unread Teams chats
saved, macOS may also ask whether the new build may use BriefBar's keychain item: **Always Allow** is
fine there, since it covers only that build.

A copy you build updates itself too, to the release builds, unless you turn off
**Check for Updates Automatically** in Settings › General and build each new version yourself. Releases are
signed with the project's certificate, not ad hoc or with a certificate of yours, so after that first
update, allow Full Disk Access once more the same way. Later updates keep it.

### Keeping Full Disk Access across rebuilds

macOS ties Full Disk Access to the app's code signature. An ad-hoc signature is identified by the
hashes of the app's code, so every rebuild looks like a new app. If you rebuild often,
`make signing-identity` creates a self-signed certificate, **BriefBar Signing**, in your login
keychain. Every build is then signed with it, and keeps the access you granted.

That makes the certificate's key as powerful as the access: any program that can sign with it can sign
itself as BriefBar, and get the Full Disk Access you gave BriefBar. So no app may use the key without
asking, not even `codesign`, and it can't be exported: each build asks for your login password. Click
**Allow** only while a build of yours is signing, since any program can make `codesign` ask, and never
**Always Allow**, which would let any program running as you use the key silently. `make app` refuses
to sign with a key that some app may use without asking, and checks again after signing.
`scripts/make-signing-identity.sh --replace` swaps such a certificate for a new one, and `--delete`
deletes it, so that builds are signed ad hoc again. Either way, allow the next build again as above.

Releases are signed the same way, with a certificate of the project's own that only GitHub's release
workflow can use, which is why updates keep the access. [How it works](how-it-works.md#signing)
has the details.

## Settings

**Settings** has a sidebar in four parts. **General** has **Launch BriefBar at Login**, **Check for Updates
Automatically** in a copy that updates itself, each source in a line that says whether it's on and opens its page, and
BriefBar's version, with **Check for Updates…** and **Quit BriefBar**. Then come a page for each source, under
**Sources**; where things show, and how, under **Display**: **Menu Bar**, **Widgets**, **Windows** and **Appearance**;
and what BriefBar does across sources, under **Features**: **Pull Requests**, **Links & Summaries**, **Notifications**,
**Send to Copilot** and **Agents**. The window keeps its width, so each setting's line stays beside its switch; make it
taller, and it keeps its height.

Each setting says what it does in a line under it and, where there's more to say, **ⓘ** beside it says the rest. A
setting that reads or sends more than its source does, **Summaries**, **Send Work to Copilot**, **Make Changes in Azure
DevOps** and **Pull Requests Sent in Chats**, says what as you turn it on, in a box under it, and is on only once you
click **Turn On**; **Cancel** leaves it off. Turning one off needs no box. Agents say it on their page, as a source does
before you turn it on.

A list's gear menu, and a widget's right-click menu, have what you'd change in the moment, before **Open in Window**,
**Check for Updates…**, **BriefBar Settings…** and **Quit BriefBar**: Teams' **Show Message Previews**, to hide what
messages say while you share your screen; Azure DevOps' **Notifications** and **Watch a Pull Request…**; GitHub's
**Refresh Now**; and a way to open each app. The rest are in Settings only.

| Page | Setting | Options |
|---|---|---|
| Microsoft Teams | Keep Unread For | 4 hours, 1 day (default), 3 days, until I read it |
| | Show Message Previews | on/off: off shows only how many messages are new, for screen sharing |
| | Summarize with Apple Intelligence | on/off: the ✨ button on each chat, and chats worded in [the brief](#the-brief), while previews are shown |
| | Mark Chats Read When You Read Them in Teams | on by default: reads how far you've read each chat from Teams' own data, read-only, and keeps only that, in memory |
| | Mark All Read When Teams' Badge Clears | on by default |
| Azure DevOps | Notifications | on/off |
| | Summaries by Apple Intelligence | on/off: the brief above your pull requests, written on your Mac |
| | Refresh | every 1, 2 or 5 minutes |
| | Organizations | which to watch; **Add Organization…** takes a name or any link from it, and checks that your sign-in can read it: it says why when it can't, such as an organization in another directory, which **Sign In…** fixes, or a project's name, whose organization is the first part of its link |
| | Sprint | on its page: **Everyone** or **Just Mine**, which team's sprint, and how wide you drag a work item's details |
| | Pipelines | on its page: the pipelines you pin, in your order, each with all its branches' runs or one branch's |
| GitHub Copilot | Keep Finished Sessions For | 15 minutes, 1 hour, 4 hours, 1 day |
| | Move Viewed Sessions to Idle | off by default: when on, opening or viewing a finished or stopped session moves it to Idle |
| | Show Relayed Questions Once | off by default: a question or plan that a coordinating session asks you for another session shows once, on the coordinating session (see [GitHub Copilot](#github-copilot)) |
| | Nest Sessions Under Their Parents | off by default: a session that another session started shows under it, as in the Copilot app's sidebar, or with a ↳ tag when it's in another group (see [GitHub Copilot](#github-copilot)) |
| | Show Context Usage | off by default: how full each session's context window is |
| | Show Sessions on a Razer Naga | off by default: a Razer Naga Trinity's lights show what your sessions do, in the colors you choose under it (see [Your sessions on a Razer Naga](#your-sessions-on-a-razer-naga)) |
| GitHub | Refresh Every | 1, 2 (default), 5 or 15 minutes: one request for each account each time |
| Links & Summaries | Show Links | off by default (see [Links](#links)) |
| | Summaries | off by default, and only with Show Links on: when it writes them, as you open one or only when you ask, and the model (see [Azure DevOps](#azure-devops)) |
| Notifications | Notifications Page | off by default (see [Notifications](#notifications)) |
| | Keep Notifications For | 4 hours, 1 day (default) or 3 days |
| Send to Copilot | Send Work to Copilot | off by default: a button on the sprint's work items that sends one to a new session in the Copilot app, or to the Copilot CLI, on your Mac, and your pull requests' Copilot actions. Where **New Sessions** start (in the Copilot app by default), its **Model** (Claude Opus 5.5, Max by default), **Model for Easy Work** (Claude Sonnet 5.5, Medium), **Prompt**, and where **Worktrees** go (in `copilot-worktrees` next to each repository by default) |

**Settings › Pull Requests** has the settings about pull requests, each under the sources whose pull
requests it works with: first those that work with Azure DevOps' and GitHub's, then those that work with
Azure DevOps' only. A source's settings work only while it's on: while it's off, or paused until you look
at what it reads now, they show all the same, disabled, saying so, with **Turn On…** or **Review…**. Azure
DevOps' gear menu has **Watch a Pull Request…** too: it's the same setting.

| Works with | Setting | Options |
|---|---|---|
| Azure DevOps and GitHub | Pull Request Order | off by default: the window's Pull Requests pages, Azure DevOps' and GitHub's, can list your pull requests **By Mission**, those that go together in the order they merge, from the stacks BriefBar sees and what Copilot sessions tell it, and shows each Azure DevOps pull request's stage, what's next at the top of Azure DevOps' page, and a **Board** beside List and Map. An Azure DevOps pull request's **Mission** menu lets you change its mission yourself: **Set as Next to Merge**, **Merge After**, **Move to Mission**; a session's later change wins only where it goes against yours, and **Put Yours Back** and **Undo** are there. With **Show Links** on too, Azure DevOps' pull requests for one story's tasks go together as that story's mission, in its tasks' backlog order, with no merge order claimed, and so do those of a task with no story, as one changed in several repositories, as its own. While Apple Intelligence is on, it names each mission on your Mac from its pull requests', work items' and sessions' titles; **Rename…**, in a mission's **⋯**, gives one your own name, and **Use BriefBar's Name** takes it back. It also suggests splitting a mission whose pull requests have become different work: **Split** does it, with **Undo**, and **Keep Together** keeps it from asking again until the mission changes. With agents on, sessions tell it orders and stages as they work, and BriefBar's own prompts that change code end asking for the stage. **Forget All Orders…** forgets the orders sessions told it, your changes, the names you gave missions, the suggested splits you kept together, the order you put your work in on My Work, and the cards and steps you hid on its Map and the steps and lines you and sessions added there; **Forget Stages…**, the stages you and sessions set, how far each of your pull requests got, and what you chose in Up Next |
| Azure DevOps only | My Work Page (preview) | off by default, and only with Pull Request Order on: Up Next and the Board move from Azure DevOps' Pull Requests page to a page of their own in the window, **My Work**, whose **+ Sprint Tasks** puts your sprint work on the Board too, and **+ All My Tasks** your tasks and bugs outside the sprint as well, with Show Links, and whose **Map** draws them, with the steps you and sessions add and the dependencies Azure DevOps links, as a graph of what holds what that you can edit, link in Azure DevOps with Make Changes in Azure DevOps on, and have Copilot work out, and, with **Others' work**, the teammates' tasks yours waits for (see [Azure DevOps](#azure-devops)) |
| | Show To Review in the Menu Bar | off by default: the menu bar counts the pull requests you review too |
| | Follow Pipelines After You Merge | on by default: the pipelines that run after your pull requests merge, while Done keeps them |
| | Open Pull Requests in BriefBar | off by default: a pull request clicked in the menu bar's list, a widget or a notification shows its details in BriefBar's window, at the comment or the run it's about, rather than opening in Azure DevOps |
| | Pull Requests Sent in Chats | off by default: reads every app's notifications for links to pull requests, and their titles, and keeps only the links, and the messages that name a pull request by its title alone, in memory. Needs Full Disk Access. **Check Titles**, as you turn it on: **Apple Intelligence** by default, **Off**, or a Copilot model, asked whether a message that names a pull request by its title alone asks you to review it |
| | Keep Done For | 4 hours, 1 day, 3 days |
| | Idle After No Activity For | 1 week, 2 weeks, 1 month, never |
| | Watch a Pull Request | a pull request you're not on, by its link: listed as if you reviewed it, until it closes or you stop watching it |
| | Make Changes in Azure DevOps | off by default: **Reply** and the status menu on each comment thread in a pull request's details, which write your reply, or the thread's status, to Azure DevOps, as you, when you click them; **Edit** and **Delete…** on your own comments, which save one as you edited it, or delete it; **Add Tag** and **✕** on its tags, which add a tag or remove one; on My Work and the Sprint page's All My Open Work, **Move to Sprint 42…** and **Move to Next Sprint…** for a task or bug of yours outside the sprint, which, once you confirm, set its iteration, a work item's card moved to another column on the Board, in the sprint or, with + All My Tasks, of yours outside it, which sets that column's state, or the state you choose in its card's menu, its node's on the Map or its details, for any work item in your team's project that My Work shows, someone else's too, and **Link in Azure DevOps** and **Unlink in Azure DevOps** on a line of the Map, and **Link 3 Lines in Azure DevOps…** over it, which link or take away the dependencies between work items it stands for; on the Sprint page, a menu of states on each story, bug and task, which sets the one you choose; and **Fix Grammar** in a reply or an edit, with Apple Intelligence or the Copilot model you choose in its **▾** (see [Azure DevOps](#azure-devops)). Turning it off forgets the replies and edits you haven't sent and the tags you added, which adding one suggests, and Undo for the last move, the last state you changed and the dependencies you linked last, and stops a change that hasn't gone yet |

**Settings › Send to Copilot** has Send Work to Copilot, which sends Azure DevOps' work items and pull requests' fixes:
while Azure DevOps is off, or paused, it shows all the same, disabled, saying so, with **Turn On…** or **Review…**.

**Settings › Agents** lets agents use BriefBar, off by default, and installs its Copilot plugin, and
its extension for the Copilot app's sessions, only when you ask (see [Agents](#agents)).

In **Settings › Menu Bar**, **Widgets** and **Windows**, each item is a card with a chip for each
section it shows. Drag a chip onto another card to put them together, onto **New Item** (or **New
Widget**, **New Window**) to give it one of its own, or onto **Hidden**; click **New Item** to choose a
section instead, or right-click a chip for the same moves. **Put All in One** and **Give Each Its Own**
change them all at once. With **Simple Layout Choices** on, as on a new install, these pages start with
**Together**, **Separate** and **Custom**, and the cards are under **Custom**; with every menu-bar
section in one item, Together shows that item's **Counts** and **List** right under them. Settings ›
Menu Bar starts with your menu bar as it is now, BriefBar's items left to right with your counts, and
each card shows its item the same way. A menu-bar item that shows several sections has **Counts**,
**Side by Side** or **Added Up** with the states it adds up, and **List**, **A Tab for Each Section**
or **Everything by State**: a new install's one item starts with **Added Up** and **Everything by
State**. Each widget has its own **Position** (on the desktop or floating above windows) and **Size**
(compact, medium or large), there and in its right-click menu, and Settings › Widgets turns on the
**Overview** widget.

## Privacy

- **Teams and Copilot never use the network.** Only the Azure DevOps source connects, to Azure DevOps,
  with your Azure CLI sign-in, and every request it makes is a GET, but for what you change there
  yourself, below; and the GitHub source, to
  `api.github.com`, with your GitHub CLI sign-in, sending one fixed, read-only GraphQL query each
  refresh for each account the GitHub CLI is signed in to. Neither follows a redirect, so their
  sign-ins go nowhere else. The GitHub CLI's tokens stay in memory, and BriefBar never asks for a
  personal access token. No sign-in of
  BriefBar's own, and no telemetry. `scripts/check-boundaries.sh` checks that no other part of
  BriefBar's code uses networking APIs.
- **Updates, only if you allow them.** BriefBar's own requests are for its updates, from this
  project's releases on GitHub: a small file that describes the latest release, once a day, and the
  new version when you install it. GitHub sees your IP address and the versions of BriefBar and of
  [Sparkle](https://sparkle-project.org), which BriefBar's updater uses: a helper app inside BriefBar,
  with none of BriefBar's permissions. They carry nothing about your chats, pull requests or sessions.
- **It only reads**: Notification Center's database through a read-only connection, Teams' own data
  in place (never copied, and without taking its lock), the Copilot app's files, Azure DevOps
  through GET requests, and GitHub through a query that only reads. It never changes any of them,
  but for these in Azure DevOps, only if you turn on **Make Changes in Azure DevOps**, and only when
  you click them, or move a card: in a pull request's details, your reply in a comment thread, a
  thread's status, your own comment, edited or deleted, and a tag you add to the pull request or
  remove; on My Work, the sprint a task or bug of yours is in, its iteration, moved to your team's
  current sprint or its next once you confirm it, after which BriefBar reads the sprint and your work
  outside it again; on the Sprint page, the state you choose for one of its stories, bugs or
  tasks, or, on My Work, for any work item in your team's project that it shows, yours outside the
  sprint or someone else's on its Map too, or that of the column you move a card of yours to on the
  Board, after which BriefBar reads the sprint again, and, for one off its board that Show Links
  reads, that work item; and, on My Work's Map, the dependencies between work items a
  line stands for, linked or taken away, each after BriefBar reads the later work item's links, after which it
  reads the sprint's links again. They go as you, with your Azure CLI sign-in, and nothing else
  does, never by itself, and not from agents or the command line. What you write in a reply, or in place of your comment, stays in memory only, until you send or
  save it. The tags you add are kept in its settings, up to 20 for each project, by the project's ID, to
  suggest them, until you turn the setting off.
  **Fix Grammar** corrects what you write with Apple Intelligence, on your Mac, unless you choose a
  Copilot model for it: then each fix sends its text to GitHub Copilot, through the Copilot CLI, as one
  premium request, in a session of its own, "BriefBar grammar fix", which the CLI keeps.
- **Of Teams' own data**, it keeps only how far you've read each chat (Teams' ID of the newest message
  you've seen in it), in memory, while **Mark Chats Read When You Read Them in Teams** is on. That data
  holds your chats' messages too: BriefBar reads only the part about your conversations, and keeps
  nothing else of it.
- **Send Work to Copilot** starts the Copilot CLI only if you turn it on, and only when you send a work
  item, or a pull request's comments, build, conflicts or review; or, for a work item's new session in the
  Copilot app, has BriefBar's extension in another of the app's sessions start one, through a file only you can
  read, after reading the app's projects, read-only from its database, to find the repository's. Copilot then
  works as you: it changes code in a new worktree, runs commands, uses your MCP
  servers, pushes a branch and opens a pull request. **Explain** and **Ask…** start it too, when you ask a
  session something: aside, in a fork with no tools, which changes nothing. BriefBar itself reads only the
  repository you choose, with git, and Copilot's log of the session it works in; and, as the window that sends one opens, and while
  a pull request's details show in a window you can see, every ten seconds, the Copilot app's sessions its work could go to,
  read-only: their names, projects, branches, the pull requests the app records with them and which run a
  turn now, from its database; the folder each works in, from its session state; which ones the app has
  open; and which of those active lately link to it in their logs. It reads nothing of Copilot's while
  the feature is off.
  **Copy** puts the prompt on the clipboard. **Send to Session** and **Send to a Fork** hand it to BriefBar's
  extension in the session, through a file only you can read, which goes once the extension is done with it,
  and read what the extension says became of it, and, for a fork, which session the app records it came from;
  or, when they can't, put it on the clipboard too. To say how a prompt would reach a session, the window and a
  pull request's details read which sessions the extension listens in, while the option is on. **Explain**
  sends a session's conversation, which the Copilot CLI copies into a fork it deletes after, with the comment
  and its code, with what BriefBar read of a failed build (its errors, the tests that failed with what each
  said, and the last lines of its log), or with which files conflict and how, to GitHub Copilot, and keeps the
  answer in memory only; **Ask…** sends a session's conversation, copied the same way, with your question, and keeps
  its answer in memory only too; a build's **Fix** quotes the same in its prompt, and **Resolve** lists the same files. For
  a prompt about a pull request's comments, builds or conflicts sent to one of the Copilot app's sessions, BriefBar
  reads that session's log, from then until Copilot is done with it. In its preferences, it keeps which work items you sent, where, with which model, and the link to
  the pull request, not their titles; the session you choose for a pull request's work, by its ID only; the comment
  threads, builds and conflicts each task or prompt took on, and which session a prompt about them went to and when, by
  their IDs only; the IDs of the forks it made to ask a session about a comment, a build or merge conflicts, or with Ask…, until they're deleted;
  and, in a file only you can read, what Copilot printed when it ended. Turning Azure DevOps off forgets them and deletes that file; Copilot's worktrees, branches and
  sessions stay.
- **Your sprint and pipelines** are read only while something shows them on screen, such as the Sprint page, or My
  Work with **+ Sprint Tasks** or **+ All My Tasks**, with the same sign-in and GET requests as your pull requests. So
  are your open tasks and bugs outside the sprint, in its team's project, only while My Work shows either, through Azure
  DevOps' Assigned to me query, kept in memory only. Your team's sprints, with their dates, are read only while the
  Sprint page is on screen in BriefBar's window, again every hour, and as you move a task or bug of yours to its next
  sprint, with Make Changes in Azure DevOps on, and kept in memory only. Another sprint you choose there is read as the
  current one is, while it shows; and, while it shows All My Open Work, your open tasks and bugs, as for My Work, with
  the stories and bugs they're under and every work item under those, kept in memory only.
  The pipelines that run after you merge a pull request
  are read with your pull requests, while Done keeps it, unless you turn **Follow Pipelines After You
  Merge** off. A work item's details are read only when you open them, and again when it changes while
  they show, and kept in memory only: they're forgotten a quarter of an hour after they're read, unless
  they're still on screen. BriefBar draws their text
  itself, without a web page: nothing they link to or embed, such as an image, is loaded, until you
  click it and it opens in your browser. A pull request's build is read only when you open it in the
  pull request's details, and again once it finished or runs again while it shows: its steps and errors,
  the end of the failed step's log, its failed tests with their messages and stack traces, and the
  pipeline's other runs, to tell whether it's the change's doing. They're kept in memory only, for the
  last 20 builds you opened, until you open others, someone else signs in or you turn Azure DevOps off.
- **The code a pull request's comments are on** is read only in its details, for each thread on code
  as it comes on screen: the file it's on, before and after the change the comment was made on, up to
  1 MB, and which files each of the pull request's updates changed, with the same sign-in and GET
  requests. So are its **Files**: which files its change touched, as they come on screen, and each file
  before and after the change, up to 1 MB, one file at a time, as its row comes on screen or you open it;
  and, for a pull request with merge conflicts, which files conflict, and how, as its details show it. All
  of it is kept in memory only, while those details show that pull request. When you have Copilot resolve
  the conflicts, the paths of the files that conflict go in its prompt.
- **Pull Requests Sent in Chats** reads the notifications that every app posts, not only Teams', and
  only if you turn it on. It keeps only the links to pull requests, with who sent them, in which app
  and chat, and when, never the messages but those that name a pull request by its title alone, to
  check them, and only in memory, as it does which of those pull requests you've seen or taken off
  Needs You, and the threads you marked as read there: nothing about them goes to its preferences or to
  disk, where other programs running as you could read it. It forgets them when you turn it off.
  **Check Titles** asks Apple Intelligence about those messages, on your Mac, unless you choose a
  Copilot model for it: then each goes to GitHub Copilot, through the Copilot CLI, as one premium
  request, in a session of its own, "BriefBar review check", which the CLI keeps, and again after
  BriefBar restarts.
- **Show Links** reads more only if you turn it on, with the same sign-ins: from Azure DevOps, through
  GET requests, the work items linked to your pull requests, the pull requests linked to the sprint's
  work items while it's on screen, on the Sprint page or My Work, and to your other tasks and bugs while My Work shows
  them, with the Related links between those work items and others, which come with them, kept in memory only, for My
  Work's Map to put related work together, and what the linked ones your lists don't show are; with **Pull Request
  Order** on too, each linked work item's parent and place in the backlog, and what those parents, its stories, are
  when BriefBar hasn't read them, kept in memory only, to put a story's pull requests together; with **My Work Page**
  on too, while My Work's Map is on screen with Parents other than None, what the parents of your work on it are,
  with their own parents, up their chains, 200 at most, kept in memory only, for the Map to show; from the Copilot
  app's database, read-only, which pull request each session started from or opened. The links you add
  or hide stay in BriefBar, in its preferences, as references only, never titles: nothing goes back to
  Azure DevOps, GitHub or Copilot.
- **Apple Intelligence summaries, the brief, missions' names and suggested splits are made on your Mac**, by Apple's
  on-device model, never Private Cloud Compute or any other model, and are kept in memory only: the brief's, for ten
  minutes after its line was last on screen. With **Show Message Previews** off, no message text goes into the
  brief. With **Pull Request Order** on, a mission's name, and whether it has become different pieces of work, come from
  the titles of its Azure DevOps pull requests, their work items and stories, and the Copilot sessions on them, only
  while By Mission shows it on screen, never from GitHub's titles or the names you give missions.
- **Summaries**, off until you turn them on, are written by Claude Haiku 5.5 through GitHub Copilot
  when the Copilot CLI is installed, and by Apple Intelligence on your Mac when it isn't, unless you
  choose a model. Only with a model through Copilot, chosen or the default, do a work item's, pull
  request's or Copilot session's details go to GitHub Copilot, and only as you open its details or page,
  unless a summary that's still current is there, or **Not Now**, or, with **Writes** set to **Only when
  you ask**, only when you click **✨ Summarize with Copilot**: what they show, its description and latest comments, its
  pull requests' descriptions, reviews, comment threads, builds and their errors, and what Copilot wrote
  of its sessions, what you asked in them and what it answered, goes to the Copilot CLI and on to GitHub
  Copilot's model, as when you send work to Copilot, with your name as Azure DevOps has it, or your
  GitHub login. Nothing from Teams ever does, nor who sent you a pull request in a chat. Copilot gets no
  tools for it: it can't run a command, read or change a file, or open a web page. BriefBar keeps the
  summary in memory only; the Copilot CLI keeps each one as a session named "BriefBar summary", which
  neither the Copilot app nor BriefBar lists.
- **The Notifications page** keeps what BriefBar notified you of in memory only, for as long as you
  choose, a day unless you change it: never in its preferences or on disk. Turning a source off takes
  its notifications off the page.
- **On disk**, it keeps Teams' unread chats (each chat's name, and its unread messages' sender and
  text), encrypted with a key in your login keychain, in a file only you can read, until they're
  read; which of your Azure DevOps pull requests you've seen or taken off Needs You, and the comment threads you
  marked as read there, by their numbers, with each account,
  your organizations, and the pull requests you watch; with Pull Request Order, the stages you set on them, for each
  account, by their numbers, with only the commit and the votes that would end them, but for those only sent to you in
  a chat, which stay in memory, and those Copilot sessions set, for each session, by their numbers, for 30 days at
  most, and the pull request you choose for each of Up Next's slots, for each account, by its number, but one only sent
  to you in a chat, which stays in memory; with My Work Page, the order you put your work in there, in each lane's To
  start and In progress, by reference, never a title, for the 50 lanes you ordered last, the cards and steps you hid on
  its Map, by reference, up to 300, the steps and lines you and Copilot sessions added or took away there, by
  reference and the names given steps, up to 300 steps and 1,000 lines each, the work items you added there, by
  reference, up to 100, whether it shows others' work, and how high it shows parents; the tasks you sent to Copilot,
  and what Copilot printed at their end; which Copilot sessions you've cleared; the links you added or hid, with Show
  Links; with Make Changes in Azure DevOps, the tags you added to pull requests, up to 20 for each project, to suggest
  them; with Pull Request Order, the names you give missions with **Rename…**, up to 200, each forgotten once its
  mission hasn't shown for 14 days, and the suggested splits you kept together, as digests of what their missions are
  made of, never a title, up to 200, each forgotten once its mission has had something new in it for three hours or
  hasn't shown for 14 days; and its settings. Turning a source off deletes what it saved, and the links you added or hid
  to its things.
- **Agents**, only if you turn them on, get what the command-line modes print, from the sources that
  are on: your Azure DevOps pull requests, their comments and their work items with the story each is for,
  pipelines, sprint, a work item's description, comments, its tasks' pull requests and the pull requests linked
  to it, and Copilot tasks and sessions, never Teams
  or GitHub; and, for the Copilot sessions on a work item's pull requests, found by their branches and
  the pull requests the Copilot app records with them, what Copilot recorded of their work: the latest
  checkpoint's overview and next step, and the last thing a session said, whether Show Links is on or
  not; with Pull Request Order on, the orders sessions told BriefBar, with what you changed in them, and your Azure
  DevOps pull requests' stages, with who set them. That goes to the agent's model, which may run in the cloud. Their
  only changes are to the pull requests BriefBar watches and the pipelines it pins, and, with Pull Request Order on, to
  the orders and stages it keeps, never to what you changed in a mission. Turning them on
  adds BriefBar to the Copilot CLI's MCP servers, with the CLI's own `copilot mcp add`, and installing
  its plugin uses `copilot plugin`: BriefBar never reads the CLI's configuration, where other servers'
  settings are. **Install** asks VS Code or Cursor
  to add it, with their own install links, and never reads or writes their settings either.
- **Programs it runs**, such as the Azure CLI, the GitHub CLI and the Copilot CLI, never get its
  permissions: macOS would otherwise let them use BriefBar's Full Disk Access.
- **Teams' widgets start hidden**, and so does the Overview widget: a widget puts your chats on the
  desktop, where anyone who sees your screen, or your screen share, can read them. With **Show
  Message Previews** off, the widgets and lists show only how many messages are new.
- Its log never contains names, messages, titles or IDs.

## FAQ

### Why do Teams and pull requests sent in chats need Full Disk Access?

Notification Center keeps notifications in a database under
`~/Library/Group Containers/group.com.apple.usernoted`, which macOS protects. Full Disk Access is the
only permission that lets an app read it. Teams reads nothing else there but Teams' notifications.
It also reads how far you've read each chat from Teams' own data, in Teams' container, which macOS
protects the same way. Azure DevOps' **Pull Requests Sent in Chats**, if you turn it on, reads every
app's, and keeps only the links to pull requests, and the messages that name one by its title alone,
in memory.

### Will a Teams, Copilot or macOS update break it?

It could: Notification Center's database, Teams' notifications, Teams' own data and the Copilot app's
files aren't documented. BriefBar checks them every time it reads them, and says what changed instead
of guessing. For Teams, **Copy Diagnostics** describes the database's structure and what BriefBar
could read of Teams' own data, without your data. If Teams changes how it keeps its read markers,
chats you read in Teams stay unread in BriefBar until another rule reads them.

### How do Teams and Copilot update without polling?

Notification Center and the Copilot app keep what BriefBar shows in SQLite databases, Teams keeps how
far you've read each chat in a LevelDB database, and each of the Copilot app's agents writes a log
file. They write every change to disk as it happens, so BriefBar watches those files with kqueue and
FSEvents, and reads them again only when they change.
[How it works](how-it-works.md) has the details.

### Why does Azure DevOps poll instead of getting pushed updates?

Azure DevOps can only push changes through service hooks, which need a project administrator and a
server on the internet. So BriefBar asks every minute: about 10 to 25 small requests a minute, and
right away when you open the list, when your Mac wakes, and when it's back online. Your sprint and
pipelines add a few requests a minute, and only while something shows them; opening a work item's
details adds two or three. After you merge a pull request, its pipelines add a few more, while they
run.

### Why isn't a pull request assigned to my team shown?

Azure DevOps' search for "pull requests I review" only matches you, not the groups you're in. Pull
requests where you were added yourself, including by a policy, are shown. To follow one of your team's
anyway, watch it: **Watch a Pull Request…** in **Settings › Pull Requests** takes its link. GitHub's source
lists only the review requests made to you by name too, and can't watch a team's.

### Why does a failed build show only its first error?

Azure DevOps doesn't include a build's errors with a pull request's policies, so BriefBar reads the
build's timeline once, as it does for a pinned pipeline, and shows where it failed and the first
error there, such as "shop-web CI · Run unit tests: 2 tests failed in DeliveryEstimateTests." Until the
timeline has been read, or when it can't be, the list names the build that failed. For the rest, click the
build in the pull request's details, in BriefBar's window: it opens there with its errors, the tests that
failed and the end of its log, read as it opens. ↗ beside it opens its run in Azure DevOps.

### How does it pick my team's sprint?

The first time, it looks through your teams for one with a sprint going on today. When several have
one, it picks the team with the most work assigned to you, and keeps it. Choose another team from the
Sprint page's team menu. Azure DevOps keeps calling a team's last sprint "current" after it's over,
when the team stops planning sprints: BriefBar shows no sprint then. To see another of the team's
sprints, before or to come, choose it from the Sprint page's title, or step to it with **‹ ›**; the page
shows the one going on again once BriefBar starts again, and the rest of BriefBar always does.

### Why does Send Work to Copilot use the Copilot CLI?

It's the agent the GitHub Copilot app runs, on your Mac, with your sign-in, tools, MCP servers,
skills and instructions, and it can work on its own while nothing is open. A work item's new session starts
in the Copilot app instead, unless you choose the CLI, but only through BriefBar's extension, with
**Send Prompts to Copilot Sessions** on: the app's own link for a new session asks you to confirm in the
app, can't choose the model, and takes only repositories on GitHub. Copilot in Azure DevOps works in the cloud, without your tools and MCP servers. To go on with a
task, choose **Continue in Terminal** in its menu: that resumes the same session, in its worktree. To
hand a task to one of the Copilot app's sessions instead, such as the one that opened the pull request,
choose it in the window's session menu, under **Where It Goes**.
Copilot loads a repository's own skills, MCP servers and hooks only from a folder you trust: when you
trust a repository's folder in Copilot, its worktrees get the same trust.

### Why do some Copilot sessions show less detail?

Questions, plans, permission prompts and the current step come from the agent's log on this Mac. A
session without a local log only shows Running, Interrupted or Idle, based on the Copilot app's own
flags.

### Which languages can it summarize?

Apple Intelligence summaries use the languages Apple's on-device model supports, which depend on your
macOS version. For others it may still
manage; if not, Teams says it can't summarize that language yet, Azure DevOps shows no brief, and the
brief across sources keeps BriefBar's own words. These on-device summaries need Apple Intelligence
turned on in System Settings. The plain-language brief works without it.

**Summaries** of work items, pull requests and sessions use Apple Intelligence too when the Copilot CLI
isn't installed, unless you choose a model through Copilot. Through Copilot, they go through the Copilot
CLI, don't need Apple Intelligence, and their language support depends on that model.

### Why isn't it notarized?

Notarization needs a paid Apple Developer Program membership, which this free project doesn't have.
So macOS asks you to allow the app the first time you open it, as described in [Install](#install).
Each release is built from its tagged source by [GitHub Actions](../.github/workflows/release.yml), with
an attestation you can [verify](../SECURITY.md#verifying-a-download). You can also build it yourself.

### How do I know an update is genuine?

Each update, and the file that announces it, is signed with the project's private key. BriefBar
installs an update only if both signatures match the public key built into the app. Only the
maintainer holds the private key, and so does the release workflow, which can use it only after the
maintainer approves the release. Every release is also signed with the same certificate, which is
what keeps Full Disk Access. [SECURITY.md](../SECURITY.md#how-updates-are-verified) has the details.

### Why did clicking BriefBar switch my other display's Space?

That's macOS, and a click on any app's menu-bar item does it. With **Displays have separate Spaces**
on, each display has a menu bar of its own, and it can still belong to an app you've moved away from:
switching another display to a different Space doesn't change it. A click anywhere in that menu bar
first makes that app active. If its windows are in a Space you switched away from, macOS switches back
to that Space, as it does when you switch to the app with ⌘-Tab. An item that does nothing when clicked
causes it too, so BriefBar can't prevent it. Its list does stay on the display you clicked. While you're
in BriefBar's Settings or window, the menu bar is BriefBar's, so clicking its items leaves you there.

### How do I troubleshoot it?

The app binary has command-line modes, and logs to the system log:

```sh
APP="/Applications/BriefBar.app/Contents/MacOS/BriefBar"   # ~/Applications after make install
"$APP" --help
"$APP" --dump                     # what each source that's on shows
"$APP" --json                     # the same, as JSON, with each source's counts, also by state
"$APP" --watch --source copilot   # one source's changes as they happen
"$APP" --render ~/Desktop/render  # the menu bar, its lists, widgets, window and Settings, as PNGs
"$APP" --diagnose                 # Teams: the database's structure only, safe to share
"$APP" --orgs                     # Azure DevOps: your organizations
"$APP" --chats                    # Azure DevOps: the pull request links and titles in every app's notifications
"$APP" --teams                    # Azure DevOps: your teams, and which have a sprint going on today
"$APP" --sprint                   # Azure DevOps: your team's current sprint
"$APP" --pipelines                # Azure DevOps: the pipelines you pinned, with their latest runs
"$APP" --wait <link> --timeout 15 # Azure DevOps, for agents: wait on one of your pull requests
"$APP" --check-updater            # that the updater can't use BriefBar's permissions
log show --last 10m --info --predicate 'subsystem == "com.asaf.BriefBar"' --style compact
log show --last 1d --predicate 'subsystem == "org.sparkle-project.Sparkle"' --style compact   # updates
```

Run from Terminal, Teams' modes, `--chats` and `--render` use Terminal's Full Disk Access, for
Notification Center and Teams' own data alike. They run
only from a shell like that: started as an app, with `open` say, BriefBar has its own Full Disk
Access, and whoever started it could read its output, so it refuses every mode but `--help` and
`--check-updater`, which read nothing of yours. Teams' modes and `--render` never read the unread
chats that BriefBar saved: any program can run the app's binary, so only the app itself reads them.
They show what Notification Center has now, and count as unread only what arrived since BriefBar
last read it (while BriefBar runs, the last minute or so). So they usually show fewer unread chats
than BriefBar, and never one that Notification Center has already dropped. Azure DevOps' part of
`--dump`, `--json` and `--watch` leaves out pull requests sent in chats, which only the app keeps,
in memory: `--chats` lists the links and titles Notification Center has, without asking a model about
titles. Except for `--diagnose`, which is safe
to share, their output shows your own chats, names, titles and sessions, so keep it to yourself.
`--demo --render` draws made-up data instead.

## Contributing

[CONTRIBUTING.md](../CONTRIBUTING.md) explains how to build, test, and try the app with made-up data for
every source. Please report security issues privately, as [SECURITY.md](../SECURITY.md) describes.

## License

Copyright © 2026 Asaf Manassen. BriefBar is free software, licensed under the
[GNU General Public License v3.0 or later](../LICENSE).

Microsoft, Microsoft Teams, Azure and Azure DevOps are trademarks of the Microsoft group of companies.
GitHub and GitHub Copilot are trademarks of GitHub, Inc. Apple Intelligence is a trademark of Apple Inc.
