# Contributing to BriefBar

Bug reports, ideas and pull requests are welcome.

## Getting started

You need an Apple silicon Mac (M1 or later), macOS 26 or later and Swift 6.2 or later. Xcode works, and
so do just the Command Line Tools.

```sh
git clone https://github.com/mnsn/brief-bar.git
cd brief-bar
make test    # run the tests
make demo    # run the app with made-up data for every source (Ctrl-C to quit)
```

`make demo` writes made-up Teams notifications in Notification Center's layout to `build/demo/teams`
and a made-up Copilot data directory to `build/demo/copilot`, and starts the app with `--demo`, which
turns every source on in preferences kept in memory. Azure DevOps makes up its own pull requests,
links sent in chats, sprint, pipelines and tasks sent to Copilot, and never runs `az`, `git` or
`copilot`, reaches Azure DevOps or reads Notification Center. Use it to work on the UI and to take
screenshots without showing your own chats, pull requests or sessions. `make demo ARGS=--window` also
opens the window.

Settings › Appearance offers independent presentation options, three of which a new install starts with on
(`NewInstall`), and the size of the text on windows' pages. The demo starts as a new install does, with its look, but
keeps an item for each section in the menu bar, so that its pictures show each source's list. `--demo --render` also
draws each option on its own and all of them together (`interface-*`), the window with its largest text in the demo's
look (`interface-textSize-window`), plus the Appearance page as the demo has it and with every switch on. These
examples use in-memory preferences and never create live menu-bar items or widgets, change your layout, or enable
optional features in the installed app.
Views set fonts with `.font(size:)` and `.font(style:)` from `BriefBarUI`, never `.font(.system(size:))`
or `.font(.headline)`, so their text follows the text size on windows' pages (`TextSizeTests` checks);
size anything that must fit that text, such as a label's column, by the `textScale` environment value.
AppKit draws a bordered, prominent or glass button's title, and a menu's, in the control's own font whatever font is
around it: give it a `ControlLabel`, whose font follows the text size. Draw a borderless menu with `labelMenuStyle()`,
and use `SegmentedPicker` and `SplitMenuButton` rather than a segmented `Picker` or a `Menu` with a primary action, whose
titles AppKit draws at a fixed size whatever their labels say.

Other targets:

```sh
make build              # debug build
make plugin-test        # test BriefBar's extension for the Copilot app's sessions, with Node
make demo-check         # check that each source's made-up data lands in the expected groups and states
make check-boundaries   # check that only AzureDevOpsCore and GitHubCore use the network, only
                        # BriefBarCore starts programs, and only ThisMac opens, copies or asks anything,
                        # or beeps
make signing-key-check  # check what keeps signing keys safe, in throwaway keychains (it asks nothing)
make release-notes-check # check the release notes in changes/, and test the script that gathers them
make updater-check      # check, on a copy of build/BriefBar.app, that its updater can't use its permissions
make update-rehearsal   # install an update through the updater, in copies of build/BriefBar.app
make render             # draw the menu bar, lists, widgets, window and Settings from your own data into render/
make screenshots        # render the README's pictures from the demo data, and its tours if ffmpeg is installed
make readme-tour        # redraw the README's animated tours from those pictures (brew install ffmpeg)
make app                # build BriefBar.app into ./build, signed ad hoc
make install            # build the app, copy it to ~/Applications and open it
make signing-identity   # optional: a certificate that builds are then signed with, to keep Full Disk Access
make pppc-profile       # a configuration profile that grants the built app Full Disk Access, for MDM
make package            # what a release ships: the Apple silicon app, checked and zipped, in build/release
make icon               # regenerate Resources/AppIcon.icns
```

Builds are signed ad hoc, so each one needs Full Disk Access again: turning BriefBar off and on in the
list keeps the old build's signature, so run `tccutil reset SystemPolicyAllFiles com.asaf.BriefBar`
(or remove it with −) and add it again with +. [Signing](#signing) has the optional certificate that
keeps the access, and what `make package` needs.

These read your own data, for the sources that are on in the installed app, or the ones `--source`
names. They run only from a shell, such as Terminal's: started as an app (`open`), BriefBar refuses
them. Teams' modes read Notification Center with Terminal's Full Disk Access, never the unread chats
the app saved, so they count as unread only what arrived since the app last read Notification Center:

```sh
make run                          # the app, from a debug build, with its own preferences
make dump ARGS="--source copilot" # what a source shows
make watch                        # changes as they happen
make diagnose                     # Teams: the structure only, without names, messages or IDs
```

`BriefBar --chats` lists the pull request links in every app's notifications, as **Pull Requests Sent
in Chats** finds them, with Terminal's Full Disk Access. The other modes leave pull requests sent in
chats out: only the app has them, in memory. `--teams`, `--sprint` (`--team <name>`,
`--mine`) and `--pipelines` (`--search <text> --project <name>` to find more) print what the Sprint
and Pipelines sections show. They read the app's settings but never change them.

[How it works](docs/how-it-works.md) explains the sources, the permissions, the menu bar, the signing
and the updates.

## Project layout

```text
Sources/BriefBarCore/          shared, with no UI: file watching (FSEvents, kqueue), read-only SQLite,
                               timestamps, ProcessRunner (every program BriefBar starts), and the models
                               of the sources you turned on and of where sections show
Sources/NotificationCenterDB/  Notification Center's database: the records of the apps a source asks for
Sources/ChromiumIndexedDB/     Chromium's IndexedDB on LevelDB, read in place: Snappy, LevelDB's tables
                               and log, IndexedDB's keys, and Blink's and V8's value formats
Sources/TeamsCore/             Teams' notifications and read markers, the unread rules, the encrypted
                               unread chats
Sources/AzureDevOpsCore/       Azure DevOps: sign-in with the Azure CLI, the client (networking),
                               the engines (pull requests, sprint, pipelines), groups, notifications, the
                               brief, and the links people send you in chats
Sources/GitHubCore/            GitHub: sign-in with the GitHub CLI, for each account it's signed in to, the client
                               (networking: one read-only GraphQL query each), and the pull requests' groups
Sources/CopilotCore/           the Copilot app's database and event logs, and session statuses
Sources/CopilotTasks/          Send Work to Copilot: the prompt, your login shell's environment, finding
                               the Copilot CLI, the git worktree, starting a run and following it from
                               its session log, and forking a session or asking one a side question
                               through the CLI's server; and BriefBar, and its plugin, among the CLI's MCP
                               servers and plugins
Sources/BriefBarUI/            shared app code: the source protocol, menu-bar drawing, desktop widgets,
                               the windows' look, the notifier, Full Disk Access, the on-device model,
                               Launch at Login, and the agents' server (--mcp)
Sources/TeamsUI/               each source's app code: its lists, settings, widget and command-line
Sources/AzureDevOpsUI/         modes, and its BriefBarSource
Sources/CopilotUI/
Sources/GitHubUI/
Sources/BriefBar/              the app: sources and consent, menu-bar items, widgets, windows, Settings,
                               starting the updater, the command line and --render
Sources/BriefBarUpdater/       the updater: Sparkle, in a helper app inside BriefBar.app, with library
                               validation off and none of BriefBar's permissions
Resources/CopilotPlugin/       BriefBar's plugins for Copilot, which the app installs only when you ask: a
                               marketplace on this Mac with two plugins, one whose skill is /briefbar,
                               and one with BriefBar's extension for the Copilot app's sessions
Tests/                         Swift Testing suites for the shared code, each source's core and some of
                               its app code, with made-up data
Tests/CopilotPlugin/           the tests of that extension, with Node's test runner (make plugin-test)
Tests/Fixtures/                made-up data that other programs wrote, such as an IndexedDB that
                               Microsoft Edge wrote (Tests/Fixtures/ChromiumIndexedDB/make-fixture.html)
scripts/                       app bundling, signing and checks, the optional signing certificate,
                               releases (their keys, signing and appcast), the boundary and demo checks,
                               the demo data, the MDM profile and the icon
windows/                       BriefBar for Windows, in development: a WinUI 3 app with its own README
docs/                          the user guide, How it works, the README's pictures (make screenshots) and the
                               website: index.html, with its styles and script in docs/assets
.github/workflows/             CI, releases and the website
changes/                       the release notes of the pull requests merged since the last release
```

Each source's code came from its Pulse app (Teams Pulse, ADO Pulse, Copilot Pulse) and keeps its
names, such as `ConversationStore` and `PRStore`, so changes there can be brought over.

## Debugging

The app binary doubles as a command-line tool (`BriefBar --help`). These variables point a source at
other data:

| Variable | For |
|---|---|
| `BRIEFBAR_TEAMS_DB`, `BRIEFBAR_TEAMS_STATE_DIR` | Another Notification Center database, such as `build/demo/teams/db2/db`, and its state. With another database, BriefBar keeps the key of the unread chats in a file next to that state instead of the keychain |
| `BRIEFBAR_TEAMS_CACHE` | Other data laid out as Teams' own (`EBWebView`, with `<profile>/IndexedDB/https_teams.<domain>_0.indexeddb.leveldb` folders), for Teams' read markers. With another Notification Center database, BriefBar reads Teams' own data only through this |
| `BRIEFBAR_COPILOT_DIR` | Another Copilot data directory, such as `build/demo/copilot` |
| `BRIEFBAR_AZ` | Another `az` |
| `BRIEFBAR_COPILOT_CLI` | Another `copilot`, for Send Work to Copilot |
| `BRIEFBAR_CHAT_LINKS_DB` | Another Notification Center database for Azure DevOps' pull requests sent in chats, such as one the tests make, which needs no Full Disk Access |
| `BRIEFBAR_RENDER_SUMMARIES=1` | `--render` summarizes Teams' unread chats first, and words the brief across sources, with the on-device model, in its likeliest words: the same each time, and in each part that `--part` draws |
| `BRIEFBAR_RENDER_TEXT_SIZE=150` | `--render` draws windows' pages with that text size, as **Text Size in Windows** does (100 to 150) |

With `--demo`, Teams and Copilot read only what these variables name, never your own data. Chats from
Notification Center's own database are only ever saved by the installed app, with the key in the
keychain, and only the running app reads them back: the command line and `--render` never use that
key, even run from the installed app, since any program can run its binary. With another database,
they use its key file.

BriefBar reads these variables, and runs its command-line modes and `--render`, only with the
permissions of the app that started it, such as Terminal. Started as an app (Finder, a login item,
`open`), or by a program that disclaimed it, it has its own Full Disk Access, so it ignores the
variables that point a source at other data, and refuses those modes ([Ground rules](#ground-rules)).
Run `make demo`, `make demo-check` and the rest from a shell, as the Makefile does.

Diagnostics go to the system log, each source under its own category:

```sh
log show --last 10m --info --predicate 'subsystem == "com.asaf.BriefBar"' --style compact
```

## Building with only the Command Line Tools

- `make test` passes Swift Testing's macro plugin folder to the compiler explicitly. Without it,
  `swift test` sometimes fails with "plugin for module 'TestingMacros' not found".
- The `@State`, `@Entry` and `#Preview` SwiftUI macros aren't available without Xcode, so the views
  use a small `@LocalState` property wrapper instead of `@State`, and environment values are written
  out by hand.
- `--render` can't draw Liquid Glass (`glassEffect`, the glass button style) or materials, so views draw a
  stand-in when `isRendering` is set (`Sources/BriefBarUI/WindowStyle.swift`).

## Ground rules

- **Every source is off until you turn it on, and so is anything else not everyone would want.** Nothing
  turns one on by itself: not an update, not a new source, not a migration. While a source is off, don't
  read its data or check its access. A feature that does more than show what a source reads, such as
  letting agents use BriefBar, starts off too, says what it does first, and does nothing, adds nothing
  and registers nothing until you turn it on.
- **Say what a source reads.** When a source starts reading something new, update its
  `SourceDescription`, and say so in your release notes, under Descriptions ([Release notes](#release-notes)): the
  release raises its `version`, so whoever turned it on sees the change before it reads more.
- **Only Azure DevOps and GitHub use the network**, each only its own service: to Azure DevOps every
  request a GET, and to GitHub one fixed GraphQL query, never a mutation. Neither writes, but for the
  changes `ADOWrite` lists, your reply in a pull request's thread, a thread's status, your own comment
  edited or deleted, a tag added to or taken off a pull request, the sprint a task or bug of yours is
  in, its iteration, moved on My Work, a work item's state, chosen on the Sprint page or My Work, or by moving
  its card on My Work's Board, and a dependency between two work items, linked or taken away from a line
  of My Work's Map, which only `ADOClient.send(_:as:)`
  sends, only with **Make Changes in Azure DevOps** on, off by default, and only when you click one, or
  move a card: never by itself, from agents, the command line or the demo. A new kind of change is a case there,
  behind the same setting, with its tests, and its description says it.
  Teams and Copilot make no network requests, and neither does anything else but the updater,
  Sparkle, which fetches only this project's releases, and only if you allow it. Networking code goes
  in `AzureDevOpsCore` or `GitHubCore`, and `make check-boundaries` fails if any other module uses
  networking APIs.
- **Start programs only through `ProcessRunner`**, or `RunningProgram` and `DetachedProgram` for those
  that keep running, all in `BriefBarCore`, which keep them from using BriefBar's privacy permissions.
  `make check-boundaries` fails if any other module starts one.
- **Nothing acts for you unless you ask.** BriefBar starts Copilot, which changes code, pushes, opens
  pull requests and replies on them as you, only when you send a work item, or one of a pull request's
  actions, with **Send Work to Copilot** on: never by itself, on a schedule, after an update or in the
  demo.
- **Agents get what the command line prints, and only once you let them.** `--mcp` is a command-line
  mode, under the same rules, and answers only while `AgentAccess` holds your consent. When agents get
  something new, a tool or another source's data, say so in your release notes, under Descriptions, as `Agents:`:
  the release raises `AgentAccess.version`, so they wait until you've seen it. It serves only the sources that are
  on (`--source` narrows them, never adds one),
  gives no Teams data, and never writes to a source. A tool that changes something changes only
  BriefBar's own lists, says so (`readOnly: false`), keeps the demo's changes in memory, and tells a
  running BriefBar with `AgentChanges`, whose notification carries nothing. The Copilot CLI's
  configuration changes only through its own commands (`CopilotMCPRegistration`, and
  `CopilotPluginRegistration` for BriefBar's plugins, which only **Install**, **Send Prompts to
  Copilot Sessions**, **Pull Request Order** and **Updates from Copilot Sessions** install), when you turn
  agents on or off or ask on the Agents page, and other agents' apps get BriefBar only through their own install
  links (`AgentApp`), which ask you first: BriefBar never reads or writes their settings. It changes a
  plugin marketplace only once it knows it's its own, in an app with BriefBar's bundle identifier, never
  by its name or its folder's name alone, and never with `--force`. The plugins'
  skills (`Resources/CopilotPlugin`) only say how to use the tools: what they name must be what `--mcp`
  lists, which `CopilotPluginTests` checks, and a new plugin is listed in `scripts/check-app.sh` too. The other plugin holds only BriefBar's extension for the
  Copilot app's sessions, which has no tools, hooks or commands, acts only on the requests BriefBar
  writes for its own session, and never logs or keeps a prompt: for a prompt BriefBar asks it to report on,
  it writes only how that prompt's turn goes, from the SDK's events (`turn.mjs`); `Tests/CopilotPlugin` checks it.
- **Whoever starts BriefBar as an app chooses its arguments and environment, and can read its
  output.** Started by LaunchServices (`open --env … --stdout … --args …`), or by a program that
  disclaimed it, BriefBar has its own Full Disk Access (`Attribution.itself`). So nothing a caller
  chooses may decide what it reads with that access, or carry what it read anywhere the caller can
  read: no command-line mode or `--render` runs (`CommandLineAccess`), only `--help` and
  `--check-updater`, which read nothing of yours; `-key value` arguments don't reach its preferences,
  its standard output and error go to `/dev/null`, and the variables that point it at other data are
  read only through `Attribution.environment`, which is empty then. A test fails if code reads the
  environment anywhere else (`environ` included), until it's checked and listed with its reason; and
  `BuiltAppTests` starts the built `BriefBar` both ways, responsible for itself, where `--chats` and
  `--render` refuse, and plainly, where `--chats` lists a made-up copy's link. Variables that move where
  macOS keeps your files, such as `HOME`, which chooses the keychain, are put back first thing
  (`LaunchEnvironment`): add any other you find there. Keychain items go in the login keychain by its
  file (`KeychainKeyStore`), never the default keychain, which any program running as you can change.
  Find files in your home folder through `UserHome`, never FileManager's home folder, its search paths
  or `~`; a test checks.
- **Keep library validation on in BriefBar.** It links only Apple's libraries and has no entitlements.
  Code that needs other libraries, or library validation off, belongs in the updater or another helper
  app that holds no permissions, started as a `RunningProgram`. `scripts/check-app.sh` fails
  otherwise.
- **Never change what a source reads.** Open Notification Center's database and the Copilot app's
  database read-only, keep reads short, and never run SQL that writes, including checkpoints and any
  `PRAGMA` setting but one: `SQLiteConnection` sets `temp_store = MEMORY` on every connection, which
  writes nothing to the database and keeps what a query sorts out of temporary files. Never copy them.
  Teams' own LevelDB is read in place too, without taking its lock (`ChromiumIndexedDB`), and only for
  its read markers.
- **Only unread chats touch the disk**, encrypted, and only until they're read. Summaries, read chats,
  Teams' read markers and anything else about chats stay in memory.
- **Nothing from Notification Center goes to the preferences**, which any program running as you can
  read with `defaults read`: the links people send in chats, and which of the pull requests listed
  only because of them you've seen, stay in memory. `ChatLinkSettingsTests` checks that the
  preferences hold none of it. Only the app itself is given Notification Center for them
  (`ChatReading.notificationCenter()`); everything else gets the inert default, so tests, the demo and
  `--render` never read it. `ChatReadingTests` checks that, with a stand-in.
- **Summaries stay on the Mac.** Use `SystemLanguageModel.default`, through `OnDeviceModel`, never
  Private Cloud Compute or any other model. A brief across sources says a chat's text only while Teams
  shows message previews, and asks the model only as each source's settings allow. The one exception
  is a Copilot model explicitly chosen in **Summaries** (`StorySummaries`), off until you turn it on,
  which defaults to Apple Intelligence without replacing saved model choices. It asks the Copilot
  CLI only when you click **✨ Summarize with Copilot**, with no tools at all (`CopilotSummarizer`), and
  never with anything from Teams, or from the notifications that sent you a pull request
  (`ItemStory.sharedSentence`, `LinkedItem.sharedStatus`); keep it that way. The other exception is a
  Copilot model explicitly chosen for **Check Titles**, in **Pull Requests Sent in Chats**
  (`ReviewRequestChecker`), which defaults to Apple Intelligence: it asks the Copilot CLI, with no tools,
  whether a notification that names a pull request only by its page's title asks you to review it,
  sending that one notification's text and nothing else, as each comes rather than when you click, and
  keeps the answer in memory only. A local summary or check failure must never fall back to Copilot.
  The demo uses made-up answers for both providers.
- **No content in logs.** Log counts, states and errors, never names, messages, titles or IDs.
- **Use made-up data.** Real chats, pull requests and sessions are private, and often confidential.
  Don't put them in tests, screenshots, issues or pull requests. `--diagnose` output is safe to share,
  and so are the pictures from `--demo --render`; the other modes' output isn't, and neither are the
  pictures `--render` draws from your own data.
- **Logic goes in the core modules**, free of UI code and covered by tests. A source's app code shows
  what its core publishes, and keeps some of your data, such as which pull requests you've seen, in
  its preferences, or Teams' saved chats: test what it keeps, and who can read it, in its own tests
  (`Tests/AzureDevOpsUITests`, `Tests/TeamsUITests`).
- **Tests leave nothing behind.** They write only to temporary directories, and keep settings in
  `MemorySettings`, or `MemoryDefaults` where code takes a `UserDefaults`: a UserDefaults suite leaves
  a file in `~/Library/Preferences`, even once removed.
- **Tests open nothing on your Mac.** BriefBar opens links, files, apps and System Settings, brings
  another app forward, shows files in the Finder, puts text on the clipboard, asks in alerts and panels,
  and beeps only through `ThisMac`, which refuses each in a test process. Its SwiftUI links are made
  with `ThisMac.link(to:label:)`, and a view with links in its text has `.opensLinksThroughThisMac()`,
  as `RichTextView` does. `make check-boundaries` fails when any other code does them, by what the
  compiled code calls. A test stands in for what its code would do there, as `showForTests` does for
  showing a session in the Copilot app, and a suite whose code can get there has `.opensNothing`, which
  fails a test that doesn't. It sees what the test's task does, and the tasks it starts: code that gets
  there in a detached task carries `ThisMac.noting` into it, as delivery's sender does. A test that
  presses keys does it in a `TestWindow`, where a key nothing takes goes quietly: AppKit beeps for it.
- **Never block a thread while waiting for async work.** Swift's cooperative pool has a thread per core,
  so code that blocks one of them until a task finishes (on a semaphore, say) can hang where there are
  few cores, as on CI's runners, and blocking the main actor that way hangs as soon as the task needs
  it. Await the work instead; the command-line modes, which are synchronous, use
  `SourceCommandLine.wait`. `make test` runs with a single thread in the pool
  (`LIBDISPATCH_COOPERATIVE_POOL_STRICT=1`), so such a wait hangs on any Mac.
- **Leave that thread to the async code under test.** On CI every test runs in one process, all at once,
  so whatever else runs in the pool there holds up every other test. A stand-in, a fixture's work, a
  scan of the sources or a test of synchronous work that takes long goes on `TestThreads`, a task
  executor of the tests' own: `Task(executorPreference: TestThreads.shared)`,
  `withTaskExecutorPreference(TestThreads.shared)`, or the `.onTestThreads` trait for a whole test.
- **Keep the code's own timers out of what a test checks.** On CI a test may get its turn a minute or more
  after it started, and a store's ticker, a look again every half minute or an engine's safety rescan can
  fire meanwhile and read again. Unless the test is about that timer, turn it off, as `liveStore` does
  `GitHubStore`'s (`ticks`), or make it an hour, as `TagChangesTests` does its `checkEvery` and the
  engines' tests their `safetyInterval`.
- **Don't run the main run loop from a test.** Await what a window or control does instead (`until`),
  which leaves the main actor to other tests meanwhile. Swift runs that run loop for the whole test
  process and ends the process, with status 0, as soon as it returns. AppKit makes it return once a
  test has it wait for an event, as VoiceOver's press does when it clicks a control: give that test's
  suite `.keepsTheMainRunLoopRunning`. `make test` fails when a test process ends before it's done.
- **The formats are undocumented.** When you rely on a new field, handle its absence and add a test
  with a small made-up sample.

## Pull requests

- Keep each pull request focused, and describe the change users will see.
- Run `make test`, `make check-boundaries` and `make demo-check` first, and `make plugin-test` when you
  change BriefBar's extension for the Copilot app's sessions. CI runs them on macOS 26 and
  checks the signing keys' protection, on Apple silicon only, and packages the app and checks its updater when
  the pull request changes what they use ([CI](#ci)).
- Update the README, or [How it works](docs/how-it-works.md), when behavior or settings change.
- For UI changes, include before and after screenshots from `make screenshots`, never of your own data.
- Write what users will notice in a new file of your own in `changes/`, never in `CHANGELOG.md`, and when a source
  reads something new, or agents get something new, say so there too, rather than raising a version
  ([Release notes](#release-notes)).

`main` requires a pull request, CI's `Build and test (macos-26)` job and the Windows workflow's
`Build and test (windows-2025)` job to pass on its branch, and all review conversations to be resolved. The branch
needn't be up to date with `main`: pull requests don't conflict over release notes or versions, so those that are
ready merge one after another, without CI running again. A second person's approval isn't required, so a solo
maintainer can merge their own pull request. Force-pushing to `main` and deleting it are blocked.

### Release notes

A pull request that changes something users will notice writes its release notes in a new file of its own,
`changes/<branch>-<YYYYMMDD-HHMMSS>.md`: its branch's name, with `-` for any `/`, and the UTC date and time you make
it (`date -u +%Y%m%d-%H%M%S`), such as `changes/asmanass-microsoft-faster-ci-20261108-021500.md`. It never writes them
in `CHANGELOG.md`, so that no two pull requests conflict over them, and never edits a notes file that's already on
`main`: a later pull request from the same branch writes a new file. The release gathers every file into its section
of `CHANGELOG.md`, in the order their pull requests merged, and deletes them (`scripts/prepare-release.sh`). Write the
bullets as `CHANGELOG.md`'s are: one for each change users will notice, with a bold lead, for users, and the lines that
go on with it indented by two spaces. A change users won't notice needs no file.

When a source reads something new, update its `SourceDescription`, but leave its `descriptionVersion` and its `/// N:`
lines as they are: say it under `## Descriptions`, after the source's name, as its doc line would, without the number.
When agents get something new, do the same for `AgentAccess.version`, as `Agents:`. Then, after `After this update:`,
say what changed, for users, naming each source, since other pull requests' notes go on the same bullet:

```markdown
- **Edit and delete your comments.** With **Make Changes in Azure DevOps** on, a comment you wrote in a pull request's
  details has **Edit** and **Delete…**, in its **⋯** and right-click menus.

## Descriptions

Azure DevOps: with Make Changes in Azure DevOps, your own comment edited, a PATCH of what it says, or deleted, a
DELETE of it, each when you click it.

After this update: with Make Changes in Azure DevOps on, Azure DevOps edits and deletes your comments when you click.
```

The names are `Teams:`, `Azure DevOps:`, `Copilot:`, `GitHub:` and `Agents:`. The release raises each version that
changed once, with a doc line of what each pull request said, and ends its section with the bullet that starts
**After this update, Azure DevOps asks you once to look at what it reads, and waits until you have.**, followed by
what they said after `After this update:`. So between releases, a description on `main` can say more than its version
did: users install releases, which raise it, so they're asked all the same, but a build from `main` doesn't ask again.

`make test` checks the notes first, and that no version, its numbered doc lines or `CHANGELOG.md` changed since the last
release, in a second (`scripts/prepare-release.sh --check`); `make release-notes-check`, which CI runs, tests that
script too. A new source goes in its lists.

A pull request that wrote its notes under `## Unreleased` in `CHANGELOG.md`, or raised a version, moves them as it
merges `main`:

1. Copy its bullets from `## Unreleased` into a new `changes/<branch>-<YYYYMMDD-HHMMSS>.md` as they are, then make
   `CHANGELOG.md` what `main` has: `git checkout origin/main -- CHANGELOG.md`.
2. For each version it raised, a source's `descriptionVersion` or `AgentAccess.version`, put back `main`'s number,
   take out the `/// N:` line it added, and put that line's text, without its number, under `## Descriptions` in the
   file, after the source's name.
3. Under `After this update:`, say what changed, from its "After this update, …" bullet without the bold sentence, or
   from the sentence that said so at the end of another bullet, and take that bullet or sentence out: the release
   writes it.
4. Run `scripts/prepare-release.sh --check`.

## Signing

Builds from source are signed ad hoc, so there's no key on your Mac that anything could sign as
BriefBar with, but each build needs Full Disk Access again (see above). To keep it across rebuilds,
`make signing-identity` creates **BriefBar Signing** in your login keychain, with a key that no app may
use without asking and that can't be exported. Each build then asks for your login password twice,
for the updater and the app: click **Allow** only while your build is signing, never **Always Allow**
([why](docs/user-guide.md#keeping-full-disk-access-across-rebuilds)). `make app` refuses to sign with a key
that some app may use without asking, signs with the certificate's SHA-1 rather than its name, and
checks the signature's certificate afterwards. `scripts/make-signing-identity.sh --check` reads the
key's protection, `--replace` makes a new certificate and `--delete` goes back to ad hoc.
`make signing-key-check` tests all of that in throwaway keychains, without asking anything.

`make package` signs with a certificate, as a release does. CI uses a throwaway one in a throwaway
keychain (`scripts/ci-signing-identity.sh`), whose key `codesign` may use without asking. You can
package with one too, without a certificate of your own, but don't give such a build Full Disk Access:

```sh
export BRIEFBAR_SIGNING_KEYCHAIN="$(scripts/ci-signing-identity.sh)"
make package
security delete-keychain "$BRIEFBAR_SIGNING_KEYCHAIN" && rmdir "$(dirname "$BRIEFBAR_SIGNING_KEYCHAIN")"
```

[How it works](docs/how-it-works.md#signing) explains why.

## CI

`.github/workflows/ci.yml` runs on every push to `main` that changes more than docs and BriefBar for Windows, on
pull requests, and when started by hand. A new run cancels the one in progress on the same pull request or branch,
`main` included.

- It builds and tests on Apple silicon on macOS 26, and tests BriefBar's extension for the Copilot app's
  sessions with the runner's Node. It runs the boundary and demo checks on the tests' build, rather than building
  the app again, and `make signing-key-check`.
- On every push to `main` and every run started by hand, it also packages the arm64 app with a throwaway
  certificate, signs its update with a throwaway key, the way a release does (`scripts/appcast-dry-run.sh`),
  checks that its updater can't use BriefBar's permissions (`scripts/test-updater-isolation.sh`), installs an
  update through it (`scripts/update-rehearsal.sh`), and uploads the package as the `BriefBar` artifact.
- A pull request does that only when it changes what packaging uses beyond what the tests build and check:
  anything but the Swift code in `Sources`, the tests, the docs, the Markdown at the top and the pull request's
  own release notes, in `changes/`. The updater's code counts, and so does the code that starts it and talks to it,
  which the package's checks run; `scripts/ci-changes.sh` lists them. So a pull request that changes
  `scripts/`, `Resources/`, the `Makefile`, `Package.swift` or a workflow packages the app, and one that changes
  only the app's code, its tests, its docs and its release notes doesn't, and says so in the run's summary: its
  optimized build happens on `main`, which packages every change.
- A pull request that changes only BriefBar for Windows (`windows/` and its workflow) builds nothing for
  the Mac: `scripts/ci-changes.sh` says what changed, and the build job still runs, on Linux, skipping
  every step, so its required check passes.
- Before it builds, it checks the release notes in `changes/`, and that no pull request changed a description's
  version or `CHANGELOG.md`, against the last release's tag, and tests the script that gathers the notes
  (`make release-notes-check`).
- Intel builds and checks aren't supported.
- Every run builds from scratch. A cached build folder would save a minute or two on a typical pull request, but
  Swift's incremental builds can miss a change: from a cache, a correct change failed its test, because a file that
  reads a struct wasn't compiled again when another file changed the type of one of its fields; built from scratch,
  it passed.

`.github/workflows/codeql.yml` scans the Swift code and the workflows with CodeQL on the same pushes
to `main`, weekly, and when started by hand, never on pull requests, since the Swift scan holds a
macOS runner for twenty to thirty minutes. A new scan cancels the one in progress. Its alerts are
under **Security**, so check them before you approve a release.

`.github/workflows/windows.yml` checks BriefBar for Windows' (`windows/`) formatting, runs its tests, builds it
for x64 and Arm64 on Windows and checks its third-party notices, on pushes to `main` that change it, on every pull
request, and when started by hand.
A pull request that doesn't change it skips the build, which counts as passing, so `main` can require it.

`.github/workflows/pages.yml` publishes the [website](#website) on GitHub Pages, on pushes to `main` that change it or
the pictures it shows, and when started by hand. A pull request that changes them checks that every file the page
names is there, such as a picture that `make screenshots` no longer draws. Publishing needs **Settings › Pages ›
Source** set to **GitHub Actions**.

## Website

The website, [mnsn.github.io/brief-bar](https://mnsn.github.io/brief-bar/), is `docs/index.html`, with its styles and
script in `docs/assets` and no build step: open the file in a browser to see it. It shows the README's pictures from
`docs/images`, so `make screenshots` updates both, in light or dark as the Mac's appearance is, unless the visitor picks
one. To visitors who'd rather not see motion, it shows a still of the trail instead, its first frame, which
`make readme-tour` cuts from the GIF. It says what the README says, shorter: when a change makes the README wrong,
check the website too.

## Releasing

Releases are built and signed by GitHub Actions, not on a maintainer's Mac.

1. On the branch the release merges from, with all of `main` merged and the tags fetched, run
   `scripts/prepare-release.sh 0.2.0 2026-11-30`, with the new version, three numbers, and the date, today's if you
   leave it out. It sets the version as `CFBundleShortVersionString` in `Resources/Info.plist`, gathers the notes in
   `changes/` into a section at the top of `CHANGELOG.md`, `## 0.2.0 - 2026-11-30`, in the order their pull requests
   merged, raises the version of each description they changed, with its doc line, ends the section with **After this
   update, …** when one changed, and deletes the notes ([Release notes](#release-notes)). It changes only those files,
   in the working tree, and nothing unless it can do all of it, so it's safe in a throwaway worktree; `--main <ref>`
   names the branch the pull requests merged into, if it isn't `origin/main`. The section becomes the release notes,
   on GitHub and in the app's update window: read it, then commit it all, the deleted notes too, as
   "Prepare BriefBar 0.2.0". The build sets `CFBundleVersion` to the same version. Sparkle compares it to decide
   whether a release is newer, so a release fails unless its version is higher than every earlier tag.
2. Merge the changes into `main` through a pull request. If no runner picks a CI job up, start the
   workflow again from **Actions** with **Run workflow**.
3. Tag the commit that merged the release, and push the tag. If a pull request with notes merged into `main` after the
   release was prepared, its change and its notes aren't in the release: tag the release's merge if that pull request
   merged after it, or the release's own commit, "Prepare BriefBar 0.2.0", if it merged before. The release workflow's
   `make test` refuses a tag whose commit still has notes in `changes/`, which would ship a change without them, and
   without raising the versions of the descriptions it changed.

   ```sh
   git tag v0.2.0
   git push origin v0.2.0
   ```

4. Approve the release once CI has passed on `main`: in the run under **Actions**, click
   **Review deployments**, select `release` and click **Approve and deploy**.

The tag starts the [release workflow](.github/workflows/release.yml). Its first job checks the
version and the changelog, then builds and tests the Apple silicon app on macOS 26, signed with a
throwaway certificate. After your approval, the second job signs the app again with the release
certificate (`scripts/sign-release.sh`), checks that it's the certificate in
`Resources/ReleaseRequirement.txt` and deletes it from the runner. It then signs the zip and writes
`appcast.xml` (`scripts/make-appcast.sh`), checks the signatures with the public key
(`scripts/verify-appcast.swift`), attests both files, and publishes the release with `BriefBar.zip`,
its SHA-256, `appcast.xml` and the changelog section. Last, it points the Homebrew cask,
`Casks/briefbar.rb` in [mnsn/homebrew-tap](https://github.com/mnsn/homebrew-tap), at the release, with
the zip's SHA-256 (`scripts/update-homebrew-cask.sh`), but never back to an older version. If that step
fails, the release is out all the same: set `version` and `sha256` in the cask by hand, from the
release's `BriefBar.zip.sha256`.

The app and its updater are built only for arm64. Sparkle derives
`<sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements>` from the app's binary, and
`scripts/verify-appcast.swift` requires it before publication, so Intel Macs aren't offered an
incompatible update.

BriefBar needs macOS 26 or later. Sparkle copies the app's `LSMinimumSystemVersion` into the appcast's
`<sparkle:minimumSystemVersion>`, and `scripts/verify-appcast.swift` requires it to be the one in
`Resources/Info.plist`, so a Mac on an older macOS isn't offered an update that won't open there: it
keeps the version it has. `scripts/check-app.sh` fails unless the updater's `Info.plist`,
`Resources/BriefBarUpdater-Info.plist`, and the binaries, from `platforms` in `Package.swift`, need that
macOS too, so raise the three together. The Homebrew cask's minimum, `depends_on macos:` in
[mnsn/homebrew-tap](https://github.com/mnsn/homebrew-tap), is changed in the tap by hand, since
`scripts/update-homebrew-cask.sh` sets only its version and SHA-256.

### The release keys

A release needs two private keys, which only the `release` environment and the maintainer's password
manager hold. `scripts/make-release-keys.sh` makes both, once, in memory, and copies them one at a
time to the clipboard for the environment's secrets. They're never written to a file or stored in a
keychain, so no program on the maintainer's Mac can use them. The clipboard keeps them on that Mac:
Universal Clipboard doesn't offer them to other devices, and clipboard managers skip them.

- **The release certificate**, **BriefBar Release**, signs the app. macOS ties Full Disk Access to
  it, so every release must be signed with the same one, or every user loses the access. It's a
  certificate of its own, never one in a keychain like **BriefBar Signing**: anything that could sign
  with it could sign itself as a release and inherit BriefBar's Full Disk Access on every Mac, so it
  exists only where it's needed. That's also why builds from source don't share Full Disk Access with
  the releases. Secrets: `RELEASE_CERTIFICATE_P12` and `RELEASE_CERTIFICATE_PASSWORD`.
  `Resources/ReleaseRequirement.txt` holds the designated requirement it gives the app, and the
  release workflow refuses to publish an app that doesn't have it.
- **The update signing key** signs each update and the appcast. Installed apps accept only updates
  signed with the key that matches `SUPublicEDKey` in `Resources/Info.plist`. It's an Ed25519 key in
  the form Sparkle's `generate_keys -x` exports, but kept out of the keychain, where any program could
  export it with `generate_keys`. Secret: `SPARKLE_PRIVATE_KEY`.

The environment also holds **the tap's deploy key**, `HOMEBREW_TAP_DEPLOY_KEY`, an SSH key that can
push to [mnsn/homebrew-tap](https://github.com/mnsn/homebrew-tap) only. Whoever has it decides what
`brew install` downloads, so it's kept only there too, but no installed app depends on it, so the
password manager needn't keep a copy. If it leaks or is lost, delete it in the tap's
**Settings › Deploy keys**, and make a new one in a folder that you delete right after:

```sh
ssh-keygen -t ed25519 -N '' -C 'mnsn/brief-bar release workflow' -f key
gh repo deploy-key add key.pub --repo mnsn/homebrew-tap --allow-write --title 'mnsn/brief-bar release workflow'
gh secret set HOMEBREW_TAP_DEPLOY_KEY --env release --repo mnsn/brief-bar < key
```

To set up a repository:

1. In its **Settings › Environments**, create an environment named `release`. Under
   **Deployment protection rules**, turn on **Required reviewers** and add the maintainers. Under
   **Deployment branches and tags**, choose **Selected branches and tags** and add a rule for the tag
   pattern `v*`. For a solo maintainer, leave **Prevent self-review** off so the person who pushes
   the tag can approve the release.
2. Run `scripts/make-release-keys.sh` in Terminal. For each secret it copies, click
   **Add environment secret** in the environment, paste the value, and name it as the script says.
   Paste each into your password manager too: it keeps the only other copy. The script writes the
   public halves only once you've copied all three, and refuses to run again after that.
3. Commit the public halves it wrote, `Resources/Info.plist` and `Resources/ReleaseRequirement.txt`,
   and push.
4. Give the environment the tap's deploy key, with the commands above.

Never put either private key anywhere else: in a file you keep, a keychain, a command-line argument
or a log. Don't change `SUPublicEDKey` or the release certificate either, unless one leaks or is
lost, and then never both in one release: Sparkle accepts an update with a new certificate or a new
update signing key, not both.

- If the update signing key leaks, run `scripts/make-release-keys.sh --new-update-key`. It sets the
  new public key in `Info.plist` and copies the new private key for your password manager, but the
  next release must still be signed with the old key, which installed apps know: keep the old
  `SPARKLE_PRIVATE_KEY` until it's out. `scripts/make-appcast.sh` refuses that mismatch, so sign that
  release by hand with Sparkle's `sign_update`. Then replace the secret, and later releases are
  signed with the new key. If the key is lost, the installed apps can't be updated anymore: publish
  a release with a new key and ask users to download it by hand once.
- If the release certificate leaks or is lost, run `scripts/make-release-keys.sh --new-certificate`
  and replace the two certificate secrets. Users lose Full Disk Access with the next update and have
  to grant it again, so say so in its release notes.

## License

BriefBar is licensed under the GNU General Public License, version 3 or later. By contributing, you
agree that your contributions are licensed under the same terms, and that those to BriefBar for Windows
(`windows/`) come with its additional permission too, in [GPL-ADDITIONAL-PERMISSION.md](GPL-ADDITIONAL-PERMISSION.md).
