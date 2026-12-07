<p align="center">
  <img src="docs/images/icon.png" width="112" alt="BriefBar's icon">
</p>

<h1 align="center">BriefBar</h1>

<p align="center">
  <strong>Everything that needs you, in your Mac's menu bar.</strong><br>
  Pull requests, GitHub Copilot sessions, your Azure DevOps sprint and Microsoft Teams chats, in one place.<br>
  See what's next, get the short version from AI, and hand the next step to Copilot.
</p>

<p align="center">
  <a href="https://github.com/mnsn/brief-bar/releases/latest/download/BriefBar.zip"><img src="https://img.shields.io/badge/Download_for_macOS-0A84FF?style=for-the-badge&logo=apple&logoColor=white" alt="Download BriefBar for macOS"></a>
</p>

<p align="center">
  or <code>brew install --cask mnsn/tap/briefbar</code><br>
  <sub>Free and open source · macOS 26 or later · Apple silicon</sub>
</p>

<p align="center">
  <a href="https://github.com/mnsn/brief-bar/releases/latest"><img src="https://img.shields.io/github/v/release/mnsn/brief-bar?label=latest" alt="Latest release"></a>
  <a href="https://github.com/mnsn/brief-bar/actions/workflows/ci.yml"><img src="https://github.com/mnsn/brief-bar/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue.svg" alt="License: GPL v3"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme-tour-dark.gif">
    <img src="docs/images/readme-tour-light.gif" width="900" alt="BriefBar's items in the menu bar, each with its counts. Copilot's list opens from its item, with the sessions waiting for you and those running, then Azure DevOps' list of the pull requests that need you; then their page in the window, and My Work, from the sidebar: Up Next, and the Board, with your tasks and pull requests in their stages' columns; then its Map: teammates' pull requests in a band of their own, then a graph of what waits for what, down to the steps left">
  </picture>
</p>

- **See what needs you at a glance.** Live counts for your pull requests and Copilot sessions in the menu bar; one
  click for a brief and a single list across Azure DevOps, GitHub, Copilot and Teams. Or a widget on your desktop, or
  the full window.
- **Know what's next.** Every pull request's stage, Up Next's pick of what to fix, review and follow up next, and a
  Board to move them along.
- **See what waits for what.** My Work puts your sprint's tasks on the Board beside your pull requests, and its Map
  draws what holds what, down to the steps left, such as tests or enabling it in production.
- **Follow the work, not the notifications.** Open a story to see its tasks, pull requests, builds and the Copilot
  sessions working on them, and who it's waiting on.
- **Get the short version.** AI summaries of a work item, pull request or session: where it stands, what's left and
  the next step.
- **Hand the next step to Copilot.** Send a task, review comments, a failing build or merge conflicts to Copilot, with
  the context filled in; ask a session where it stands; push and reply once it's fixed.
- **Private by default.** No account and no telemetry. Every source starts off, and says what it reads before you turn
  it on.

<p align="center">
  <a href="https://github.com/mnsn/brief-bar/releases/latest/download/BriefBar.zip"><strong>Download BriefBar</strong></a> ·
  <a href="#get-started">Get started</a> · <a href="docs/user-guide.md">User guide</a> · <a href="CHANGELOG.md">What's new</a>
</p>

## See what needs you at a glance

BriefBar starts with one item in the menu bar that adds up every source's counts: pull requests that need you, failed or
are ready to complete, and Copilot sessions waiting for you, done or stopped. Click it for one list of everything by
state, or give each source an item of its own, with its own counts and list, as here; an update keeps the items you
have. Put a widget on your desktop, or open the window for everything, with a page for each source. Every row reads the
same way: its title, why it's there and where, what someone wrote, and a quiet last line with a pull request's stage and
what's still left; point at a row for its actions, which its right-click menu always has.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-copilot.sessions-dark.png">
    <img src="docs/images/menubar-copilot.sessions-light.png" width="640" alt="BriefBar's items in the menu bar, one for each source with its counts; Copilot's list is open, with three sessions that need you, one waiting for your answer, one with a plan to review and one asking permission, then the sessions still running">
  </picture>
</p>

| Source | What you can follow |
|---|---|
| **Azure DevOps** | Pull requests needing your reply or review, failures and ready-to-complete work, with what's left before each of yours can complete and, with Pull Request Order, its stage; your team's sprint, its other sprints and your open work in every sprint, and work-item details; pinned pipelines and pipelines after your merges. |
| **GitHub Copilot** | Sessions running, waiting for your answer, ready for plan review, finished or stopped, with the work items and pull requests they're on. Works with the Copilot app, or with local CLI sessions when the app isn't installed. |
| **GitHub** | Reviews requested from you by name, and your pull requests with changes requested, failing checks, conflicts or approvals, for every account the GitHub CLI is signed in to, such as your work account and your own. |
| **Microsoft Teams** | Unread one-to-one, group and meeting chats from notifications on your Mac, with optional message previews and on-device summaries. |

Hide what you don't need. To read long descriptions and comments, hold **⌘** and scroll in a window to
make its text bigger. A new install starts with **Clearer States and Counts**, **Aligned Titles** and **Simple Layout
Choices** on, in **Settings › Appearance**; an update keeps the look you have, so turn them on there for the same.
[Layouts and appearance options →](docs/user-guide.md#menu-bar-widgets-and-windows)

## Know what's next

Turn on **Pull Request Order** in **Settings › Pull Requests**, and each Azure DevOps pull request shows its stage, in
color: **In progress**, **Your review**, **Teammate's review**, **Approved**, **Can merge**, **Waits for another PR** or
**Merged**. BriefBar works it out from Azure DevOps and your Copilot sessions, and with agents on, the sessions working
on your pull requests update it as they go. A failed build, or changes someone wants, marks a pull request where it is:
BriefBar moves one back itself only when it loses its approval, or Azure DevOps can no longer complete it. Click a
stage to change it, or **Finished My Review**, as you point at its row, to pass a pull request on to your teammates.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/azureDevOps-pull-requests-board-window-dark.jpg">
    <img src="docs/images/azureDevOps-pull-requests-board-window-light.jpg" width="900" alt="The Pull Requests page: a brief, Up Next with the pull request to fix next, your next review and the next to follow up on, then the Board, with a column for each stage and what's next in it marked Next; first a Reviews lane of teammates' pull requests, each with its author's initials and name: one gray as it waits for Sam's changes, two that ask for your review and one you approved, faded; then a lane for each mission, naming your next steps in it">
  </picture>
</p>

- **Up Next**, at the top of the Pull Requests page, picks your next steps: the pull request to fix next, from any
  stage, such as one of yours that needs a reviewer; your next review; and the next of yours to follow up on in a
  teammate's review, saying who hasn't reviewed it yet and for how long. Choose another yourself, and BriefBar keeps it
  until that pull request moves on. What waits on Azure DevOps or another pull request stays on the Board, each column's
  first card marked **Next**.
- **The Board** has a column for each stage and a lane for each mission. Drag a card to another column, or press
  **⌘→** or **⌘←**, to change its stage. Click a column's title to fold it to a strip; in a narrow window, BriefBar
  folds the columns you need least, so those where it's your move stay in sight. A teammate's pull request shows whose
  it is, on its card, its row and the Map: their initials and first name. Teammates' in none of your missions get a
  **Reviews** lane, first, which folds to a line that counts them, such as **2 waiting for Sam · 1 approved**, while
  none needs you, and a band of their own on the Map. One you approved stays in **Approved**, faded, until it merges,
  and one that waits for its author's changes is gray.
- **By Mission** puts together the pull requests that go together, such as a stack's, a story's or a task's in several
  repositories, in the order they merge where BriefBar can tell: from stacked branches, and what Copilot sessions tell it. **Map** draws each mission in
  merge waves. Apple Intelligence names each mission on your Mac, and suggests a split when one has become two pieces
  of work.

Stages, missions and what you choose are BriefBar's own: nothing changes in Azure DevOps.
[Pull Request Order, Up Next and the Board →](docs/user-guide.md#azure-devops)

## See what waits for what

With Pull Request Order on, turn on **My Work Page** too, a preview, in **Settings › Pull Requests**, and Up Next and the
Board move to a page of their own in the window, **My Work**, right before Pull Requests. **+ Sprint Tasks** puts your
sprint work on the Board beside your pull requests, from **To start** to **Completed**, and Up Next picks the one to
**Start next**; **+ All My Tasks** adds your open tasks and bugs outside the sprint. **Map**, in its header, draws the
same work as a graph of what holds what.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/azureDevOps-my-work-map-window-dark.jpg">
    <img src="docs/images/azureDevOps-my-work-map-window-light.jpg" width="900" alt="My Work's Map, under Up Next: first a Reviews band of teammates' pull requests, one gray as it waits for its author's changes and one you approved, faded; then a graph for each mission of its pull requests, tasks and steps, in waves, Now, Then and Later, each line going from what comes first to what waits for it, down to the steps left, such as load testing the retries and enabling them in production; with Parents set to Features, the feature that work is part of comes after it, joined by a lighter line, and related pull requests sit together in a dashed box">
  </picture>
</p>

- **Waves of work.** Your pull requests, tasks and the steps left, such as tests or enabling it in production, go in
  columns from **Done** and **Now** to **Then** and **Later**, by mission or all together. Uncheck **Done** to leave out
  what's done.
- **Edit it as you go.** Drag from a card onto what waits for it to draw a line, click a line to take it away, and add
  the steps left with **+ Step**. Every change has **Undo**.
- **Linked with Azure DevOps.** The Map draws the dependencies Azure DevOps links between work items. With **Make
  Changes in Azure DevOps** on, click a line to link it there, click a task's state, yours or a teammate's, to close it
  or set it active, as on the Sprint page, and drag your work's card on the Board to another column to set its state.
- **Parents and related work.** Each parent Azure DevOps gives your work, such as a task's story and that story's
  feature, comes after all that's part of it, as it waits for it to close, joined to it by a lighter line. **Parents**
  says how high they go: **Stories** at first, then each of your team's backlogs up to **All**, or **None**, and someone
  else's show only with **Others' work**. Work that Azure DevOps links as Related sits together in a dashed box.
- **Others' work.** Check **Others' work** to see, faded, a teammate's task that yours waits for, and add any of the
  sprint's with **+ Task**.
- **✨ Ask Copilot** has a session read the code and the work, and tell BriefBar what waits for what, the steps left
  too.

The Map's steps and lines are BriefBar's own: nothing changes in Azure DevOps unless you change it there, with **Make
Changes in Azure DevOps** on. [My Work and its Map →](docs/user-guide.md#azure-devops)

## Follow the work, not the notifications

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme-trail-dark.gif">
    <img src="docs/images/readme-trail-light.gif" width="900" alt="From a story on the Sprint page to its bug, the bug's pull request and the Copilot session that opened it, each a click away">
  </picture>
</p>

Turn on **Show Links** in **Settings › Links & Summaries** to connect work items, pull requests and sessions.
BriefBar picks up Azure DevOps' work-item links, the pull requests Copilot records with its sessions,
and sessions on a pull request's branch. You can also link things yourself from a row's right-click
menu or by pasting a link.

Open a story, bug or task on the **Sprint** page. **Where It Stands** brings together its linked pull
requests, their builds and Copilot sessions, with what needs you first, and **Waiting on** names who
acts next: you, a reviewer or Copilot. Click through without leaving BriefBar:

- **Work item:** description, acceptance criteria, tasks, attachments and discussion.
- **Pull request:** reviewers and votes, comments waiting on you, conflicts, builds and failure details, and one
  click to its Copilot session or to the worktree it works in, in your editor, a terminal or the Finder.
- **Session:** its question or plan, progress notes, what's been done, what's next and its last response.

A task's right-click menu, and its details, open its Copilot session with **Open in Copilot** and its pull request with
**Show Pull Request**, a click away. The Sprint page's title picks another sprint, before or to come, which **‹ ›** step
through, or **All My Open Work**: your open tasks and bugs in every sprint, under their stories, what you left in sprints
that are over first, after the sprint going on.

Links you add stay in BriefBar; they don't change Azure DevOps, GitHub or Copilot.
[How linking works →](docs/user-guide.md#links)

## Get the short version with AI

**“Where does this stand, what's next, and who is it waiting on?”** Turn on **Summaries** in
**Settings › Links & Summaries**, with Show Links on. A work item's summary reads it and its linked work, down
to pull requests' comment threads and what each Copilot session was asked and answered, and gives a
headline, the next step and whose it is, and a few points on what's done, left or blocking. Pull
requests and sessions get one too: on their page, or under their row from **✨**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/rows-summary-pull-requests-dark.jpg">
    <img src="docs/images/rows-summary-pull-requests-light.jpg" width="900" alt="Pull requests with linked work and an inline summary explaining the remaining review feedback and the next action">
  </picture>
</p>

<details>
<summary><strong>Which model writes them, and what it sees</strong></summary>

| | What you get | Where it runs |
|---|---|---|
| **Summaries** | Summaries of work items, pull requests and sessions as you open them, or only when you ask, using what BriefBar knows about them and their links | Claude Haiku 5.5 by default when the Copilot CLI is installed: the details go through your signed-in Copilot CLI to GitHub Copilot, one request on your Copilot plan each, and you can choose any model from Haiku, the cheapest, to Claude Opus 5.5, the most capable. Or Apple Intelligence on your Mac, the default without the CLI: free, with Apple Intelligence available and enabled, and no Copilot requests, but a small model that often gets details wrong. Either way, nothing from Teams is included and no tools are allowed: summarizing cannot change files or take actions. |
| **Chat summaries and the brief** | Summaries of unread Teams chats and more concise briefs about what needs you | Apple's on-device model, on your Mac. Requires Apple Intelligence, available and enabled. |
| **Missions' names and splits** | With Pull Request Order on, a short name for each mission By Mission shows, and a suggested split when its pull requests look like different pieces of work, from the titles of its Azure DevOps pull requests, their work items and stories, and the Copilot sessions on them | Apple's on-device model, on your Mac, never a Copilot model. Requires Apple Intelligence, available and enabled. |

Summaries of your work are written **as you open** a work item's details or a page, never in the
background, and the card says what it's about to do first, with **Not Now**; or, if you choose, **only
when you ask**. One that's still current shows again as it was; BriefBar marks a summary **Out of
date** when its inputs change, and writes a new one when you ask, or as you open it once it's ten
minutes old. BriefBar keeps summaries in memory; with a Copilot model, the Copilot CLI also keeps its
summary sessions locally. When Apple Intelligence can't write one, BriefBar says why and never tries
Copilot instead. The app and its plain-language brief work without either AI feature.

</details>

## Hand the next step to Copilot

Turn on **Send Work to Copilot** in **Settings › Send to Copilot**, and the next step is a click away, with its context already
in the prompt. Review, edit or copy the prompt, then choose where it goes, such as the session that's already on the
work or a new one, and the model.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/azureDevOps-copilot-composer-dark.jpg">
    <img src="docs/images/azureDevOps-copilot-composer-light.jpg" width="640" alt="Send Work to Copilot composer with an editable task prompt, session destination, repository and model options">
  </picture>
</p>

- **Send a task** from the Sprint page. Copilot starts a new session in the Copilot app, where you can follow and steer
  it, or works on its own with the Copilot CLI; either way in a new worktree, then pushes a branch and opens a pull
  request as you.
- **Fix a pull request** with **Fix Comments**, **Fix the Build**, **Resolve Conflicts** or **Pre-review**, or a single
  comment's **Fix**. A failed build has **✨ Explain the Failure**, and merge conflicts list the files that conflict.
  **Fix with Copilot…** is on notifications too, when your build fails, someone comments or your pull request conflicts.
- **Ask a session** where it stands, or why it changed something, with **Ask…**. It answers aside, in a copy of the
  session, so nothing in it changes.
- **Ship the fix** with **Push & Reply**, which commits and pushes all a session changed and replies on the threads it
  fixed, as you. Or check **Push and reply once it's fixed** in a comment's **Fix** or **Fix All**, for Copilot to do
  the same once it's fixed: the composer names any other fixes in the session that would go too, and a thread it
  changed nothing for gets a reply saying why.
- **Or do it yourself.** With **Make Changes in Azure DevOps** on, reply to comments, resolve threads, edit or delete
  your own comments and change tags, as you, without opening Azure DevOps; on the Sprint page, set a story, bug or
  task to **New**, **Active**, **Closed** or another of its states from its state's menu, and on My Work, drag your
  work's card, in the sprint or out of it, to another column, such as **In progress** or **Completed**, to set its state
  there, and link the Map's lines as predecessors and successors.

Fixes don't push unless you ask, and Pre-review changes and posts nothing. Turn on **Send Prompts to Copilot
Sessions** in **Settings › Agents**, and BriefBar sends a prompt to one of the Copilot app's sessions itself, or to a
fork of it, rather than copy it for you to paste, and starts a task's new session in the app; it's off by default,
since it adds a small extension to each of the app's sessions.
[Copilot actions and their limits →](docs/user-guide.md#sending-to-a-session-thats-already-there)

## Works with your agents

Turn on agents in **Settings › Agents**, then install the **Copilot plugin** there to use **/briefbar** in the GitHub
Copilot app or CLI:

| Ask | Get |
|---|---|
| `/briefbar` | What needs you across Azure DevOps and Copilot; in the Copilot app, an inbox you can search, sort and group. |
| `/briefbar 5101` | Where the work item stands, what's done, what's left and who it waits on. |
| “Fix the comments on !4102” | In the Copilot app, the pull request's own session, a fork of it or a new one, which you can follow and steer. |

- **Sessions keep BriefBar current.** With **Updates from Copilot Sessions** on, sessions tell BriefBar the work items
  and pull requests they're working on, and the pull requests they open. With **Pull Request Order** on, they also set
  their pull requests' stages as they go, such as Your review once they've pushed their work.
- **Sessions don't sit waiting on pipelines.** Once one pushes, it ends its turn, and if the build fails, BriefBar's
  notification offers **Fix with Copilot…**. For a short build its next step needs, a session can wait with
  `BriefBar --wait`, for up to two hours, and carry on with what it prints.
- **Any MCP agent.** BriefBar is also an opt-in **MCP server**, with install actions for VS Code and Cursor. Agent tools
  expose Azure DevOps and Copilot data, not Teams or GitHub.

[Agent setup and available tools →](docs/user-guide.md#agents)

## Get started

1. Install with [Homebrew](https://brew.sh):

   ```sh
   brew install --cask mnsn/tap/briefbar
   ```

   Or download [**BriefBar.zip**](https://github.com/mnsn/brief-bar/releases/latest/download/BriefBar.zip)
   from the [latest release](https://github.com/mnsn/brief-bar/releases/latest), unzip it and move
   **BriefBar** to **Applications** before opening it.
2. The app isn't notarized by Apple, so either way macOS blocks the first launch: click **Done**, then
   go to **System Settings › Privacy & Security › Open Anyway** and confirm. On a managed Mac, check
   your organization's policy first.
3. In BriefBar's Settings, turn on only the sources you want. Each explains what it reads before
   you consent.

| To use | Set up |
|---|---|
| **Azure DevOps** | Install the Azure CLI (`brew install azure-cli`) and run `az login`, or use **Sign In…** in Settings. No personal access token. |
| **GitHub** | Install the GitHub CLI (`brew install gh`) and run `gh auth login`, or use **Sign In…** in Settings; **Add Account…** there signs in to another of your accounts. Authorize the CLI for your organization's SSO if needed. |
| **Copilot sessions** | Your local Copilot app or CLI session files. No extra sign-in for BriefBar to show them. |
| **Teams** | Grant BriefBar **Full Disk Access** using its setup guide. It reads Teams notifications and local read markers, not your complete chat history. |
| **Connected work and summaries** | Turn on **Show Links**, then optionally **Summaries**, in **Settings › Links & Summaries**. Summaries use Claude Haiku 5.5 through the [Copilot CLI](https://docs.github.com/copilot/how-tos/copilot-cli) when it's installed and signed in, or another model you choose there; without it, Apple Intelligence. |

You can enable **Launch BriefBar at Login** and allow automatic update checks, in **Settings › General**. Later releases install
through the built-in updater, even if you installed with Homebrew (`brew upgrade` skips BriefBar
unless you add `--greedy`), and keep Full Disk Access.
[Full installation guide, managed Macs and building from source →](docs/user-guide.md#install)

## Your data and your choices

**No BriefBar account. No telemetry. Nothing starts acting on your work unless you ask.**

Sources are read-only, but for one opt-in: with **Make Changes in Azure DevOps**, off by default,
BriefBar posts your replies in pull requests' threads, sets threads' statuses, edits and deletes your own
comments, adds and removes pull requests' tags, moves a task or bug of yours to your team's current or next
sprint on My Work or the Sprint page, sets the state you choose for a work item on the Sprint page or My Work, or by moving its card on My
Work's Board, and links or unlinks the dependencies a line of My Work's Map stands for, as you, only when you click or
move it.
Azure DevOps and GitHub use
your existing CLI sign-ins, and Teams and Copilot tracking reads files on your Mac. Full Disk Access is needed for
Teams and the optional **Pull Requests Sent in Chats**, not for ordinary pull-request or session tracking.

Links, summaries, Pull Request Order, Send Work to Copilot, Make Changes in Azure DevOps and agent access each start
off. Once you turn summaries on, they send the details of the work you open to GitHub Copilot when the Copilot CLI is
installed, to be written by Claude Haiku 5.5; choose Apple Intelligence in their setting to keep them on your Mac, as
they are when the CLI isn't installed. Sending work gives an agent permission to act within that action's limits.
Teams content never goes to Copilot summaries or BriefBar's agent tools. A message that names a pull request only by its
title goes to GitHub Copilot only if you choose a Copilot model for **Check Titles**, under **Pull Requests Sent in
Chats**, rather than Apple Intelligence, on your Mac.

[Full privacy details](docs/user-guide.md#privacy) · [Security and download verification](SECURITY.md)

## Learn more and contribute

[Website](https://mnsn.github.io/brief-bar/) · [User guide and FAQ](docs/user-guide.md) ·
[How it works](docs/how-it-works.md) · [Contributing and demo mode](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) ·
[Report a bug or suggest a feature](https://github.com/mnsn/brief-bar/issues)

On Windows? [BriefBar for Windows](windows/README.md) is in development, with the same four sources in a bar docked to
the top of each display.

BriefBar is an independent project, not affiliated with or endorsed by Microsoft or GitHub.
Copyright © 2026 Asaf Manassen. Licensed under [GPL v3.0 or later](LICENSE).
