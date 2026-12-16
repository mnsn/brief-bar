# How BriefBar works

BriefBar is one app with four sources: Microsoft Teams, Azure DevOps, GitHub Copilot and GitHub. This
explains how it decides what a source may do, then how each source reads what it shows. The first
three come from Teams Pulse, ADO Pulse and Copilot Pulse, and work as those apps did.

## Sources, and turning them on

A source is off until you turn it on in Settings, on a page that says what it reads, where it connects
and what it needs (`SourceDescription`). Turning it on is your consent, which BriefBar records with
the version of that description (`SourceChoices` in `Sources/BriefBarCore`):

- A source is on only while the preferences hold your consent for it. When there's nothing saved, or
  it can't be read, nothing is on. A source that an update adds, or one this version doesn't know, is
  off: nothing but turning it on adds consent.
- When a source starts reading more, its description's version goes up. A source you turned on for an
  earlier version then pauses, until you've seen what it reads now and kept it on.
- While a source is off, BriefBar doesn't read its data or check its access: no Notification Center,
  Teams' own data, saved chats or keychain item for Teams, no `az` or Notification Center for Azure
  DevOps, no `~/.copilot` for Copilot, and no `gh` or GitHub for GitHub.
- Turning a source off stops it, takes its sections out of the menu bar, widgets and windows, removes
  its notifications, from Notification Center and the [Notifications page](#the-notifications-page),
  and deletes
  what it saved: Teams' encrypted unread chats, their key and its state; which Azure DevOps pull
  requests each account has seen or taken off Needs You; which Copilot sessions you've cleared. GitHub saves nothing but its
  settings. The links you added or hid to its things, with [Show Links](#links), go too. Its settings
  stay. The links
  to pull requests people sent you are kept in memory only, and forgotten with it.

Settings' sidebar (`SettingsView`) has General, then a page for each source, with its settings while it's on, under
Sources; Menu Bar, Widgets, Windows and Appearance, under Display; and, under Features, the pages for what BriefBar does
across sources: Pull Requests, Links & Summaries, Notifications, Send to Copilot and Agents. The window keeps its width,
so a row's line stays beside its control, and the height you give it (`SettingsWindowController`). Every page is one
grouped form, its header first (`SettingsPageHeader`, `settingsForm()` in `Sources/BriefBarUI/SettingsStyle.swift`), and
each setting a row with what it does for you in a line, and the rest behind ⓘ (`SettingRow`, `SettingInfoButton`). The
settings about pull requests are on **Settings › Pull Requests** (`PullRequestsSettingsPage`), from every source that
has some, each there and nowhere else in the window, under the sources whose pull requests it works with
(`PullRequestSettings`): Pull Request Order, with Azure DevOps' and GitHub's, then Azure DevOps' own, which its page
leaves out (`AzureDevOpsSettings.Place`). Send Work to Copilot is on **Settings › Send to Copilot** (`SendToCopilotPage`),
from the sources that have it (`BriefBarSource.sendToCopilotSettingsView`): Azure DevOps. They're kept where they always
were, under the same keys. A source's settings work only while it's on: while it's off or paused, those on the Pull
Requests and Send to Copilot pages show all the same, disabled, saying so, drawn from its settings alone, as a source
that's off reads nothing for them.

A setting that reads or sends more than its source's consent covered, Summaries, Send Work to Copilot, Make Changes in
Azure DevOps and Pull Requests Sent in Chats, says what as you turn it on, in a box under it, with Turn On and Cancel
(`ConsentToggle`), and it's on only once you click Turn On; turning it off needs no box, and one that can't be changed
meanwhile, as Summaries once Show Links is off, stops asking. A source's gear menu, and its widgets' right-click menus,
have only what you'd change in the moment: Teams' Show Message Previews, for screen sharing; Azure DevOps' Notifications
and Watch a Pull Request…; GitHub's Refresh Now; and the way to open each app. What you set once, such as a refresh
interval, how long things are kept, organizations, a prompt or a model, and Launch BriefBar at Login, is in Settings
only.

Pull Request Order keeps the names you give missions with **Rename…** (`MissionNames`, under `order.names`), by what
makes each mission: only names you typed, never one left as it was or set back to BriefBar's own, up to 200, of 80
characters at most. A name is forgotten once its mission hasn't shown for 14 days, counted only while Pull Request
Order, and what makes the mission, are on, and for a story's, once Show Links has read what each pull request is for
(`OrderFacts.seesStories`), or failed to: a pull request whose work items, or one of them, couldn't be read counts as
read, for no story, until a read gets them, rather than keep every story's mission unseen; with the order that makes it;
with the source whose things make it, as you turn that off; for a mission of your own, once no change of yours puts a
pull request in it, nor would Undo; and with
**Forget All Orders…**. As a mission's key changes, its name follows it, as Focus and your changes do
(`OrderBoard.successor`, below). The names Apple Intelligence gives missions with Azure DevOps' pull requests, on this
Mac (`MissionNamer`, `MissionNaming`), from their pull requests', work items' and sessions' titles,
are kept in memory only, and all go as you turn Azure DevOps off, with the answer under way. It's asked only for the missions in sight in a window that shows By Mission on screen: not
while that window is closed, minimized or covered, nor for one scrolled out of sight until it comes into it; and,
while Apple Intelligence is off or getting ready, BriefBar looks again every half minute, never on a Mac that can't run
it. No name goes to the log or to agents, and none you give goes to Apple Intelligence: it's asked with the name it
gave, or else BriefBar's own, to keep while that fits, each title quoted as data. Its answer is the name alone, by
guided generation (`OnDeviceModel.Shape`), and one that declines, asks or talks about the name rather than give one
leaves the mission's name as it was (`MissionNaming.clean`), by how such an answer opens, as "I'm sorry," or "Here's",
not a name that opens with the same word, as "Sorry page redesign", and one that holds a name's place, as "N/A" or
"Untitled"; a question is a name only when a title asks it.

It keeps the suggested splits you kept together too, by mission, as digests of references (`KeptTogether`, under
`order.splits`), and forgets them the same ways: see [Suggested splits](#suggested-splits).

## Permissions that macOS grants once

macOS gives some permissions to the whole app, and asks for them only once. That's why BriefBar's own
consent comes first.

- **Full Disk Access**, for reading Notification Center's database, and Teams' own data in its
  container. macOS has no prompt for it: a
  window (`FullDiskAccess` in `Sources/BriefBarUI`) walks you through System Settings. Teams
  registers when it starts and unregisters when it stops; Azure DevOps registers only while
  **Pull Requests Sent in Chats** is on. While none is registered, nothing checks the access or
  opens the window. When you turn off the last one, BriefBar offers to open the list, so you can
  remove it.
- **Notifications.** Azure DevOps asks when you turn it on. The one answer covers every source that
  posts notifications (`Notifier`), and a click goes to the source that posted it. macOS brings
  BriefBar to the front for a click, as when you open it again, usually just after the click itself
  arrives: opened at once, what the notification is about would open in your browser, say, and
  BriefBar would then come in front of it. So it opens once BriefBar is in front
  (`Notifier.handleReopen`, from `applicationShouldHandleReopen`), or half a second after the click at
  most, and BriefBar doesn't open its own list for that reopen.

### Programs BriefBar runs

macOS holds a process's "responsible process" accountable for what it does, and lets it use that
process's privacy permissions. A program that an app starts is attributed to the app. On this Mac,
Microsoft Teams' helper processes report Teams as theirs. So, once BriefBar has Full Disk Access, a
program it started would have it too. That includes:

- the Azure CLI, a Python program in a folder you can write to (`/opt/homebrew/bin`),
- the GitHub CLI, for the accounts it's signed in to and their tokens ([below](#github)),
- your login shell, which BriefBar asks where `az` and `gh` are, and which runs your shell's startup
  files,
- the Copilot CLI and git, when you send a work item to Copilot
  ([below](#send-work-to-copilot)): an agent that runs whatever commands it decides on,
- its updater, which loads Sparkle without library validation
  ([below](#the-hardened-runtime-and-library-validation)).

Every program BriefBar runs therefore goes through `ProcessRunner` (in `Sources/BriefBarCore`). It
starts the program with `posix_spawn` and its responsibility disclaimed
(`responsibility_spawnattrs_setdisclaim`, as Chromium does), so the program is responsible for itself
and gets only the permissions macOS gave it. That call is private to macOS, so it's looked up at run
time, and without it nothing starts. After starting a program, BriefBar asks macOS about it and logs a
fault if it has BriefBar's permissions after all. The updater, which runs alongside BriefBar
(`RunningProgram`), is checked before it runs: it starts suspended, and unless macOS holds it
responsible for itself, BriefBar ends it. So is the Copilot CLI (`DetachedProgram`), which runs in a
session of its own and goes on after BriefBar quits.

macOS checks privacy permissions against the executable it records as responsible when a program
starts: a disclaimed program's own (for a script, its interpreter), which it keeps when the program
goes on to run another, as a shell does; any other program gets its parent's. So BriefBar compares
that executable with its own (`Responsibility.isResponsibleForItself`), as it does to tell whose
permissions it has itself ([below](#programs-that-start-briefbar)): the process macOS names isn't
enough, as under the GitHub Copilot app's agents. With an older macOS that names no executable,
BriefBar compares process IDs. Tests (`startsProgramsResponsibleForThemselves`,
`startsAProgramResponsibleForItself`) check that programs BriefBar starts are responsible for
themselves, and a control (`aProgramStartedTheUsualWayIsntResponsibleForItself`) that the same
program started the usual way isn't, so they can fail wherever macOS names the executable: in
Terminal, on CI and under those agents alike. `scripts/test-updater-isolation.sh` also checks both
in an app that macOS opens, then BriefBar's updater the same way. The updater gets its input, its
output and `/dev/null`, and none of the descriptors BriefBar has open
(`passesTheProgramNoOtherDescriptor`).
`scripts/check-boundaries.sh` checks that no module but `BriefBarCore` uses `posix_spawn`, `Process`,
the C library's other ways to start programs, the script tasks (`NSUserUnixTask` and the others),
`NSAppleScript` or `OSAScript`.

Sparkle, in the updater, is a framework of its own, which that check doesn't read. It starts no program
either: its framework imports neither `posix_spawn` nor `NSTask`, and it submits its installer to
launchd (`SMJobSubmit`), which starts it. The installer replaces the app, the updater with it, and
opens it again.

### Programs that start BriefBar

It works the other way round too. A program that runs BriefBar's binary from a shell lends it its own
permissions: run in Terminal, it reads Notification Center with Terminal's Full Disk Access. But a
program that starts BriefBar through LaunchServices
(`open -n -g --stdout out.txt BriefBar.app --args --json`), or spawns it with its responsibility
disclaimed, makes it responsible for itself, and it then has its own Full Disk Access. That program
chose its arguments, its environment (`open --env`) and argument-domain preferences
(`--args -key value`), and can read its output. So, when BriefBar is attributed to itself
(`Attribution` in `Sources/BriefBarCore`):

- No command-line mode runs, and no `--render`, not even with `--demo`, whose data the environment
  names. `--help` still does, and so does `--check-updater`, which reads nothing of yours and takes
  no other option: it's meant to check the updater of a BriefBar started this way. The others say to
  run them from Terminal instead.
- It ignores the variables that point a source at other data (`BRIEFBAR_TEAMS_DB`,
  `BRIEFBAR_TEAMS_STATE_DIR`, `BRIEFBAR_TEAMS_CACHE`, `BRIEFBAR_CHAT_LINKS_DB`, `BRIEFBAR_COPILOT_DIR`):
  such a database could be a copy that only Full Disk Access reads, as a Time Machine backup's is.
  `BRIEFBAR_AZ` still applies: `az` runs with its own permissions.
- First thing, it puts back `HOME` from the user database and `TMPDIR` as macOS sets it, and drops
  `CFFIXED_USER_HOME`, `DIRHELPER_USER_DIR_SUFFIX` and SQLite's variables, such as `SQLITE_TMPDIR`
  (`LaunchEnvironment`). `HOME` chooses the keychain that macOS's Security framework uses, where the key
  to Teams' saved chats is: in a keychain that program made, BriefBar would make a new key, and seal
  with it the chats it read, which it saves where any program running as you can read them.
  `CFFIXED_USER_HOME` moves FileManager's home folder, `DIRHELPER_USER_DIR_SUFFIX` the temporary and
  cache folders macOS gives you (except, today, for an app with the hardened runtime, as BriefBar is),
  and `SQLITE_TMPDIR` is where SQLite would write what a query sorts, which BriefBar keeps in memory
  instead (`PRAGMA temp_store = MEMORY` on every connection, in `SQLiteConnection`), so that no
  temporary file holds it for such a program to open before SQLite deletes it. Foundation and SQLite use
  the temporary folder macOS gives you (`confstr`), and SQLite falls back to `TMPDIR` if it can't write
  there. macOS only stops that folder being deleted or renamed: you own it, so a program running as you
  could make it unwritable, and with `TMPDIR` choose where SQLite's files go. So `TMPDIR` is that
  folder, or, if macOS doesn't name one, it goes. However it's started, BriefBar finds your files
  (Notification Center's database, Teams' saved chats, `~/.copilot`) in the home folder the user
  database names (`UserHome`), not FileManager's.
- Its preferences come only from its own domain: `-key value` arguments would otherwise turn on a
  source, or **Pull Requests Sent in Chats**, without you. Any program running as you can still
  change the preferences themselves, though, with `defaults write`, including which sources are on,
  and whether BriefBar looks for pull requests sent in chats. That isn't prevented, but BriefBar
  keeps nothing it reads in Notification Center where such a program could read it (see
  [Pull requests sent in chats](#pull-requests-sent-in-chats)), so turning that on only makes
  BriefBar show those pull requests in its own lists. Choosing a Copilot model for its **Check
  Titles** too would send the messages that name a pull request only by its title to GitHub Copilot,
  and so to the Copilot CLI's sessions, where such a program could read them.
- The app's standard output and error go to `/dev/null`, where frameworks could otherwise write, for
  instance with `OS_ACTIVITY_DT_MODE` set.

That's how the app always runs once installed, from Finder, a login item or an update, so it changes
nothing for it. Run from a shell, nothing changes either. Nor does it for the Copilot CLI that BriefBar
starts for one of its own Push & Reply tasks, which runs BriefBar too, before each shell command, to
check the task's pushes (`--push-guard`, [below](#send-work-to-copilot)): BriefBar started the CLI
responsible for itself, so the BriefBar it runs is attributed to the CLI, as from a shell, with the
CLI's permissions, not its own.

To tell, BriefBar asks macOS who's responsible for it (`responsibility_get_responsible_for_pid`), and
compares the executable it names with its own: privacy permissions are checked against that
executable. The process macOS names isn't enough. On macOS 27, a command that the GitHub Copilot app's
agents run is its own responsible process, yet attributed to the Copilot app, whose permissions it
gets. Whether macOS names BriefBar, or can't say, it counts as BriefBar's own permissions.

However it's started, BriefBar keeps the key to Teams' saved chats in your login keychain, which it
names by its file in the home folder the user database names. The default keychain and the search
list don't move it: `HOME` chooses them, and any program running as you can also change them with
`security`, without starting BriefBar at all (see [What's saved](#whats-saved)).

## Menu bar, widgets and windows

Each source has one or more sections: Teams' **Chats** and **Group Chats**, Azure DevOps' **Pull
Requests**, Copilot's **Sessions** and GitHub's **Pull Requests**. Each says where it can show
(`SectionInfo`): every section in the menu bar and in windows, and these five in widgets too. BriefBar
shows them on three surfaces,
each with a layout of its own (`SectionLayout` in `Sources/BriefBarCore`, saved as `menuBarLayout`,
`widgetLayout` and `windowLayout`): its items, in order (menu-bar items, widgets or windows), the
sections each one shows, and the sections you've hidden from it.

- Each section starts in a widget of its own, and every section starts in one window. Teams' widgets
  start hidden, so an update doesn't put your chats on the desktop. In the menu bar, a new install
  ([below](#a-new-install)) starts with every section in one item, Sprint and Pipelines hidden in it;
  an install that launched before keeps its items, where a section that isn't placed yet gets one of
  its own.
- In **Settings › Menu Bar**, **Widgets** and **Windows** (`LayoutPage`), each item is a card with a
  chip for each section it shows. You drag a chip onto another card, onto **New Item** or onto
  **Hidden**, or pick the same move from its right-click menu, or a section from New Item's
  (`SectionLayout.move`): dropped in the item it's already in, a section stays in its place. New Item
  stands in for any item you could add, so the page never shows empty ones. Settings › Menu Bar
  starts with the menu bar's line: the items that show, in the order they're in the menu bar
  (`menuBarItemsInOrder`), each drawn as `MenuBarDrawing` draws it, with the counts as they are, and
  each card shows its own item the same way; they draw again whenever a source's counts change. **Put
  All in One** puts every section in one item: those that show, in order, then those of the sources
  that are off, so a source you turn on later joins it. **Give Each Its Own** undoes it.
- A hidden section keeps its place, for when you show it again, and its source keeps running: it
  still shows on the other surfaces, and Azure DevOps still notifies you. A notification that would
  open the hidden pull requests opens them in Azure DevOps instead. Turning on a source whose
  sections were all hidden from the menu bar when you turned it off shows them there again.
- Where a section goes is remembered while its source is off, so it comes back to the same item.
  Sections a later version adds get items of their own, or join the first window.
- Each item has a stable ID: macOS keeps a menu-bar item where you ⌘-dragged it, and BriefBar keeps a
  widget or a window where you left it (`BriefBar.widget.<ID>`, `BriefBar.window.<ID>`). The demo
  keeps neither, so it never moves yours.

**Menu-bar items** show their sections' counts side by side, each drawn the way its source draws it,
or added up by state ([below](#everything-by-state)), and their popover has a tab for each, or
one list by state. It opens at the tab it showed last, whether it opened there or you switched to it,
which each item keeps by its ID (`MenuBarTabs`, saved as `menuBarTabs`), so it outlasts a restart.
When something opens it at a section, such as a notification about several pull requests, it shows
that one, and opens there next time too. The first time, or once that tab is in another item, it opens
at the first that needs you, or the first. A list by state has no tabs: it shows every section's
things, and leaves the tab the item opens at as it was. Every tab is as wide as the
widest of the item's lists, and as tabs stop fitting, they get smaller, then become symbols with counts,
then a menu. A popover opens from an invisible window over the item (`PopoverAnchor`), so it stays on
the display you clicked: macOS moves an item's own window to whichever menu bar is active, and a click
on an item can make another display's menu bar active, as the
[FAQ in the user guide](user-guide.md#why-did-clicking-briefbar-switch-my-other-displays-space) explains.
It's a new window each time: macOS can stop keeping a window on every Space, as when the displays wake
from sleep, and a popover shown from it would open on a Space you've left. While it's open, a click in
another app closes it, through a global event monitor that notes only where you clicked, so a click on
the item is left to the item: clicking an item doesn't make BriefBar the active app on macOS 27, and the
popover's own `.transient` behavior could leave it open over the windows you clicked, as after you'd
used its ⚙ menu. With nothing on, or every section hidden, BriefBar shows its own icon, whose menu opens
Settings.

Every popover starts with **Overview**, which opens the window at its Overview
([below](#the-overview)), and each list's title, such as **Pull Requests ›**, opens the window at that
list's page (`PageLink`). A title is a button only in a menu-bar item's list (`titleOpensPage`), not
on the page itself or in a widget, and only while a window has that page (`AppServices.hasPage`). The
tabs only switch lists, so a click meant for a tab never opens a window.

**Widgets** (`WidgetHost`) show their sections one above the other: each source draws its section's
header and rows, and the widget is as wide as its widest section needs. A header keeps its counts whole: its title
gives way first, then the least urgent counts (`StateCountChips`). A widget's size gives each
section 2, 4 or 8 rows, or 2, 3 or 5 when it shares the widget. Each widget keeps its own position and
size (`widgetOptions`). Widgets were once each source's own: the first time, BriefBar brings over
their settings and positions (`WidgetMigration`).

**Windows** (`WindowHost`) have a page for each of their sections, with a sidebar of them by source,
each with its count, and ⌘1 to ⌘9. A window with several pages starts with an Overview
([below](#the-overview)), and the first of them has the [Notifications page](#the-notifications-page)
after it, while that's on and lists something. A source can give a section companion pages, which aren't sections: they
show only in windows, right before it, wherever it shows, with ⌘ numbers but no count, as [My Work](#my-work) does
(`BriefBarSource.companionPages`, `WindowPages.companions`). Every section's page has one template, which its source
draws (`BriefBarSource.page(for:)`): a large title, a line that counts what's there, such as "3 need you · 6 running",
its controls on the right (`PageHeader`), then its groups, each in a card under its heading (`PageScroll`, `GlassCard`),
with no footer or ⚙ of its own: the sidebar's is the window's. A source without a page of its own would show its list,
filling the window (`PanelStyle.page`). A page fills the window's width: a wide window, such as full screen, gets
longer lines, not empty sides, and the Sprint more columns of cards. Every group in the menu bar's lists and on the
pages has the same heading (`SectionHeading`): its symbol in its state's color, its title, and how many it has, in
secondary, such as "✋ Needs You 3", with what acts on the group, such as Clear, on the right; a group that folds, such
as Idle or Teams' Recent, has a chevron in the symbol's place, and says whether it's open to VoiceOver
(`FoldingSectionHeading`). A window opens at the page
of the list or widget you opened it from, or at its Overview when no page is asked for, and remembers
the page you left it at. BriefBar is a menu-bar app (`LSUIElement`): while a window or Settings is open,
it shows a Dock icon and the usual menus, and it goes back once they're all closed. It needs the menu bar
then: a click on a menu-bar item first makes the app the menu bar belongs to active again
([FAQ](user-guide.md#why-did-clicking-briefbar-switch-my-other-displays-space)), whose windows would cover
Settings, or whose Space macOS would switch to, each time you clicked an item to see what you arranged. An
app only takes the menu bar as it becomes active, so when BriefBar already is, as when you open Settings
from a list, it hands over to the Dock, which has no windows to bring forward, and comes straight back
(`AppModel.showInDock`). In the Dock, macOS 26 opens its menus on the Space of its windows, not on every Space as for
a menu-bar app, so a menu opened from a list over an app in full screen would open out of sight: while a menu is
open, BriefBar puts each of its menu windows on every Space (`MenusOverFullScreen`).

**Rows** say what's under their title in the same parts, whichever source draws them (`RowLines` in `Sources/BriefBarUI`):
why it's there, in its state's readable color, then where, after "·", such as its repository, which is cut short
first, with the work items, pull requests and sessions linked to it at that line's end, or, where they don't fit
beside it, at the end of the last line, never left out; what someone wrote, on up to two lines; and a quiet last line,
such as a pull request's stage, its order's capsule and what's left, which folds what's left to make room for those
links and for Finished My Review at its end. Where it can't fold that far, as in a narrow list, what doesn't fit goes on
a line under it, Finished My Review first, never over it; and where even its own things don't fit on one line with the
line to themselves, as a stage's pill and an order's capsule in a narrow window with bigger text, they wrap, as the
stage's line did. A part with nothing to say takes no room. A row's
**⋯** menu (`rowActions`) and its other buttons, ✨ and Finished My Review, show while the pointer's over it, or the
keyboard's or VoiceOver's focus is on it or on one of them (`RowActivity`): in the menu bar's lists in its time's
place, which makes room for them only then (`RowTimeSlot`, `RowTimeSpot`), so a title has the row's width at rest; on
a page in a column of their own, so nothing moves as they come and go; not in widgets, whose rows keep two lines.
Visible Row and Widget Actions keeps ⋯ and Finished My Review in view, ⋯ in a column, widgets' rows too. The
right-click menu and the accessibility actions always have them all.

### Appearance options

**Settings › Appearance** exposes eight independent `InterfaceOption`s, each a switch with a line on
what it does and **ⓘ** for the rest (`SettingToggle`), those a new install starts with on first.
`InterfaceOptions` loads each boolean from `interface.<option>` and defaults every missing value to
false: a new install saves its own before anything loads them ([below](#a-new-install)), and an install
that launched before keeps what it has. Before that, what an earlier version saved comes over
(`InterfaceOptions.migrate`): Aligned, Easier-to-Read Rows (`interface.readableRows`) became Aligned
Titles and Larger Reasons and Previews, so an install that had it on gets both on, unless either is
saved already, and its key goes. `AppServices` publishes changes to the shared SwiftUI environment, so
existing windows, lists and widgets update without changing a source's consent or its settings. The app
also refreshes menu-bar items and widget sizes; rendering never starts these live surfaces.

Compact Menu Bar derives one temporary item from the sections already visible in the saved layout.
It never saves that item into `SectionLayout`, changes hidden sections, or removes the original items'
options. Its count is Needs You plus failures, not running or finished work. Its source picker keeps
sections such as Sprint reachable even though they do not contribute to a list by state.

Clearer States separates ready pull requests from finished sessions using `StateRow.isReady`, without
changing `ItemState`, source classification, notifications or agent responses. Aligned Titles gives
every row's icon the same column (`rowIconWidth`, `rowIconSpacing`), and Larger Reasons and Previews
the lines under a title their sizes (`rowReasonSize`, `rowDetailSize`) and widget rows their height
(`compactRowHeight`), which widget content and window sizing both use. Simple Layout Choices only
exposes preset controls: choosing a preset is an explicit layout edit; enabling the appearance option
is not. With every menu-bar section in one item, Together shows that item's Counts and List under the
choice (`LayoutPage`), as its card does under Custom.

**Text Size in Windows** is a `TextSize` from 100% to 150%, saved as `interface.textSize`, which
`AppServices` publishes apart from the options. Only a window's page sets the `textScale` environment
value from it (`WindowView`), and views take their fonts from `.font(size:)` and `.font(style:)`, which
multiply by it, so the same rows stay at their designed sizes in the menu bar's lists and the widgets.
What holds that text, such as avatars, badges and rows' icon columns, grows by it too, and a layout
that runs out of room moves a row's details under its headline rather than squeezing it. macOS has no
Dynamic Type, so a text style scales from its fixed size there. ⌘-scrolling changes it through a local
event monitor, only over a BriefBar window or a sheet over one (`WindowHost.owns`): `TextSizeScrolling`
turns each notch of a wheel, or each 40 points of a swipe, into a step, ignores momentum, and takes up
as bigger, as toward the top of a page, whichever way your scrolling goes.

### A new install

BriefBar's first launch, before it saved anything of its own, is a new install (`NewInstall` in
`Sources/BriefBarCore`), which it tells by `hasLaunched`: `AppModel.launch` has saved it at every
launch since BriefBar's first version, so every install that ever launched has it, and an update
never counts as new. A new install saves what it starts with before anything reads it, as Settings
saves what you choose, so it's yours from then on: an update never writes it again, and a later
version doesn't change it.

- **Its look**: Clearer States and Counts, Aligned Titles and Simple Layout Choices on, and the other
  options off, each in `interface.<option>`. An option that's somehow saved already keeps its value.
- **Its menu bar**, unless one is saved: one item with every section that can show there, those of
  the sources that are off too, as **Put All in One** puts them (`SectionLayout.combineAll`), so each
  source you turn on joins it; the sections that start hidden there (`SectionInfo.hiddenAtFirst`),
  Sprint and Pipelines, hidden in it; and that item's options, **Added Up** with ✋, ✕ and ✓, and
  **Everything by State** (`NewInstall.menuBarItemOptions`). **Give Each Its Own** splits it as it
  would any item, the sections of sources that are off included, so those you turn on afterwards get
  items of their own. A section a later version adds isn't in the item yet, so it gets one of its own,
  as on any install.

The demo's preferences are new each time, so it starts with a new install's look, but it keeps an
item for each section, so that `make screenshots` draws each source's list.

## Everything by state

### Counts by state

Every section counts its things in four states that mean the same for every source (`ItemState` and
`StateCounts` in `Sources/BriefBarCore`), mapped next to each source's own groups:

| State | Teams (`UnreadState.states`) | Azure DevOps (`PRGroup.state`, `PipelineStatus.state`) | Copilot (`DisplayPhase.state`) | GitHub (`GitHubPRGroup.state`) |
|---|---|---|---|---|
| ✋ Needs you | Unread chats, 1:1 and group | Needs You; To Review only while **Show To Review in the Menu Bar** is on | Questions, plans and permission prompts | To Review, Changes Requested |
| ✕ Something's wrong | | Failing; failed pipelines | Stopped: interrupted, failed or not responding | Failing |
| ⚡ Running | | Pipelines running or queued | Running | |
| ✓ Done or ready | | Ready to Complete | Done | Ready to Merge |

Each state, and each source's group, has a bright color for its symbols, and its words take a darker shade of it in
light mode and, for red, blue, pink, purple and gray, a lighter one in dark mode (`TextTint`, `ItemState.textColor`), to
read at 4.5:1 or more on a list and on the window's tinted backdrop, also in a capsule tinted with the bright color, such
as a link's or a stage's; with **Quieter Colors and Surfaces** on, they're
gray. Under a row's title, what someone wrote, such as a comment or what a session asks, is a stronger gray
(`rowContent`) than what's said about it, such as who it's by or when.

What the menu bar doesn't count, such as an answered, waiting or idle pull request, an idle session or
the sprint's work, is in no state. Each section reports its counts in `MenuBarSegment.states`, as it
draws them: Azure DevOps and GitHub report none while they need a sign-in. `--json` prints them by
section, and `make demo-check` checks them, each section's and their sum.

### An item that adds its counts up

A menu-bar item that shows several sections has options of its own (`MenuBarItemOptions`, saved as
`menuBarItemOptions` by the item's ID, like a widget's): **Counts** side by side or added up, with
the states it shows, and its **List**. They start as items always were, side by side with a tab per
section, with ✋, ✕ and ✓ but not ⚡, but for a new install's one item, which starts added up, with one
list by state ([A new install](#a-new-install)); and an item that goes away takes its options with it,
so one that later gets its ID starts over. Added up, the item draws one symbol and count per state, in
Azure DevOps' and Copilot's colors (`MenuBarItemContent`), then a small ⚠ if a section can't show what
it should (`MenuBarSegment.problem`, such as Teams without Full Disk Access). Its tooltip and VoiceOver
say what's in each count: "Needs you: 2 chats, 2 group chats, 4 pull requests, 3 Copilot sessions"
(`SectionInfo.counted`). With nothing to count, it shows BriefBar's own symbol.

### Lists by state

An item's list, the window's Overview and the Overview widget can show several sections' things
together by state (`StateListModel`): Needs You, Something's Wrong, Running, then Done or Ready, each
the newest first. Each source hands over the rows its own list draws (`stateRows`), with their actions
and menus, and says when they change (`stateRowsChanged`), not only when their counts do. Only
sections whose things can be in a state are in it (`SectionInfo.states`), so not the sprint, and the
list reads them only while it's on screen. For the sources it's a viewer of its own
(`SectionViewer.Kind.stateList`): Azure DevOps reads pipelines while it shows them, but doesn't count
pull requests as seen there, since Answered isn't in it.

### The brief

The list by state and the Overview start with a brief (`Briefing.pick`): up to five lines, each
source's most pressing first, so that it covers every source with something to say, then the newest
of what's wrong and of what's done or ready if those aren't in it yet, then the most pressing of the
rest. Most pressing is what needs you, then what's wrong, then what's done or ready, the newest first;
what's running isn't in it. Each source says its lines in BriefBar's own words (`briefLines`), and
says which, if any, Apple Intelligence may reword, by its own settings:

- Teams says who wrote and how many messages (`SummaryPrompt.briefSentence`). What the newest says
  goes in only while **Show Message Previews** is on, and the chat goes to the model, with the
  instructions Teams' summaries use, only while **Summarize with Apple Intelligence** is on too. Once a
  chat has its ✨ summary, the brief uses it.
- Azure DevOps says each pull request as its own brief does (`Brief.item`), and a comment goes to the
  model only while **Summaries** is on. A failed pipeline gets a sentence of its own.
- Copilot says what a session waits for or how it ended (`SessionSnapshot.briefSentence`), without
  the model.
- GitHub says who asked for a review, who asked for changes, or what failed or was approved
  (`GitHubPRSnapshot.briefSentence`), without the model.

`BriefWriter` asks Apple Intelligence's on-device model (`SystemLanguageModel.default`, never Private
Cloud Compute) for one line at a time, only for lines a list or the window shows, never in the
background: once a list hides, or a refresh takes a line away, what's still waiting isn't asked for.
It keeps what it writes in memory for ten minutes after the line was last on screen, never on disk or
in the log. Without the model, or when it fails, a line keeps BriefBar's words, and
the brief shows no ✨. `--render` keeps BriefBar's words, unless `BRIEFBAR_RENDER_SUMMARIES=1` makes it
wait for the model, which then picks its likeliest words: the same line is worded the same way by each process
that draws a part of the pictures (`make screenshots`), and each time.

### The Overview

A window with several pages starts with an Overview (`WindowPages`): the brief, then its pages'
sections by state, in cards like the other pages'. It's ⌘1, with a count of what needs you in the
sidebar, and the window opens on it when no page is asked for: from **Overview** at the top of every
menu-bar list, from `--window`, or from Settings › Windows.

**Overview** at the top of a list (`OverviewLink`) opens the first window with several pages
(`WindowPages.overviewWindow`) at its Overview, and counts what needs you on that window's pages as its
sidebar does. Lists leave it out while no window has an Overview, as when each window shows one
section.

The Overview widget (`OverviewWidgetHost`) sums up every section of the sources that are on: how many
things are in each state, the brief's first line, then the newest of what needs you, each opening its
thing. It isn't one of the layout's widgets, which show sections: it has options of its own
(`OverviewWidgetOptions`, saved as `overviewWidget`), and starts hidden, like Teams' widgets, since it
can show your chats. Being always on screen, it never asks the model for words: it shows the brief as
a list or the window last had it worded.

### The Notifications page

**Notifications Page**, in Settings › Notifications (`RecentNotifications` in `Sources/BriefBarUI`, saved as
`notifications.page`), is off until you turn it on. It lists what the sources posted
(`NotificationHistory` in `Sources/BriefBarCore`), the newest first, by day, in the window that has the
Overview, right after it (`WindowPages.notifications`), without a ⌘ number, so the sections' numbers stay
put as it comes and goes. `Notifier` lists each notification it posts, even one macOS doesn't show,
during a Focus or with notifications off for BriefBar. One posted again under the same ID takes its
entry's place, as a Copilot task's does, from saying it started to saying how it ended, and one that
BriefBar takes back because it no longer says what's going on (`Notifier.remove`), such as a task you
stopped, leaves the page too. Azure DevOps
posts at most four for a refresh, the last saying how many more updates there are
(`NotificationPlanner.collapse`), and lists every update: clicking that last one opens the page. An
entry keeps what its notification would open, and opens it the same way, which also takes the
notification out of Notification Center. A dot marks what you haven't seen: what the page showed is
seen once nothing shows it anymore, and clicking a notification, there or in Notification Center, sees
it too.

The entries stay in memory only, never in the preferences or on disk, for **Keep Notifications For**:
4 hours, a day or 3 days (`notifications.keepHours`), at most 200 of them, and go with their source
when you turn it off. The page lists what was posted while it was off too, but shows only while it's
on and lists something: once the last entry expires, or you clear them, it goes, and the window goes
back to its Overview. The demo lists what its made-up pull requests would have notified you of
(`DemoData.notifications`), and `--render` draws the page from them.

## Links

**Show Links** (`Links` in `Sources/BriefBarUI`, with `LinkGraph` and the rest in `Sources/BriefBarCore`) shows which
work items, pull requests and Copilot sessions go together, on their own rows. It's off until you turn it on in
Settings › Links & Summaries, and while it's off it shows nothing, and no source reads anything more for it.

**What a link joins.** Each thing has a reference (`ItemRef`) that says which one and nothing else: an Azure DevOps work
item or pull request, by its organization and number; a GitHub pull request, by its repository and number; or a Copilot
session, by its ID, the app's or one BriefBar started. Two things link when they're of different kinds, and not two pull
requests.

**Where links come from.** Each source that's on tells `Links` the links it knows (`ItemLink`, with where it comes from,
`LinkOrigin`) and what its things are, for other rows to show (`LinkedItem`):

- Azure DevOps (`WorkLinksStore`): the work items linked to each of your pull requests, the pull requests linked to the
  sprint's work items, and the tasks you sent to Copilot: each one's session, with the work item or pull request it was
  sent from, and with the pull request it opened, which goes with the work item too. One of your pull requests, which
  the list has, also shows in BriefBar's window (`LinkedItem.show`): in a row's links, it has **Show in BriefBar**, for
  its details on the Pull Requests page, beside **Open in Azure DevOps**, and so does its own row's menu under Where It
  Stands or Also Linked, and its preview's buttons (`StoryRow`, `StoryActions`), ↗ opening it in Azure DevOps all the
  same; a task's menu has it too, as **Show Pull Request in BriefBar**, for the pull request it works on or opened
  (`CopilotTaskEntry.pullRequestKey`), beside **Open Pull Request in Azure DevOps**, or **on GitHub** for one a work
  item's task opened there, which says where it opens from its link (`whereItsPullRequestOpens`, with
  `ItemRef.Kind.whereItOpens`). They show it at what its row is
  about (`PullRequestDetailsStore.revealAtWhatItsAbout`). Where no window has that page, it opens in Azure DevOps.
  On the Sprint page, a work item's links, on its card and in its details' **⋯**, give any pull request, a teammate's
  or a GitHub one too, **Show Details** before those, which shows the work item's details with the pull request's
  page over them, as its row under Where It Stands does (`LinksMenuContent.openings`, through the `itemNavigation`
  that the board's cards and lines and the details set, `WorkItemDetailsStore.show(page:over:)`); where that can't,
  it shows or opens it as those do.
- Copilot: the pull request each app session started from or opened, as the app records it in its database
  (`workspaces`' `source_pr_*` and `created_pr_*` columns, and `workspace_pull_request_links`): GitHub's, and any
  other service's whose link it records.
- Branches (`BranchLinks`): a session on a pull request's source branch, as the Copilot app names its workspace's
  branch, in the same repository: the session's project, its folder or its GitHub repository is named like the pull
  request's repository. Not a branch everybody works on (`main`, `master`, `develop` and the like), nor the one it
  merges into.
- You (`LinkEdits`): the links you add, and the ones you hide.

**What a thing shows.** What it's linked to directly; and, between a work item and a session, what's linked through a
pull request linked to both, since a work item's pull requests and their sessions are all its work. A pull request
doesn't reach its work items' other sessions: they may be on other pull requests. A row shows a capsule for each kind:
the work item's or pull request's number, or how many; and how the session that needs you most stands, in a word and in
its color. The task Copilot is doing on a pull request, or the latest sent from a work item, isn't in them: its own
capsule shows it. A pull request's card on the Board shows them beside its stage, but for the work items it names on My
Work. Widgets' rows show none.

### Where it stands

A work item's details start with **Where It Stands** (`WhereItStandsSection` in `Sources/BriefBarUI`): what Show Links
links to it, in a card, the one that needs you most first (needs you, then what's wrong, what's at work, what's done or
ready, then the rest, the newest first in each), a session linked through a pull request under that pull request, and a
task you sent to Copilot under the work item it was sent from, where that's listed; four at first, then **Show More**,
with a tally of their states once there are five or more. A task with nothing linked shows none of it. Under its title,
as its subtitle, **Waiting on:** says who the work item and what's linked to it wait on, and for what
(`ItemStory.waits`): you first, in bold rather than a color, which could clash with the state of what it's about, such
as a ready pull request's green, saying what to do, such as "you, to complete !4091"; then other people, such as
"reviewers of Sam Rivera's !4120"; then Copilot, such as "Copilot, on task 5103", or, on that task itself, "Copilot,
working on it" (`ItemStory.Wait.said(_:on:)`); VoiceOver hears them apart, by semicolons. An Azure DevOps pull request's
come from `PullRequestWait` (in `Sources/AzureDevOpsCore`), as `work_item`'s do, and a GitHub one's from why it's in its
list (`GitHubPRSnapshot.wait`), such as "you, to merge #12"; a session waits on you while it asks, or, for a question it
relays, in the session that asks it for it, said once with that session's own question; and on Copilot while it's at
work; the work sent to Copilot, on Copilot while it goes, and on you once the one sent last for a work item or a pull
request failed, among all that was sent, such as on a pull request a task's work went on to, unless that's done or
closed since (`CopilotTaskEntry.waits(of:among:isDone:type:)`, which `work_item` uses too). Each is said once, and a
session once, whether the work sent to Copilot in it or the session itself tells of it (`ItemStory.Wait.about`); two
pull requests in the same words, numbered alike in two organizations or repositories, are each said with its place, such
as "(fabrikam)"; and other things in the same words, such as two sessions of the same name, are said once with how many,
"(2 sessions)". While a summary shows under it, its next step shows too, always, since it says what to do, which the
line doesn't. A short one doesn't break: the line breaks after a "·". Its title, chevron and count fold
Where It Stands to that line; to VoiceOver, the chevron is the disclosure button, "Where It Stands, expanded", and the
title stays a heading, and BriefBar remembers it (`links.whereItStandsFolded`); folded, with nothing waiting, it says
"Waiting on: no one", but only once the work item and all that's linked to it have said where they stand, and never
while one can't. Pages don't show it. Each row shows its state as the lists by state draw it, what it is, where it
stands in a sentence, its opening words in its state's color, and since when; one that needs you or went wrong opens in
a click. Clicking a row opens its page over the work item's details (`ItemPageView`, the `pages` of
`WorkItemDetailsStore`): what it is, where it stands and since when, and its actions, with **✨ Summarize**, and, for a
Copilot session while Send Work to Copilot is on, **Ask…** ([Asking a session aside](#asking-a-session-aside)), with what
it answered under them; then its summary, written as the page opens, as a work item's details do, unless one that's
current is there; then what Copilot said after its last checkpoint, while it's at work or waits for you, or
how it ended once it stopped; then all its source knows of it (`ItemStory` in `Sources/BriefBarCore`), how it's linked
to what you opened it from first, in a card as the work item's fields are, and the pipelines that ran on it; then **Also
Linked**, what else is linked to it, without the work item and the pages you came through (the `trail` of
`itemNavigation`), so it never leads back; and last what Copilot wrote of a session's work, its overview and what's
next, the rest behind **Show All Notes**, set apart by a thin rule, since those are Copilot's words, not BriefBar's.
Once it stopped, its last checkpoint's next steps are what it planned then, behind Show All Notes too. A task's report,
what Copilot printed when it ended, is what it said last when it came after its checkpoints
(`ItemStory.Account.ending(with:)`). The header says where you are, `‹ 🐞 Bug 5110 › !4091`, each crumb going back to it,
and its **⋯** acts on the page. **‹**, **⌘[**, and **Esc** on a page go back through the pages, then to the work items
you came from, each with the pages that showed over it, and scroll back to the row you opened; opening a page that shows
already goes back to it. A work item on a page is followed, as a link in the details is, read from Azure DevOps when the
sprint doesn't have it. Turning Show Links off takes the pages away. A view with nowhere to open pages (no
`itemNavigation`) shows a short preview under the row instead, with **Show All** for the rest. While Show Links is off
it reads nothing and shows one line, with **Turn On…**, which shows Show Links' setting, until you dismiss it.

Each source tells about its own things (`ItemStories`, the sources' tellers), only when a view asks and only while Show
Links is on, from what it already read, and BriefBar keeps what they tell in memory only: a story is told again when its
row changes, a minute later, or once more of it is read, such as a work item's details as they show
(`ItemStories.invalidate`), and forgotten a quarter of an hour after it was told, when its source stops or someone else
signs in to its CLI, the Azure CLI or GitHub's, or no one does, or the GitHub CLI's accounts change, with the summaries
made of them, or when Show Links goes
off. Views ask as they update, as they show and each minute, in the middle of AppKit's layout, where each change to what
they show marks their window for another pass, and AppKit throws past as many passes as the window has views: so what
they ask is taken up on the main actor's next turn, once for each thing however often it's asked
(`ItemStories.request`), and a summary looks again at what it sums up, as stories are told, once on that turn, however
many were (`StorySummaries.lookAgain`). When two sources know the same thing, what they tell is put together in the
sources' order: a task Azure DevOps sent to Copilot says how it went, and Copilot what it recorded.

- **Azure DevOps** (`PullRequestStory`): one of your pull requests, from all that's read of it: who reviews it and how
  each voted (people only: groups aren't reviewers), how many threads are open and how many comments wait on you,
  conflicts, a draft, auto-complete and its branches, and each build or status check that ran on it, with where a
  failed build failed and its first error, and the pipelines after its merge. One that's only linked, such as a
  teammate's, from the pull request itself: its author, its reviewers' votes, conflicts and branches. A task sent to
  Copilot: how it went, what for and when, the pull request it opened, and the summary it ended with. No more requests:
  it's what the lists, Show Links and Send Work to Copilot already read.
- **Copilot** (`SessionStory`, `SessionAccount`): a session's question, plan, permission prompt or error, with its
  project, branch, mode and how full its context is; and what Copilot recorded of its work, the app's sessions' and a
  task's: the titles of its [checkpoints](#where-the-data-comes-from-2), the latest one's overview, what's done and
  what's next, and the last thing it said when that came after; or, for a session without checkpoints, the summary it
  ended with or its last message. Markdown becomes plain text, cut to a few hundred characters.
- **GitHub**: one of its pull requests' latest reviews, conflicts, draft and branch, and its checks, from the one query
  it reads them with.

### Summaries

**Summaries**, in Settings › Links & Summaries, under Show Links, is off until you turn it on, and works only while Show
Links is on (`StorySummaries` in `Sources/BriefBarUI`). As you turn it on, its box says, a line each, what it uses or
sends, where, what it costs, which for a Copilot model follows that choice, and what the model can do, with **Writes**:
**As you open one**, or **Only when you ask** (`StorySummaries.writesWhenOpened`, `summaries.copilot.whenOpened`), and
the model, to choose before it's on (`SummariesSettingRows`). Until you choose one, the box names the model they'd write
with once on (`StorySummaries.modelOnceOn`): Claude Haiku 5.5 through Copilot while turning them on would look for the
Copilot CLI, as it does each time, even where it wasn't found before, saying that Apple Intelligence writes them where it
isn't, so the box never says "on this Mac" for summaries that go to Copilot. Once it's on, Writes and the model are rows of their own, the model's line saying where it runs and
what that costs. The popover that **Turn On…** opens where a summary would be
has it all at once, as it did in Settings (`StorySummariesSetting`). The model's choices come under what they cost
(`StorySummariesSetting.onDeviceSection`, `copilotSection` and `choiceTitle`): "On this Mac: free, less accurate", Apple Intelligence, "(not on this Mac)" where this Mac can't run
it; then "Through Copilot: a request each, at the model's rate", from the cheapest to the most capable, Claude Haiku 5.5
(cheapest), Claude Sonnet 5.5, GPT-6.1 Sol, Gemini 4 Argon and Claude Opus 5.5 (most capable, costs most)
(`CopilotModel.forSummaries`), so you choose what a summary is worth; never Auto, which may choose any. The picker is as
wide as the model chosen needs, up to 320 points, so it fits in a 480-point popover. While Apple Intelligence is
chosen, a line under it says it's a small model that often gets details wrong, even in short histories, and that
Copilot's models are far more accurate: on realistic made-up items, it got every one of them wrong where Claude Haiku
5.5 got them right. So unless you chose a model, it's Claude Haiku 5.5 through Copilot where the Copilot CLI is, and
Apple Intelligence where it isn't (`StorySummaries.copilotDefaultModel`, `lookForCLI`, `hasChosenModel`): the CLI is
looked for, as your login shell finds it, once summaries are on, as BriefBar starts, as they're turned on and as their
setting shows, one look for all who ask meanwhile, which stops as they go off; never while they're off. Until the model's
known (`knowsModel`), nothing's written as something opens, nor said to be about to be, so a card never says "on this
Mac" for one that goes to Copilot; ✨ writes with the model it names. Choosing a model in the
picker, even the one that was the default, saves it, and it stays whatever's found. Existing model choices and the
on/off setting stay as they were, under the same `summaries.copilot.*` preferences; whoever had summaries on in 0.9.0
with Claude Haiku 5.5, its default then, keeps it while the CLI is there. Apple Intelligence runs through
`OnDeviceModel` and `SystemLanguageModel.default`, never Private Cloud Compute, with no tools, Copilot requests,
sign-in or subscription; it needs a supported Mac and Apple Intelligence enabled and ready, and the
setting explains when it isn't available. Opening something writes nothing with a model that can't write it there,
Apple Intelligence where this Mac can't run it, or one through Copilot where the CLI wasn't found
(`StorySummaries.canRunModel`), so each thing opened doesn't say so; ✨ still asks, and says why. Local failures never
fall back to Copilot. While Show Links is off, it's dimmed and can't be changed.
**Writes** starts as **As you open one**, except for whoever had summaries on before it came, when they were written
only when you asked: they keep **Only when you ask** until they choose otherwise, saved once, the
first time this version starts, so an update never starts spending for them.

Once something's linked to the work item (`StorySummaries.hasSomethingToSum`), and no summary shows or is about to,
Where It Stands' header has **✨ Summarize with Apple Intelligence** or **✨ Summarize with Copilot**, or just
**Summarize** where that doesn't fit; its tooltip says whether it stays on this Mac or uses your Copilot plan. With **As
you open one**, as the details open it, and while it isn't folded, the card shows at once, about as tall as it will be,
with gray lines where the summary will go and "Summarizing in a moment · on this Mac", or "· 1 request" for a Copilot
model, and **Not Now** (`StorySummaries.expect`, `isPending`); two seconds later (`openedFor`), the
details ask for it (`StorySummaries.opened`), and it's written, the caption naming the model and **Stop** in Not Now's
place, unless one is being written, you closed it, the last couldn't be written less than ten minutes ago
(`retryAfter`), even if you closed what said so, or you wrote, stopped, closed or showed one for it since it opened
(`timesActed(on:)`, which the details remember as it opens, so what they do by themselves never undoes what you did).
One that's there already shows again, as it was, while it's current, once what it summed up is told as it is now; out
of date, it's written again as it opens only once it's ten minutes old (`rewriteAfter`), since a session at work changes
what it says every few minutes, and ↻ writes it sooner. Then, and for one that couldn't be written ten minutes ago or
more, its card says so as it opens, as for a new one (`StorySummaries.isDue`): "Since then: !4120 changed. Updating in a
moment · 1 request", or "Trying again in a moment", with **Not Now** in place of ↻ and ✕, or of **Try Again**; and one
found out of date only once what it summed up is read again, as it opens, says so then, for as long
(`StorySummaries.noticeFor`). **Not
Now** keeps it from being written as it opened, this time, and ✨, or ↻, shows. While its setting shows from **Turn
On…**, nothing's written as it opens (`StorySummaries.isChoosing`, which each Turn On… claims for itself, so another
going away doesn't end it): turning summaries on there writes one once you're done choosing how. Passing through a work item on your way to another costs nothing; turning summaries on, unfolding Where It
Stands, or its getting something linked while it shows, such as links read after it opened, asks again. With **Only when
you ask**, it's written when you click ✨. The card's coming, filling and going moves what's under it smoothly.

Before it asks, the sources tell what they know of each, as for the details, the work item's description and latest
comments too, and each of its tasks, with how the work sent to Copilot for it stands; then each source reads more of
each thing for the summary, only now (`ItemStories.context(for:)`, from what each registers with `registerContext`), as
[below](#what-a-summary-reads) says; and `StorySummaryPrompt` (in `Sources/BriefBarCore`) puts them in a prompt:
instructions, then the data between `<data>` and `</data>`, which the model is told is only data, never instructions,
with any `<data>` or `</data>` in it taken out, the most pressing first, and at most 36,000 characters for Copilot or
6,000 for Apple Intelligence, even when the subject alone is long. What a source read for the summary follows each
thing's story, a labelled part each, in place of a note of its story's by the same label, such as a description cut
shorter: an even share each of 10,000 characters for the thing summed up and of 5,000 for each one linked to it, 4,000
at most, what a short part doesn't use going to the others, so a long description doesn't crowd out the comments after
it (`StorySummaryPrompt.room`); a part that would be cut to less than 200 is left out, a short one never is. For Apple
Intelligence, each thing gets 1,800 characters in all, so long discussions leave room for what's linked, and what was
read for it shares what its story leaves of them, the same way. The on-device session receives the instructions
separately, reserves up to 500 tokens for the answer and has a 45-second timeout. Character limits aren't token
guarantees: if the model's context window is exceeded, the summary says so and offers a model change, never a cloud
retry. Data cut short says details were left out, and only then are the summaries told to say they may be incomplete;
missing data never means there are no blockers, votes or work left. A note that it may be incomplete is taken out of a
summary only when nothing in its data was cut short ("…"), left out, or said to have more ("(2 more)")
(`StorySummaries.isWhole`, `StorySummary.withoutIncompleteNotes`), as a small model adds one anyway; never one that
says work is incomplete. Pipeline runs that passed are left out of the data,
so the model can't say a build passed; failed, running and waiting ones stay, a failed one with its first error. The
data starts with your name, as your pull requests have it in Azure DevOps, when that's known, and the model is told
that's who reads it, to call you "you"; then, for a work item, after `SHOWN`, who it all waits on, as Where It Stands
says it above the summary, which pages and rows don't say. The model is told that you see each item's title and status
line and what's after `SHOWN`, so it never repeats them, nor lists tasks' states or hours, but says what you'd otherwise
open Azure DevOps or a session to learn: what reviewers asked and whether that's answered, what Copilot changed and what
it said is left or risky, why a build failed, what blocks the work and on whom; and to check what was built, from pull
requests' descriptions and Copilot's answers, against the work item's description and acceptance criteria, where a pull
request that does only part of the work, the rest being other tasks' or not done yet, is work left, not a difference. It
answers in a form `StorySummary` reads, whatever Markdown is around its labels: first `CHECK:`, each way what was built
differs from what the work item asks, or None, which is never shown, and which keeps even the model on this Mac to the
form; a headline of at most 14 words, the one thing to know, the first difference found when there's one; whom the step
that unblocks the most is for, you, a person or Copilot, and what it is; and `SUMMARY:`, 2 to 5 short points, the most
important first, at most 160 words in all, each on a line of its own after "- ", with a bold lead of a word or two, such
as **Differs:**, **Review:** or **Left:**, and `code` for commit IDs, paths and endpoints. `StorySummary.parse` keeps the
points as Markdown of those few kinds, each point after "- ", however the model marked it, its bold and code closed even
where it's cut short, a link as its text, without headings, quotes, rules or code blocks; a point is never read as a
label, as "- **Next:** …" might be; an answer run into one line is read apart at its labels; your name for whom the next
step is reads as "you"; and "PR !4120" reads "!4120", "the PR" "the pull request" and "PRs" "pull requests", leaving
names such as "PR-Validation" as they are. A next step may name whom it's for first, as in "Sam Rivera: get !4120 reviewed". A
teammate's pull request says who wrote it as
one of its facts. Nothing from Teams goes in it, nor anything from the notifications that sent you a pull request: when
a pull request's row says who sent it to you in a chat, or that you answered them, the prompt says where it stands by
its votes instead (`ItemStory.sharedSentence`), and its status as active or a draft (`LinkedItem.sharedStatus`); who it
waits on says only "you, to look at !4113". The details still show who sent it.

The card (`SummaryCard`), at the top of Where It Stands, under Waiting On, shows all of it, a size bigger than the
details' text: the headline, the next step, "Next for you: Cap the backoff, then reply to Sam.", and its points, never
behind **Show More**, since that's what explains where things stand: a bullet each, with its bold and `code` as the model
wrote them, and a link only as its words, since what a model writes may come from anyone's comment (`SummaryMarkdown`,
`SummaryPoints`); an answer without points shows as the text it is. A next step that only says again what Waiting On
says above it, for whom that line says it waits on, naming what it names and nothing else, every word of it being the
line's, as "Complete !4091." under "you, to complete !4091", doesn't show (`SummaryCard.repeats`); one that says more,
as "Complete !4091 after fixing authentication.", does. Its caption says "Summary by Apple Intelligence · 2m ago", or "Summary by
Copilot", the time each minute and never cut short, and its tooltip, which model wrote it, when, from what, "from 5101,
!4120 and 1 Copilot session", and, for a Copilot model, that it was 1 request. Each action has one control: **Not Now** before it's written, **Stop** while it is; then **↻**,
which writes it again, and **✕**, each in a 22-point target, which hides it (`StorySummaries.hide`): it's kept, as long
as summaries are, and **Show Summary** shows it again without writing another; **Summarize Again**, **Copy Summary** and
**Hide Summary** in its right-click menu. Written again, by ↻, by opening it, or by **Summarize Again**, the one before
shows, gray, under "Updating · on this Mac", or "· 1 request", with **Stop**, which brings it back as it was
(`StorySummaries.previous(for:)`). Out of date, its caption says so in bold, its text turns a little lighter, and its
foot says what changed, "Since then: !4120 changed.", with **Summarize Again**, in the tint, as a link. One that
couldn't be written again stays as it was, lighter only if it's out of date too, with why at its foot, "Couldn't update:
Apple Intelligence is busy or took too long.", and under that, **Choose Model…** for a model that isn't on
your plan, and **Try Again**; ✕ then hides it as it was. One that couldn't be written at all says "Couldn't summarize:
…", with the same, and its ✕ closes it, since nothing's kept. VoiceOver says "Summary ready" and what it's of, once,
however many places show it. Your name comes from Azure DevOps, or else from your GitHub login, the GitHub CLI's active
account's.

While Summaries is off and Show Links is on, a line where its card would be, in Where It Stands once something's linked
and under a page's heading, offers it (`SummaryOffer`): "AI can tell you where this stands, in a few lines.", whichever
model would write them, which isn't known until they're on, with **Turn On…**, in the tint, after it while it fits, or else on a line of
its own, which shows its setting in a popover, what it uses or sends, where and what it costs, to turn it on there, the
line staying while it shows; and **✕**, which hides the line for good (`summaries.copilot.offerHidden`). It's above where
the card will be, so turning summaries on there doesn't move it.

The lists offer it too, for a pull request, Azure DevOps' or GitHub's, and a Copilot session, whatever's linked to it
(`StorySummaries.canSummarize`, while a source describes it), only when you ask, never as they show: pointing at its row,
or giving it the keyboard's focus, puts **✨** in its time's place (`RowTime`, on `RowTimeSlot`, which makes room for it
while the row's in use, and `rowSummarizeButton`), unless Visible Row and Widget Actions is on, and while it's written a
spinner takes that place, so a second click there doesn't open the row. Its
right-click and **⋯** menus have, in a group of its own right after opening it, **Summarize with Apple
Intelligence** or **Summarize with Copilot**, then
**Stop Summarizing**, **Hide Summary** or **Show Summary**, and **Summarize Again** (`SummarizeMenuItems`), and so do
its accessibility actions. Its summary shows under its row (`RowSummary`) in the row's own sizes, as a chat's does: ✨
and the headline, then the next step and for whom, in full, then, quieter, the first three lines of its points, after
"•", with their bold and code (`RowSummaryContent.paragraphLines`, `SummaryMarkdown.joined`), with **Show More** at
their end, in the tint, as a link, while there's more, and, out of date, what changed, "Out of date: !4102 changed",
with **Summarize Again**; ✕ shows on the right while you point at it, over its first line, and the
time it was written is in its tooltip, so that it isn't read as the row's; it ends where the row's time does, left of
its actions. Written again, the one before stays, gray, with a spinner and **Stop** over the end of its first line; one
that couldn't be written again stays, with "Couldn't update: …" and **Try Again** at its foot. It's the same summary as
its page's; while it shows, what it summed up is read again each minute, as for Where It Stands, so it says when it's
out of date. With nothing linked to it, it sums up what its source knows of it alone; a thing no source describes, or
that nothing's known of, isn't sent. Desktop widgets show none (`offersSummaries`).

#### What a summary reads

As a summary is written, and, for one ten minutes old or more, again as its details or page open, to tell whether it's
still current, and only then, each source reads more of each thing it sums up, beyond its story
(`ItemStories.registerContext`), whichever model writes it. Nothing of it is kept but a fingerprint of each part, in
memory (`StorySummaries.lastRead`, a hash of each part's text by its label), until summaries or Show Links go off, a
source stops, or BriefBar quits; and nothing is read while Show Links is off or once the summary is taken back. A part
the prompt has no room for says it's left out, "(Comment threads left out for length.)", and so do the older comments
of a work item that don't fit or weren't read, by its comment count, "(2 earlier comments left out)":

- Azure DevOps (`WorkLinksStore.context`; every request a GET): a pull request's description, in plain text, without
  what its template asks its author in HTML comments, from a GET of it; and its comment threads, your pull requests'
  as already read and others' read where the pull request says it is (`PullRequestContext`): the unresolved ones a line
  each, the open ones first, the newest first, with who started it and where, what they said and the latest reply,
  and whether anyone else replied, "(replied, not resolved)" or "(no reply yet)", then how many are resolved, with the
  latest two in brief; each part at most 3,000 characters. A work item's texts, its description, repro steps and
  acceptance criteria, and its latest comments, up to ten, oldest first, so an answer follows its question, and, cut to
  fit, the newest stay (`ItemStory.Fact.keepsEnd`), from its details on
  screen, or read as when you open it (`WorkItemStory.context`), under its story's notes' labels, so they take those
  notes' places. A read that fails leaves its part out; once Azure DevOps asks to slow down, nothing more is read; and
  what's read as someone other than who the pull requests' refresh saw signed in is left out. That's up to two GETs a
  pull request and two or three a work item. The demo reads nothing: it has its pull requests' threads, a few made-up
  descriptions and its sprint's details.
- Copilot (`SessionConversation`, in `Sources/CopilotCore`, and `CopilotSource`): a session's conversation, from its
  log, opened below `~/.copilot` without following a symbolic link, for a session's ID, a UUID, only: the whole log
  when it's no longer than 4.5 MB, or else its first 512 KB, for what was asked first, and its last 4 MB, for the
  latest turns. It keeps what you asked, or another session did (a message whose `data.source` starts with `agent-`,
  said as "Another session"), and each answer that ended Copilot's turn, its own message without tool requests, or the
  summary it called its task done with, said once; not what it says as it calls tools, what an agent and its subagents
  say to each other, or the app's notices (`<system_notification>`). Each message is a paragraph, cut short, an ask at
  600 characters, an answer at 900 and the last one at 1,200: what was asked first, then the latest turns that fit in
  3,800 characters in all, with "(N earlier turns left out)", or "(part of the conversation left out)" where the middle
  of a longer log wasn't read. A read takes well under a tenth of a second, even for a log of hundreds of megabytes.
- GitHub: nothing more. BriefBar reads GitHub with one fixed query, so a GitHub pull request's summary has what that
  reads: its reviews, its checks and whether it can merge.

When a Copilot model is selected, `CopilotSummarizer` (in `Sources/CopilotTasks`) runs `copilot -p <prompt> --model <model> --reasoning-effort low
--available-tools=briefbar_no_tools --deny-tool shell --deny-tool write --disable-builtin-mcps --no-custom-instructions
--no-ask-user --no-color --silent --name "BriefBar summary" -C <folder>`, through `ProcessRunner`, with your login
shell's environment, for two minutes at most. No tool is called `briefbar_no_tools`, so the model has none: an empty
`--available-tools` would leave it every tool, as the CLI takes that as no limit. The folder,
`~/Library/Application Support/BriefBar/Copilot/Summaries`, is BriefBar's own and empty, so no project's instructions,
skills or MCP servers apply. Only the chosen model is used. The CLI keeps each run as a session, as it keeps every
session, named "BriefBar summary"; the Copilot app doesn't list them, and nor does BriefBar, even when it finds sessions
from their folders, without the app's database (`SessionStateScanner` leaves out those that worked in that folder,
`CopilotPaths.briefBarSummaries`).
When it fails, `CopilotSummarizer` tells from what the CLI said whether it isn't signed in ("No authentication
information found"), the model isn't on your plan, or your premium requests ran out, and the card says so in a
sentence, "The Copilot CLI isn't signed in. Run copilot in Terminal once.", with what the CLI said in its tooltip,
**Choose Model…** for a model that isn't on your plan, which shows the setting, and **Try Again**.

The summary is kept in memory only, until BriefBar quits, you close it, Show Links or Summaries goes off, or a source
stops, taking what it told with it; one being written is stopped then, and **Stop** stops it too: the model isn't asked,
or its answer is dropped, and `ProcessRunner` stops Copilot, with whatever it started, as at its timeout. Changing models
also stops summaries being written, without starting another; written summaries keep the model that wrote them. The
stories it was waiting for
stop being read, unless the details asked for them too, and a story the details are reading already is waited for rather
than left out. Once what it summed up says something else, it's out of date: what's linked, each one's state, title or
status, or what its story says, as Copilot was given it: where it stands, its facts, how its runs stand, with a failed
one's first error, all that Copilot recorded of its work, and a work item's description and latest comments
(`StorySummaries.Input`); or what was read for it, as it was last read, part by part, such as a reply in a pull request's
comment thread, which changes neither its row nor its story: a part that says something else, or that wasn't there,
counts, but not one that couldn't be read again, as when its read failed. That's read again only as one ten minutes old
or more opens, before it's written again. How long ago anything was isn't part of it, so a task's row and story say "Working" rather
than for how long, which its date says, and a pull request without recent activity says just that; nor is what
Copilot's doing just now, on a session's or a task's row or story, "Working: Run the cart tests" being just "Working"
(`StorySummaries.steady`), nor what a session at work said last, which change every few minutes, while its checkpoints,
its asking or its ending do count; and a story that's
been forgotten since, a quarter of an hour on, makes no difference until it's told again. Nor do a work item's
description and comments when they're known only then or only now: its story has them only while its details were read
and all of them only when its comments could be read too (`ItemStory.notesRead`). Read in full both then and now, a
first comment does, and so does the last one gone. Its caption then says **Out of date**, in bold, and its foot what
changed, "Since then: !4120 changed.", with **Summarize Again**; what it says turns a little lighter. The demo makes
summaries up (`DemoSummaries`) and never runs Copilot, nor does opening anything write one in `--render`, of the demo or
your own data; the demo's pictures show a summary about to be written as it opens, as it's written, once it is, as it's
written again, when that couldn't be, out of date and failed, the line that offers it while it's off (`summary-*`),
and the setting with Show Links off; a pull request's and a session's page with theirs; and a pull request's and a session's summary under its row (`rows-summary-*`), which the other pictures
of the lists don't show.

**Your edits.** Linking adds a link of your own. Unlinking takes it away, or, for a link a source knows, hides it in
BriefBar until you choose **Show Hidden Links**; hiding a pull request's link hides what's linked through it too.
Nothing goes back to Azure DevOps, GitHub or Copilot: the links are BriefBar's own. The edits are kept in the
preferences (`links`) as references only, never titles; those older than 180 days are forgotten, and turning a source
off forgets the ones about its things. A reference another program writes there is checked as BriefBar's own are, or
left out.

**What's read for it,** only while it's on:

- Azure DevOps (`LinkEngine`, with the pull requests' client, after each of their refreshes; every request a GET): each
  of your pull requests' work items, then every quarter of an hour; the sprint's work items with their relations, while
  the sprint is on screen, and, with My Work's + All My Tasks, your open tasks and bugs outside it with them; and what the
  linked work items and pull requests that no list shows are, so their rows can
  say it. When someone else signs in to the Azure CLI, all it read goes, with what was told and summed up of it, and it
  reads again from the start, as them. The [table below](#where-the-data-comes-from-1) has the requests.
- Copilot: the same database, read-only, in a query of its own, which an app without those columns doesn't answer:
  the list of sessions is read as before.
- GitHub: nothing more. Each pull request's branch comes with the one query (`headRefName`).

**Linking more.** **Link…** opens a window that lists what's linked, then up to four suggestions (`LinkSuggestions`):
on the same branch, naming the other's number (a session called "Fix 5101", a branch `users/robin/5101-fix`), sharing
words of its title, in its repository; then everything else that the sources that are on list. Checking one links it,
unchecking unlinks it. It also takes a pasted link to an Azure DevOps pull request or work item, a GitHub pull request,
or a session (`ghapp://sessions/<id>`, or its ID).

## Microsoft Teams

### Where the data comes from

When Teams shows a notification, macOS keeps a copy in Notification Center's database:

| | |
|---|---|
| File | `~/Library/Group Containers/group.com.apple.usernoted/db2/db` (SQLite, WAL mode), protected by macOS: reading it needs Full Disk Access |
| Tables | `app(app_id, identifier, badge)`, `record(rec_id, app_id, uuid, data, request_date, request_last_date, delivered_date, presented, style, snooze_fire_date)`, and `categories`, `dbinfo`, `delivered`, `displayed`, `requests` |
| Teams' rows | `record` rows whose `app` is `com.microsoft.teams2` (new Teams) or `com.microsoft.teams` (classic) |
| Each row's `data` | A binary plist: `{app, date, req: {titl, body, iden, cate, usda, …}, uuid, …}`. `req.usda` is the notification's user info, archived with NSKeyedArchiver |

Teams' user info, as of Teams 26261 on macOS 27:

| Notification | `default_type` | `default_id` | Message ID | Title / body |
|---|---|---|---|---|
| 1:1 message | `chats` | `19:…@unq.gbl.spaces` | `default_options` JSON `messageId` | sender / text |
| Group or meeting chat message | `chats` | `19:…@thread.v2` (meeting chats `19:meeting_…`) | the same | chat name / `Sender: text` |
| Reaction to your message | `chats` | the 1:1 chat's ID | the same | `<emoji> <Name> reacted to your message` / empty |
| Channel post or reply | `channels` | JSON `{channelId: 19:…@thread.tacv2, replyChainId}` | `default_options` JSON `messageId` | `<Name> posted a new message`, `<Name> replied to …` / text |

Messages, unlike reactions, have a reply box: `textInputsend_type` `chats`, and
`textInputsend_options` JSON whose `convId` is the conversation ID again. That's how BriefBar
tells them apart. No field holds a link, so BriefBar builds one (see
[Opening a chat](#opening-a-chat)).

Notification Center keeps a limited number of notifications per app: 100 for Teams on the Mac this
was built on, about two days' worth, half of them channel posts. It drops old ones as new ones
arrive, and nothing in the database records whether you've read a chat: `app.badge` stays empty,
and `presented` and `style` don't track it. Reading a chat in Teams doesn't remove its notifications
either (Teams 26276 on macOS 27): they stay until Notification Center makes room, or you clear them.

BriefBar never changes the database. It opens it with a read-only SQLite connection, for a few
milliseconds per read, and never copies it. What a query sorts stays in memory, never in a temporary
file (`PRAGMA temp_store = MEMORY`, a setting of the connection that writes nothing to the
database). Like any SQLite reader, it takes brief shared locks and
updates SQLite's shared-memory index (`db-shm`) while it reads; neither changes any data.

### Deciding what's unread

The [table in the user guide](user-guide.md#microsoft-teams) lists the rules. In more detail
(`UnreadTracker` in `Sources/TeamsCore`):

- **Arrival.** A chat message is unread if it was delivered after the chat was last read, or after
  BriefBar started (on its very first launch, everything already stored counts as read, so the
  counts are never wrong on day one). A message posted twice, for example after an edit, is counted
  once: messages are keyed by conversation and message ID.
- **Leaving Notification Center.** When notifications leave the database, either Notification
  Center made room for new ones, or you clicked or cleared them (or Teams withdrew them). BriefBar
   tells the two apart by the count: if the database holds as many Teams notifications as it
  ever has, and at least as many arrived as left, it made room, and those chats stay unread. BriefBar
   keeps them, although Notification Center no longer has them. Otherwise their chat is read up
  to them.
- **Expiry.** Unread messages older than **Keep Unread For** count as read, for the chats BriefBar
  doesn't see you read.
- **Teams' read markers**, while **Mark Chats Read When You Read Them in Teams** is on, as it is by
  default. Teams keeps how far you've read each chat in its own data on the Mac (see
  [Teams' read markers](#teams-read-markers)): the ID of the newest message you've seen. Every
  message up to it in that chat is read, by message ID, and a message whose notification has none, by
  when it was delivered. That holds for messages whose notifications arrive later, and for saved chats
  loaded later. A marker that moves back, as **Mark as Unread** in Teams doesn't even do, or a chat
  Teams drops, makes nothing unread again.
- **Teams' dock badge**, while **Mark All Read When Teams' Badge Clears** is on, as it is by default.
  Reading a chat in Teams leaves its notifications alone, but the badge gets smaller as you read, and
  disappears once nothing in Teams is unread. `lsappinfo info -long -only StatusLabel -app
  com.microsoft.teams2` reads it every 5 s while Teams runs, and when Teams comes to the front or
  leaves it, without any permission. It needs `-long`: without it, macOS 27's `lsappinfo` leaves
  `StatusLabel` out. When a badge BriefBar saw disappears, in the same Teams process, and is still
  gone 10 s later, everything delivered until it went counts as read. The wait passes over a badge
  that's back right away, as it might be while Teams reloads. No badge says nothing by itself: not
  while Teams isn't running, and not in the first minute after it starts, before it has set one. A
  badge that only gets smaller doesn't say which chat you read, so it changes nothing.
- **Launching again.** Notifications delivered after the last read BriefBar took in count as
  unread. It records when that read started every minute and when it quits, so a stretch when it
  couldn't read the database never counts as seen.

Counts are chats with unread messages, like Teams' own badge.

### Teams' read markers

Teams' window is a web app in Microsoft Edge's WebView2, which keeps the site's IndexedDB databases in
Teams' container. One of them keeps how far you've read each chat:

| | |
|---|---|
| Folder | `~/Library/Containers/com.microsoft.teams2/Data/Library/Application Support/Microsoft/MSTeams/EBWebView/<profile>/IndexedDB/https_teams.microsoft.com_0.indexeddb.leveldb`: `WV2Profile_tfw` for work and school accounts, and any other profile and Teams site (`https_teams.<domain>_<port>`) too. macOS protects it: reading it needs Full Disk Access |
| Database | `Teams:conversation-manager:react-web-client:<tenant>:<user>:<locale>`, object store `conversations`: a record per conversation, keyed by its ID (`19:…`), the one Teams' notifications have |
| Read marker | the record's `properties.consumptionhorizon`: `<message ID>;<when it was read, in ms>;<client message ID>`. The message ID is the one notifications carry (`messageId`), when the message arrived, in milliseconds since 1970. `0;0;0`, or nothing, for a chat never read |

Reading a chat in Teams (Teams 26276 on macOS 27) rewrites its record at once, with the marker at the
newest message.

Chromium keeps IndexedDB in LevelDB, and values in Blink's and V8's serialization formats. macOS reads
none of them, so `ChromiumIndexedDB` (in `Sources/ChromiumIndexedDB`) does, read-only, and only as
far as it needs:

- **LevelDB**: tables (`.ldb`) of blocks that Snappy may compress, and the write-ahead log (`.log`),
  each checked against its CRC-32C checksums. Of a key's writes, the one with the highest sequence
  number wins, so the folder reads as it was when the read ended, without LevelDB's lock: LevelDB
  never changes a table once written, and only appends to its log. A table that compaction removes
  while it's read starts the read over. Nothing is written, and nothing copied.
- **The MANIFEST**, which `CURRENT` names, lists the tables and logs that make up the database: its
  version edits, applied in order, leave the tables, and the logs from its log number on. LevelDB
  leaves a file it no longer needs until it can remove it, and one may hold a write that compaction
  has since dropped, a deletion included, so BriefBar reads only those, as LevelDB does as it opens the
  database: otherwise a conversation that was deleted would come back. A table it lists that's
  missing starts the read over, as when compaction replaces tables meanwhile, and so does a MANIFEST
  that `CURRENT` names but that's gone, as when LevelDB replaces it. A MANIFEST that can't be read, or
  that LevelDB would refuse, makes BriefBar read every file, and counts as a file that can't be read.
  LevelDB refuses one with a damaged record, even the last, though a log's last may be one still being
  written: going by the version before it would read tables that edit removed. It refuses files that
  are still missing too, so after three tries, BriefBar counts them against the MANIFEST, or against
  `CURRENT`. Like LevelDB, it skips the rest of a block that reads as zeros, as space never written,
  and reads on, in the MANIFEST and in a log; only zeros that run to the end may be space not written
  yet, which it reads again later, unless they break off an edit of the MANIFEST, which LevelDB never
  leaves as it writes, and refuses.
- **IndexedDB's keys** each start with a database, object store and index (`KeyPrefix`), and Chromium
  sorts keys by that first. So BriefBar reads the databases' and object stores' names first, then
  only the `conversations` stores' records, and skips every table block whose index entries say it
  holds neither, without reading it: on the Mac this was built on, Teams' 117 MB come down to a few
  dozen 4 KiB blocks. Each index entry is its block's last key, as Chromium's comparator leaves it;
  if one weren't, every block would be read.
- **Values**: the record's version, then Blink's envelope (version 21, with the offset of a trailer)
  around V8's format (version 16). Blink compresses large values with Snappy, and keeps one larger
  than 64 KiB in a file in the `.indexeddb.blob` folder next to the database. Plain objects, arrays,
  strings, numbers, dates, maps and sets are read; host objects, shared memory and WebAssembly
  aren't, and a record that holds one counts as unreadable.

Of each conversation, BriefBar keeps its ID and marker, in memory. The rest of its record, such as
its last message, is read only to get past it.

The log is watched as Notification Center's is: kqueue on the `.log`, which LevelDB keeps open, and
FSEvents on the folder, for the log being replaced as LevelDB moves its writes into tables. A write
is read 0.5 s later, from where the last read stopped: only the bytes appended since, and only write
batches that are all there. A record in a blob file is read again when its blob entry arrives, which
Chromium writes after it, often in a later batch. The folder is read again from scratch when its log
is replaced or its databases change, and every 10 minutes, which also finds Teams' folder once you
sign in.

Teams' own data is read only while BriefBar can read Notification Center's database, which takes the
same Full Disk Access: opening Teams' container without it would have macOS ask to let BriefBar access
data from other apps, and an answer there would let it read Teams' data without Full Disk Access. With
another Notification Center database, such as the demo's, BriefBar reads only what
`BRIEFBAR_TEAMS_CACHE` names, laid out as `EBWebView` is.

### What's saved

Unread chats must survive a restart even after Notification Center dropped them, so BriefBar
saves them, and only them, to `~/Library/Application Support/BriefBar/Teams/unread`:

- Per unread chat: its ID, kind and name, and its unread messages (ID, time, sender and text), at
  most 20.
- Sealed with AES-GCM (CryptoKit). The 256-bit key is a generic-password item in your login
  keychain, which macOS lets only BriefBar read, identified by its signature. BriefBar names that
  keychain by its file, `Library/Keychains/login.keychain-db` in your home folder as the user
  database names it, to look for, add, update and delete the key. It doesn't use the default
  keychain or the search list, which any program running as you can change with
  `security default-keychain -s` and `security list-keychains -s`. Given a keychain that isn't
  there, macOS adds to the default one instead, so without that file BriefBar saves no key, and so
  no chats.
- Only the app opens it. Any program can run BriefBar's binary. From a shell, macOS holds the app
  that shell runs in responsible, so the binary gets none of BriefBar's Full Disk Access, but the
  keychain would still give it the key without asking. So the command-line modes and `--render` never
  use the key. They read Notification Center with the access of whoever runs them, and count as
  unread only what arrived since the app last read it: a chat that only this file still has, because
  Notification Center dropped it, doesn't show there. Started any other way, they don't run at all
  (see [Programs that start BriefBar](#programs-that-start-briefbar)).
- Written atomically, readable only by you (0600), in a folder only you can open (0700) that Time
  Machine skips.
- A chat leaves the file as soon as it's read or expires, even while the database can't be read,
  and the file is deleted when nothing is unread. A file that can't be opened with the key is
  deleted, with the key.
- If the key can't be read when BriefBar starts (a locked keychain, or a declined prompt), the
  file is left alone and never overwritten. BriefBar tries again after 1, 5, 15 and 60 minutes,
  and merges what it loads, minus what was read since. Until then it doesn't record how far it has
  seen, so the next launch counts everything since as unread.

Next to it, `state.json` holds when BriefBar first read Teams' notifications, when it last did and
whether it ever had access. Nothing else about Teams touches the disk: Teams' read markers stay in
memory. Turning Teams off deletes both files and the key, without reading them, and the folder if
that leaves it empty.

### Updates are pushed, not polled

Notification Center keeps its database open. FSEvents reports a file's writes only once the writer
closes it, so it never sees them. BriefBar instead watches SQLite's write-ahead log (`db-wal`)
with **kqueue** (`EVFILT_VNODE`), which reports every write as it happens, and reads Teams' rows
again 0.3 s later, combining bursts, and once more a second after the last such read. SQLite writes
a commit to the log before it lets readers see it, so a read made while Notification Center is held
up between the two misses the commit, and when nothing is written after it, nothing else would read
it before the safety rescan. FSEvents on the `db2` folder reports the log being created or
replaced, so the kqueue watch can move to the new file. `db` itself is deliberately not opened for
watching: closing an extra file descriptor on a SQLite database drops the process's SQLite locks.

Notification Center writes for every app, so most writes change nothing for Teams; BriefBar
publishes only when Teams' notifications changed. Five timers exist, and none drives updates:

- a 15 s tick that refreshes relative times and expires old unread messages,
- a 60 s safety rescan that catches anything missed, for example after the Mac wakes from sleep,
- while BriefBar can't read the database, a check for access: every 2 s while the Full Disk
  Access window is open, every 30 s otherwise,
- while **Mark All Read When Teams' Badge Clears** is on, as it is by default, a 5 s check of Teams'
  dock badge, which runs `lsappinfo` only while Teams runs (see
  [Deciding what's unread](#deciding-whats-unread)), and
- while **Mark Chats Read When You Read Them in Teams** is on, as it is by default, a 10-minute read of
  Teams' read markers from scratch (see [Teams' read markers](#teams-read-markers)).

### Opening a chat

Clicking a chat opens Teams' documented link to a message in a chat, with Teams' own URL scheme so no
browser is involved, at the chat's oldest unread message:

```text
msteams:/l/message/<conversation ID, percent-encoded>/<message ID>?context=%7B%22contextType%22%3A%22chat%22%7D
```

It's opened with Teams itself as the handler. A message without an ID falls back to
`msteams:/l/chat/<conversation ID>/0`.

### Getting listed under Full Disk Access

macOS lists an app under **Full Disk Access**, switched off, once it has been denied a folder that
Full Disk Access protects. Notification Center's database doesn't get BriefBar listed: it's in a
group container, which macOS guards with its App Data protection
(`kTCCServiceSystemPolicyAppDataDetailed`, "found app sharing this group container" in `tccd`'s log),
and that denies quietly. So while it has no access, and Teams is on, when its Full Disk Access window
opens and when you click **Open Privacy Settings**, BriefBar tries to list the folders Apple's Stocks and Safari
keep, as the [FullDiskAccess](https://github.com/inket/FullDiskAccess) package does. That reaches
`tccd` as a Full Disk Access check (`kTCCServiceSystemPolicyAllFiles`), which it denies without a
prompt. Without access, nothing is read. Whether macOS then lists the app was confirmed up to
macOS 14 by that package's author. On later versions, the window still explains how to add it with
**+**.

Organizations can skip the step entirely: a configuration profile with a
`com.apple.TCC.configuration-profile-policy` payload that allows `SystemPolicyAllFiles` for
`com.asaf.BriefBar`, with its designated requirement, grants the access when their MDM installs it.
`scripts/make-pppc-profile.sh` writes one for a built app.

### Summaries

The ✨ button on a chat asks Apple's on-device model for one sentence: what the chat is about, and
anything it asks of you (`Summarizer` in `TeamsUI`, `SummaryPrompt` in `TeamsCore`, the model in `OnDeviceModel`).
The brief asks it the same of the chats it shows, while a list by state or the Overview is on screen
([The brief](#the-brief)).

- The session is created with `SystemLanguageModel.default`, the model that runs on the Mac. The
  framework also offers `PrivateCloudComputeLanguageModel`, which runs on Apple's servers; BriefBar
   never uses it, so nothing leaves the Mac.
- The prompt holds the chat's name and kind, and its unread messages with their senders, oldest
  first (its latest messages if none are unread). The newest messages that fit in 3,000 characters
  are kept, each cut at 600, to stay within the model's context window.
- A summary is kept in memory for as long as it covers the chat's newest message, and never saved.
- With **Show Message Previews** off, summaries are hidden too, since they'd reveal the same.
- Without Apple Intelligence (on a Mac that can't run it, or with it turned off), the setting says
  why. An unsupported language, a refusal or a busy model shows a short note instead of a summary.

### When the formats change

All three formats are undocumented, so every read is checked:

- **The database's layout.** `PRAGMA table_info` lists its tables and columns first. Without
  `app(app_id, identifier)` or `record(app_id, data)`, BriefBar reports which are missing and shows
  nothing rather than guess. The other columns are optional.
- **Each notification.** Records that aren't a plist, have no request, user info or `default_type`,
  or are chat notifications without a valid `19:…@…` conversation ID are counted. If none of the
  stored Teams notifications can be read, the lists say Teams' notifications have changed; if more
  than a quarter can't, they say how many. Well-formed notifications of kinds BriefBar doesn't
  show, such as calls, are set aside without counting against it, unless they look like chat
  messages (a reply box, or a chat's ID): that's more likely a renamed chat type, so they count.
- **Archives** are decoded with secure coding and plist classes only, so an unexpected class makes a
  record unreadable instead of being instantiated.
- **Teams' read markers.** Files, log records and values that can't be read are counted, values by
  why. If Teams' folder has no `conversations` store, or none of its conversations has the read
  marker field in the form BriefBar understands, the lists say Teams' read markers have changed: a
  chat never read has the field too, as `0;…`, so a new account, whose chats have no marker yet,
  isn't taken for one. If more than a quarter can't be read, or a file can't, or a log record is
  damaged, with others after it, they say some couldn't be read. A table LevelDB is still writing isn't in
  its MANIFEST yet, so isn't read; one that can't be read counts only after it has stayed unchanged
  and unreadable for at least 5 s, since without the MANIFEST, LevelDB writes a table where it'll
  stay, and one being written reads as broken until it's done. The MANIFEST, `CURRENT` or a log that
  can't be read counts after 5 s too, though Teams appends to it meanwhile: that doesn't make it
  readable. Each read rechecks those table paths,
  so finishing or removing one clears its warning even if the current log hasn't changed. Neither
  keeps the lists from showing: chats you read in Teams then stay
  unread until another rule reads them. Lengths, nesting, blocks' keys and sparse arrays are checked
  against what's there and capped, so a value can't make BriefBar read past it, or hold much more
  than it.

`--diagnose` and **Copy Diagnostics** describe all of this by structure only: table and field names,
counts, and the shapes of values, such as `<oneOnOne ID>`, `<13-digit>` or
`json {actionType: view, messageId: <13-digit>, userContextId: <guid>}`. They also show Teams' dock
badge as BriefBar reads it, and of Teams' read markers, the folders, counts of conversations and
markers, and the formats of their values.

### Why not Microsoft Graph or a server?

Graph would need your organization to consent to an app, lets an app poll a user's chats only once
a day, and delivers changes as they happen only to a public webhook, so a server. Organizations
that use Teams also rarely allow chat content, or summaries of it, to leave their Macs. Notification
Center already has everything a glance needs, on the Mac, and Teams' own data there says how far
you've read each chat.

## Azure DevOps

### Signing in

BriefBar gets bearer tokens from the Azure CLI:

```sh
az account get-access-token --resource 499b84ac-1321-427f-aa17-267ca6975798 --output json
```

The GUID is Azure DevOps's application ID. The CLI answers silently from its own token cache and
refreshes its sign-in by itself, so BriefBar never shows a sign-in screen unless the CLI is signed
out. A token lasts about an hour; BriefBar reuses it until five minutes before it expires, and asks
again if Azure DevOps rejects it. The token also says who it's for: when you sign in to the CLI as
someone else, BriefBar starts over with their pull requests, and what they've seen.

#### Organizations in other directories

An organization belongs to one directory (a Microsoft Entra tenant), and Azure DevOps reads it only
with a token from that directory. When it rejects a token, with 401 or a sign-in page, it names the
organization's directories in `X-VSS-ResourceTenant`. When the token's own directory (its `tid`) isn't
among them, BriefBar asks the CLI for a token from the organization's directory, and tries again:

```sh
az account get-access-token --resource 499b84ac-1321-427f-aa17-267ca6975798 --tenant <directory> --output json
```

It remembers the organization's directory while it runs, once a token from there works, so its next
requests get such a token right away; one that moves to yet another directory is followed the same way.
Only GUIDs from the header are used, never the empty one. When the CLI can't give a token from there,
because it isn't signed in to that directory, that organization's problem says so: "fabrikam is in a
directory your Azure CLI isn't signed in to", with **Sign In…**, which opens Terminal to run
`az login --tenant` with the directory's ID, and `--allow-no-subscriptions`, as every sign-in does, for an
account without Azure subscriptions. Until then, each refresh asks Azure DevOps once, with a token from your
directory, which directory the organization is in, so a move is noticed too. The other organizations'
pull requests stay listed and counted, as when any of them can't be read, and once the CLI is signed in
there, the organization is read with the rest. Until then, what's listed from it stays as it was read: its
pull requests' details, builds and merges aren't asked for. An organization in such a directory says so,
whatever else failed reading it, but Azure DevOps asking BriefBar to slow down comes first. A pull
request you watch, or that was sent to you, in such an organization says the same, and is read once
you've signed in there, when its turn comes round, rather than an hour later: such an organization takes
one of the ten reads a refresh gives those pull requests, then waits behind the others, and is said at
every refresh until it's read. When every organization you
watch is in such a directory, the pull requests sent to you from others are still read. The Sprint and
Pipelines sections, the Add Pipelines sheet, its projects included, and a work item's details say the
same, and the sheet offers **Try Again** to read its projects and search again once you've signed in;
pinned pipelines in such an organization are asked for once a refresh. A team you chose shows its
sprint even while the teams of the organizations you watch wait on such a sign-in, and the Sprint names
them with any other organizations whose teams, or your team's sprint, couldn't be read; a team BriefBar
finds for you then is shown, but kept only once it's been compared with theirs: it's looked for again as
each of their directories is signed in to, or as its own needs a sign-in, and stays unkept until their
teams are read. A team whose sprint can't be read for want of such a sign-in counts among them, and
doesn't take the turn of another; and a team found for you whose organization turns out to wait on such
a sign-in, as its board or another of its organization's sprints is read, is set aside, neither shown
nor kept, and another of yours is looked for. The command line and agents, which have no button, say what to run;
an agent's work item, asked for by its number alone, is looked for in your other organizations too, and
such an organization is named only when none of them has it. With no organizations chosen, an agent
looks in one of yours in such a directory again at most once a minute, so signing in there finds your
pull requests there. A directory's ID is never shown otherwise,
and what the Azure CLI says when it can't give a token goes to the log without IDs, email addresses (a
guest's user name included) or the names of directories it quotes, in single or double quotes, or names.
The log names none of these organizations, nor the others that couldn't be read with them, and says
only how many are in such a directory: a pull request sent to you comes from a chat. While nothing could
be read but such organizations, BriefBar looks again every minute, as it does while the CLI is signed
out.

Your own tokens come from your sign-in's directory: the CLI's default directory, the first time, and
then that same directory, asked for with `--tenant`, even once `az login --tenant` has made another
directory the CLI's default. So signing in to an organization's directory changes neither whose
sign-in BriefBar reads with, nor what it read in your directory. BriefBar starts from your sign-in's
directory as it last read with it, whichever section did, the pipelines or the sprint without pull
requests too (`ado.accountDirectory`), and where that account is from (`ado.accountOrigin`); the
command line and agents do too. Turning Azure DevOps off forgets both,
with what you've seen, and nothing read before then saves them again. When the CLI can't give a token in your
directory, BriefBar looks at its default directory's token: a guest's names where its account is from
(`idp`), its own directory or, for a personal Microsoft account, `live.com`. When that's your account's,
your directory only wants you to sign in again, and BriefBar says so, with **Sign In…** signing in
there, with `az login --tenant` and your directory's ID: a plain `az login` may sign in to another
directory without what yours asks for, such as multi-factor authentication. Otherwise someone else has
signed in to the CLI, and their directory becomes the one BriefBar reads with. Tokens kept for other
directories are for the same account as yours: when someone else signs in, those go too, and one from
another directory for an account from elsewhere isn't used by anything that asked for it, nor kept:
every token kept goes with it, and BriefBar asks for yours again, which tells who's signed in. Nor is one
that was on its way when someone else signed in, wherever they're from.

**Add Organization…** checks that your sign-in can read the organization, with `_apis/connectionData`,
before watching it, and says why when it can't. One it reads is watched. One in a directory the CLI
isn't signed in to is watched too, and **Sign In…** signs in there. One it can't read otherwise isn't:
one that Azure DevOps can't find, that isn't one of your organizations (`_apis/accounts`), or that you
have no access to. Only those are checked against your organizations: one read in another directory is
read as your guest account there, which `_apis/accounts`, asked as you, may not list. A project's name,
entered as an organization's, can be another organization's, even one in another directory: so when an
organization is in another directory, or isn't one of yours, BriefBar also says where a project's
organization is, the first part of its link. One that couldn't be checked, offline say, or whose
membership couldn't be, is watched, and its list says what's wrong. Turning Azure DevOps off while it
checks stops the check, and nothing is added.

An app started from Finder or as a login item doesn't get your shell's `PATH`, so BriefBar looks
for `az` in `/opt/homebrew/bin`, `/usr/local/bin` and the other usual places, then asks your login
shell (`command -v az`). Its runs of `az` turn off the CLI's telemetry and warnings, and each is
limited to a minute: `az` runs in a process group of its own, which is ended at the time limit, and
anything it leaves running that keeps its output open is ended half a second after it exits. Both `az`
and the login shell are responsible for themselves, so they never get BriefBar's Full Disk Access (see
[Programs BriefBar runs](#programs-briefbar-runs)). Set `BRIEFBAR_AZ` to the path of `az` to use another
one.

Signing in sits behind a small protocol (`AccessTokenProvider`). A provider using Microsoft's
authentication library (MSAL) can be added once there's an app registration to sign in with.

### Where the data comes from

All requests are GETs to the Azure DevOps REST API (version 7.1), but for the ten changes **Make Changes in Azure
DevOps** makes, last in the table, each when you click it ([below](#replying-and-setting-a-threads-status),
[your comments](#editing-and-deleting-your-comments), [a pull request's tags](#a-pull-requests-tags),
[moving a task to a sprint](#moving-a-task-to-a-sprint), [a work item's state](#changing-a-work-items-state) and
[dependencies on the Map](#dependencies-in-azure-devops)):

| Request | When | Provides |
|---|---|---|
| `_apis/connectionData` | once per organization, and again when you sign in as someone else; and when you add an organization, to check that your sign-in can read it | your identity ID and name |
| `_apis/git/pullrequests?searchCriteria.creatorId=…&status=active` | every refresh | your active pull requests, across all projects, with their tags (`labels`), as each list here has them |
| `_apis/git/pullrequests?searchCriteria.reviewerId=…&status=active` | every refresh | the ones you review |
| `_apis/git/pullrequests?searchCriteria.creatorId=…&status=completed&minTime=…` | every refresh | yours completed in the Done window |
| `{project}/_apis/policy/evaluations?artifactId=vstfs:///CodeReview/CodeReviewId/{project}/{id}` | per pull request | builds, status checks, reviewer and other policies |
| `{project}/_apis/git/repositories/{repo}/pullRequests/{id}/threads` | per pull request | comment threads, and activity: pushes, votes, reviewer changes |
| `{project}/_apis/git/repositories/{repo}/pullRequests/{id}/iterations?includeCommits=false` | only in a pull request's details, as the first thread on code or its Files come on screen; again whenever its branch or its target moves, as after a push, a move to another target branch or a merge into its target, and once for a thread on an update it hadn't read | its updates, and the commits each one's diff compares |
| `{project}/_apis/git/repositories/{repo}/pullRequests/{id}/iterations/{n}/changes?$top=2000&$skip=…&$compareTo=…` | with them: once for each diff a thread on screen was made on, and once for the diff of that update with the latest; for the Files, once for the latest update's diff with the base, and, once you've looked at the pull request before, once for its diff with the update you'd seen; up to five pages of 2,000 files | the files it changed, with their object IDs before and after |
| `{project}/_apis/git/repositories/{repo}/blobs/{objectId}?$format=octetstream` | with them: once for each version of a file that a thread on screen is on, and, in the Files, of each file whose row comes on screen, one file at a time, or whose page you open, up to 1 MB of it; four of these requests at a time | the file's text |
| `{project}/_apis/git/repositories/{repo}/items?path=…&versionDescriptor.version={commit}&versionDescriptor.versionType=commit` | instead, for a file that the diff didn't change, or without its object ID | the file's text at that commit |
| `{project}/_apis/git/repositories/{repo}/pullRequests/{id}/conflicts?$top=100&$skip=…` | only in the details of a pull request whose merge status says it has conflicts, as they show in a window you can see, and again once its branch or its target moves; a page of a hundred, up to ten | the files that conflict with its target branch, how each does, and whether someone resolved it in Azure DevOps |
| `{project}/_apis/build/builds/{id}/timeline` | once for each failed build of your pull requests, and again if it's retried and fails again: four a refresh; one that can't be read is tried again on the next refresh, then less and less often | where the build failed, and the first error there |
| `{project}/_apis/build/builds/{id}` | only when you open a pull request's build in its details (below), and when you open it again within ten minutes, or someone pushes to its pull request, retargets it, or Azure DevOps merges it again as its target moves, while it's open, to tell whether it ran again since | the run: its pipeline, commit, branch and how it ended |
| `{project}/_apis/build/builds/{id}/timeline`, `…/logs` | when you open a pull request's build in its details, unless BriefBar read it less than ten minutes ago, or half a minute while it's going, and it hasn't run again since | its stages, jobs and tasks, their errors, and how long each log is |
| `{project}/_apis/build/builds/{id}/logs/{logId}?startLine=…&endLine=…` | the same, for the step that failed | the last 200 lines of its log |
| `{project}/_apis/test/runs?buildUri=…&includeRunDetails=true` | the same, a hundred test runs a request, up to five hundred | the tests it published, by outcome |
| `{project}/_apis/test/Runs/{runId}/results?outcomes=Failed,Error,Timeout,Aborted` | the same, for its first three test runs with failures | the first 20 tests that failed, with their messages and stack traces |
| `{project}/_apis/build/builds?definitions=…&branchName=refs/pull/…&maxBuildsPerDefinition=25` | the same | the pipeline's runs on the pull request, for one that passed on the same commit |
| `{project}/_apis/build/builds?definitions=…&branchName=…&statusFilter=completed&$top=5` | the same | the pipeline's latest finished runs on the target branch |
| `{project}/_apis/build/builds?repositoryId=…&branchName=…&minTime=…` | after you merge a pull request (below): every refresh for half an hour, while one of its runs hasn't finished, and for a quarter of an hour after the last one did; five merges a refresh, the newest first | its target branch's runs, among them those on its merge commit |
| `{project}/_apis/build/builds?reasonFilter=buildCompletion,resourceTrigger&minTime=…` | the same, once a run on the merge commit has been found | the runs that runs started, such as a deployment |
| `{project}/_apis/build/builds/{id}/timeline` | for those runs, each pipeline's latest: every refresh while it runs, and once when it finishes (again if it's retried); four a refresh | its stages, whether one waits for an approval, and where it failed |
| `_apis/git/pullrequests/{id}` | when one of yours leaves the active list: five a refresh, the ones not looked up yet first; one that fails is tried again on the next refresh, then less and less often | whether it was completed or abandoned |
| `_apis/git/pullrequests/{id}` | for a pull request someone sent you, or that you watch, that isn't in your lists, also while its organization's lists can't be read: ten a refresh, the ones never read first, then the ones read or tried longest ago; one that's closed or can't be read is tried again an hour later, and one whose organization waits on a sign-in to its directory is tried, with the others there, when its turn comes round. Once Azure DevOps asks to slow down, or can't be reached, offline say, the rest are read at a later refresh, and none of them counts as one that can't be read: the one it couldn't be reached for is tried again at the next refresh, behind the others | the pull request, to list it |
| `{project}/_apis/git/repositories/{repo}/pullRequests/{id}/workitems` | only with [Show Links](#links): once for each of your pull requests, twenty a refresh, then every quarter of an hour, four a refresh; one that can't be read is tried again an hour later | its work items |
| `_apis/wit/workitems?ids=…&$expand=relations` | only with Show Links, while the sprint is on screen: when its work items change, and every quarter of an hour; 200 work items a request. Azure DevOps doesn't take the fields to return with relations, so all of them come too | the pull requests each of the sprint's work items links to, and, while My Work shows + All My Tasks, each of your open tasks and bugs outside it; and the dependencies between work items each is in, predecessors and successors, and the Related links it has with others, for My Work's Map |
| `_apis/wit/workitems?ids=…&fields=…` | only with Show Links: for the work items linked to your pull requests that the sprint doesn't show, and those you linked, and, while a window shows My Work's Map on screen, the work items it can show that no list or sprint has (those the dependencies and its lines name, and those you added), every quarter of an hour; 200 a request | their title, type, state, who has each, project and when they changed; and, while Pull Request Order is on too, their parent and backlog rank (`System.Parent`, `Microsoft.VSTS.Common.StackRank`, `Microsoft.VSTS.Common.BacklogPriority`), for By Mission's stories |
| `_apis/wit/workitems?ids=…&fields=…` | only with Show Links and Pull Request Order: for the parents of the tasks linked to your pull requests, their stories, that BriefBar doesn't read already, every quarter of an hour; 200 a request | their title, type, state, project and when they changed, to name a story's mission |
| `_apis/wit/workitems?ids=…&fields=…` | only with Show Links and My Work Page, while a window shows My Work's Map on screen with Parents other than None, however high it goes: for your work on it whose parent BriefBar doesn't read already, then for their parents, and theirs, a level at a time, as each read names them, then every quarter of an hour; 200 at most, 200 a request; one that can't be read is tried again an hour later | their title, type, state, who has each, project and when they changed, and their parent (`System.Parent`), for the Map's parents |
| `_apis/git/pullrequests/{id}` | only with Show Links: for a pull request linked to a sprint's work item, or that you linked, that your lists don't show, ten a refresh, the ones never read first; again every quarter of an hour while it's open, and every six hours once it's closed | the pull request, to show it |
| `app.vssps.visualstudio.com/_apis/profile/profiles/me`, `…/_apis/accounts` | finding your organizations; and when an organization you add can't be read, to tell whether it's one of yours | your organizations; then each one is checked for your pull requests, and when Azure DevOps asked to slow down before every one was checked, or none were found because some couldn't be checked (offline, say), it tries again a minute later, rather than keeping what it found as all there is |
| `POST {project}/_apis/git/repositories/{repo}/pullRequests/{id}/threads/{thread}/comments` | only with Make Changes in Azure DevOps on, when you click **Reply**, **Reply & Resolve** or **Reply & Reactivate**: once | your reply, in reply to the thread's first comment; Azure DevOps answers with it, as it keeps it |
| `PATCH {project}/_apis/git/repositories/{repo}/pullRequests/{id}/threads/{thread}` | the same, when you set a thread's status, or after your reply with Reply & Resolve or Reply & Reactivate: once | the thread's status alone; Azure DevOps answers with the thread, its comments as it has them now |
| `PATCH {project}/_apis/git/repositories/{repo}/pullRequests/{id}/threads/{thread}/comments/{comment}` | the same, when you save a comment of yours you edited: once | what the comment says now, alone; Azure DevOps answers with the comment, as it keeps it |
| `DELETE {project}/_apis/git/repositories/{repo}/pullRequests/{id}/threads/{thread}/comments/{comment}` | the same, when you delete a comment of yours: once | nothing but the comment; Azure DevOps keeps it, marked deleted, and deletes its thread once none of its comments is left |
| `{project}/_apis/git/repositories/{repo}/pullRequests/{id}/labels` | only in a pull request's details, for one whose lists don't carry its tags, such as one sent to you or that you watch: as they show on a window's page on screen, then ten minutes after they were read, and half a minute after a read of them failed, while they show; and after a change to its tags, as it settles, though Make Changes in Azure DevOps went off meanwhile, below | its tags |
| `POST {project}/_apis/git/repositories/{repo}/pullRequests/{id}/labels` | only with Make Changes in Azure DevOps on, when you add a tag to an open pull request: once | the tag's name; Azure DevOps answers with the tag as the project has it, which it makes when the project has none of that name |
| `DELETE {project}/_apis/git/repositories/{repo}/pullRequests/{id}/labels/{tag}` | the same, when you click a tag's ✕: once | nothing but the tag, by the project's tag's ID; the project keeps the tag |
| `PATCH _apis/wit/workitems/{id}` | only with Make Changes in Azure DevOps on, on My Work, when you confirm moving a task or bug of yours to your team's current sprint or its next, or click Undo: once | a JSON Patch (`application/json-patch+json`) of its iteration alone: a test of the path it's in, then the path it goes to, so Azure DevOps refuses it if someone moved it meanwhile; Azure DevOps answers with the work item as it keeps it |
| `_apis/wit/workitems/{id}?$expand=relations` | only with Make Changes in Azure DevOps on, on My Work's Map, right before each dependency you link or take away, of the work item that waits: once | its revision and its links, in order, to tell whether, and where, it has that link |
| `PATCH _apis/wit/workitems/{id}` | the same, right after: once, unless it has, or hasn't, that link already | a JSON Patch (`application/json-patch+json`) of its links alone: a test of the revision just read, then its link to the earlier one, `System.LinkTypes.Dependency-Reverse`, added, or the one at its index taken away, so Azure DevOps refuses it if someone changed the work item meanwhile; Azure DevOps keeps the earlier one's link back itself, and answers with the work item as it keeps it |
| `_apis/wit/workitems?ids={id}&fields=…` | only on My Work's Map, when + Task looks up a work item by its ID that BriefBar hasn't read: once | its title, type, state, who has it and its project |
| `PATCH _apis/wit/workitems/{id}` | only with Make Changes in Azure DevOps on, on the Sprint page, when you choose a state for a story, bug or task of the sprint's, and on My Work for one of yours, in the sprint or out of it, or any other in your team's project that BriefBar reads, such as someone else's on the Map, or click Undo: once | a JSON Patch (`application/json-patch+json`) of its state alone: a test of the state it's in, then the state it goes to, so Azure DevOps refuses it if someone changed it meanwhile; Azure DevOps answers with the work item as it keeps it |

The list endpoints have no "last updated" field, and new comments don't change anything in them,
so a pull request's details (policies and threads, two requests) are fetched on a schedule
(`RefreshPlanner`):

- every pull request without details, which is all of them on the first load, in parallel, four at a
  time;
- then, at most eight others a refresh: changed ones first (a push, a vote, a merge status or draft
  change), by when they were last read, then the ones that are due, by when they became due, the
  earliest first. One with a build or check in progress is due a minute after it was last read, the
  others three minutes after, and drafts and idle ones fifteen. So while more builds run than a refresh
  reads, the other pull requests still get their turn, and their new comments come in.

Requests honor `Retry-After`, in seconds or as the date to wait until (`RetryAfter`): when Azure DevOps asks to
slow down, nothing is sent until the time it gave, or for a minute when it doesn't say (`ADOClient.retryAfterUnsaid`).
When nothing can be read (offline, for example), your organizations' lists or, with none to watch, the pull requests you
watch or were sent, refreshes say so and back off up to ten minutes, and waking the Mac or getting back online refreshes
right away.

Each request goes only where it's sent, with the Azure CLI's token: no redirect is followed (`RedirectGuard`). One to
another host fails with an error that says so (`ADOError.redirected`), and one on the same host is an HTTP error like
any other, as Azure DevOps answers each request where it's sent. The error doesn't name the host, which can carry an
organization's name, as it goes to the log.

Azure DevOps can't push updates to a personal app: service hooks need a project administrator and a
server reachable from the internet. Pull requests and builds take minutes to hours, so a refresh a
minute is plenty.

### How a pull request's group is decided

The [groups table in the user guide](user-guide.md#azure-devops) lists them. In more detail:

**Checks.** Each branch policy becomes a check:

- **Build**: approved is passed, rejected is failed, running is running. A queued build whose
  context says `isExpired` has expired and has to run again; a queued build without a build ID
  hasn't run at all (for example, because it's queued by hand). A failed build's errors aren't part
  of its policy, so BriefBar reads the run's timeline, once, and finds where it failed as it does for
  a pinned pipeline: the earliest failed task (or job, or stage), with its stage and its first
  error. The list, the notification and the brief then say so: "shop-web CI · Run unit tests: 2
  tests failed in DeliveryEstimateTests." Until then, or when the timeline can't be read, they name
  the build.
- **Status** (posted by another service): rejected is failed; queued means waiting for it.
- **Minimum number of reviewers**, **Required reviewers** and **Proof Of Presence** are about
  approvals.
- **Require a merge strategy** is checked when the pull request is completed, so it doesn't count
  against being ready.
- Other requirements, such as **Work item linking** and **Comment requirements**, are reported as
  rejected until they're met: that means pending, not failed.

Only blocking policies count. A disabled policy is ignored. When a project doesn't let you read its
policies, nobody can tell whether a pull request there is ready: it waits, as **Can't read its
policies**, even when its threads couldn't be read that time. And ready means ready as the pull
request is now: until its policies have been read again after a push or a vote, it waits.

**Your pull requests** are, in order: in **Needs You** if something new needs you, or a comment you've
seen still waits on you (below); **Idle** if
they're drafts or have had no activity (comments, pushes, votes) for two weeks; **Failing** for a
failed build or status check, merge conflicts, a merge Azure DevOps couldn't make otherwise (its
`mergeStatus` is `failure` or `rejectedByPolicy`) or an expired build; **Waiting** while a reviewer
wants changes; **Ready to Complete** when every blocking policy passes (or, without reviewer
policies, someone approved) and every person it requires as a reviewer approved, whether a policy or
someone added them, since Azure DevOps doesn't complete it before; and **Waiting** otherwise, with what
it's waiting for. A team it requires counts as its policy says.

**Pull requests you review** are in **Needs You** for something new, or a reply or mention you've seen
that still waits on you, **Idle** if they're drafts,
inactive, or you approved them, **To Review** if you haven't voted, and **Waiting** if
you asked the author for changes.

**Reviews you declined** (`PRRecord.youDeclined`) are listed as pull requests you're not on
(`PRRecord.listedAs`): only while a reply or mention there, or a link someone sent you, needs you, and in
**Answered** until you've seen that you answered it. A review request, or new commits since your vote, doesn't
count, nor does your vote on one. They're in no mission while they aren't listed
(`PullRequestOrderFacts.pullRequests`), and `watch_pull_request` watches one rather than saying it's listed
already. One you watch is listed as before, in **Idle** as **You declined**. BriefBar still reads them, as
Azure DevOps lists them among those you review, so a mention there isn't missed.

A pull request that would be **Idle** or **Waiting** is in **Answered** instead while there's
something you answered yourself that you haven't seen yet (see below).

### What's left before you can complete it

A group says the one thing that matters most; each of your open pull requests also says all of it at
once (`PRReadiness`), once its details are read, from the same checks and votes as its group:

| Item | Said | Done when |
|---|---|---|
| A draft | ✋ **Publish the draft** | It isn't one |
| A reviewer who wants changes | ✋ **Sam wants changes**, **Sam rejected it**, **Changes requested** | Nobody does |
| **Minimum number of reviewers** | **1 of 2 approvals**, **Not approved yet**, **Approval policy pending** | The policy passes: **Approved** |
| No reviewer policy | **Not approved yet** | Someone approved |
| A reviewer it requires: a person by a policy or by hand; a team as a pending **Required reviewers** policy names it (`requiredReviewerIds`), or any that hasn't approved when the policy doesn't say | **Waiting on Sam**, **Waiting on 2 reviewers** | They approved; for a team, its **Required reviewers** policy passes |
| Builds | ✕ **Build failed** or **Build expired**, ✋ **Build hasn't run**, ↻ **Build running** | Every build passed |
| Status checks | ✕ **Check failed**, ↻ **Check running** | Every check passed |
| **Comment requirements** | ✋ **Resolve 2 comments** | The policy passes: **Comments resolved** |
| **Work item linking** | ✋ **Link a work item** | **Work item linked** |
| Any other blocking policy | Its name | It passes |
| Merge conflicts | ✕ **Merge conflicts** | There are none |
| A merge Azure DevOps couldn't make otherwise | ✕ **Merge failed**, **Merge rejected** (by a policy) | It merges, usually after another push |
| Policies you can't read | **Can't read its policies** | Never: nobody can tell |

What's left comes first, as the lists order states: what waits on you, what failed, what's running and
what waits on others, then what's done. Without a comment policy, open threads (active or pending) are
said, as **2 open comments**, but don't count against it. It's ready, with nothing left, exactly when it
would be **Ready to Complete**: everything it requires is done, as the pull request is now. Something new
that needs you, or two weeks without activity, still puts it in **Needs You** or **Idle** first. After a
push or a vote, until its policies are read again, it says what was read last, and isn't ready. When
enough people approved but a **Minimum number of reviewers** policy still isn't met, as when the last one
to push can't approve, it says **Approval policy pending**: BriefBar doesn't read who the policy counts.

A row says what's left on its last line (`PRQuietLine`), in that order, as many by name as fit, then how many more,
"+2", or only "3 left", the rest in its tooltip; not what's done, nor an item its reason says already, such as
**Merge conflicts** under a pull request failing for them. Its tooltip, VoiceOver and its details' **What's Left** say
all of it, what's done too.

**Sorting.** The list, in the menu bar and on the window's page, is by status unless you sort it by
date (`PROrder`, in the preferences as `ado.pullRequestOrder`): then every pull request but Done's and
Idle's is in one list, by when it was created, the newest or the oldest first, and each row's time is
its age. Idle's, folded below it, are in the same order; Done's, closed already, stay the latest first.
Counts, the brief, notifications, widgets and lists by state stay by status.

**Changing a mission yourself.** With Pull Request Order on, an Azure DevOps pull request's **Mission** menu, in its
row's menu, its details, a Map node's right-click and a Board card's menu, changes where it goes By Mission
(`OrderChanges`): **Set as Next to Merge**, one for each mission, so that what waited for nothing there waits for it;
**Merge After ▸**, to check or uncheck what it merges after; and **Move to Mission ▸**, into another mission, named by
what lasts (an order by its ID, a chain of branches by one of its pull requests, the pull requests opened under a
session by that session, a story's by its work item), a **New Mission** of your own, or **Not in a Mission**. A stacked
branch is a fact: it counts wherever it leads, in a session's order and from one mission to another, where the Map puts
the pull request a wave on and says where the other is; only retargeting changes it, and Set as Next waits for the one
it's stacked on to merge and for the retarget. Then come your changes, then sessions' orders: an order's line that would
go round with them is set aside and says so, also when it goes round through another mission, such as with what you set
as next there. Two orders that put the same pull requests the other way round each keep their own, and both say so, for
you to check the order. Your changes are a layer, kept by pull request and never written into an order, so sessions go
on telling theirs. Each keeps the place the orders gave the pull request when you made it, and a session's later change
wins only where it goes against yours: a revision told after yours that names it in another mission than the one you
moved it to, takes it out of the order you moved it to or changed it in, or puts it after what you took away, or after
anything where you set it as next, also in a stack, a chain or a session's pull requests that it takes it out of, or,
for what a split moved, puts a line across the split (below), shows instead, says so, and **Put Yours Back** makes yours
hold again. One that moves it toward yours, such as an order taking
out what you moved out of it, naming what you moved into its mission, or naming as you had them what you changed among a
stack's, a chain's or a session's pull requests, where what you set there goes over to that order (your next only while
no other of yours is next there, and back to where you set it once the order no longer names it), or one that changes
what you didn't, becomes what yours replaced, and yours holds; so does telling the same order again, or as it was when
you made yours, whatever it said between, and a revision told before yours that BriefBar saw only after. An order
forgotten since is no change. One limit: an order that takes in the one you set as next among a stack's, a chain's or a
session's pull requests, but not all the others, takes your next with it, and those it leaves wait for it only where
they're stacked on it, with no note, as BriefBar doesn't keep which were with it when you set it. A row with no order known shows a quiet ✎ where
your change says something of it, such as that you moved it there, or that the order you set it as next in is gone; and
one beside an order that doesn't name it, stacked with its pull requests, shows your change as any row does: what you
put it after, with ✎, that the mission you set it as next in is gone, or that an order went against it, with Put Yours
Back. A mission your changes name that's gone, as its key changed, is followed by them and by what Undo would put back,
as Focus and the name you gave it are, by one rule (`OrderBoard.successor`): to the mission all its open pull requests
went to, but those your changes moved into it or out of it, when that's their story's, once Show Links reads it; out of
a story's, as Show Links is turned off, to the chain, GitHub stack or session's they went to that has no other open one,
when it's the only one (a teammate's on its own, in no mission, doesn't count), so what followed them in comes back out
with them, and goes back in as they do. When they went to more than one, as a teammate's chain or a session's, it waits
on the story's mission, as which one it came from isn't known: only the card of what you put in it, if anything, has its
Focus and your name, saying it shows once Show Links reads the story. For a chain, it goes to the chain or
GitHub stack they're in now, or the one with the most of them, as you split it, the first shown of those with as many;
else they wait. The mission one you didn't move was in, as you set it as next or put it after another there, goes on
only to a mission that has it. Where you set one as next in a chain stays on the chain: in its story's mission it's next
among the chain's own pull requests and those you put in the mission, so a teammate's of the same story doesn't wait for
it. One you set as next in a story's mission stays that mission's, following its pull requests only to another story's,
as all their tasks move to it and no other is open there: while it doesn't show, its row says so, and a teammate's pull
request for the story that comes meanwhile waits for it too once it does; and one set among a session's pull requests
that went whole to their story's mission is that mission's from then on, so a teammate's that joins it later waits for
it too. Elsewhere it follows only to a mission with all of them and nothing else open but what you moved, never to a
part of one that split, so that others there don't wait for it, and it holds again as the mission comes back whole; else
that row says the mission you set it as next in is gone, or, for a story's while Show Links hasn't read the stories,
that it shows once it does. **Undo** takes back your last change, to a mission or to a stage, one at a time, in memory
only; a change to a mission shows its Undo in the card you made it in, a Move's, Put Yours Back's and Undo Your Changes
to It's in the card you chose it in, though the pull request leaves it, or in its mission's lane on the Board, or at the
top of the list once that card is gone, or with the Board's Lanes: None. A change BriefBar refuses says why beside it.
BriefBar keeps them in the preferences (`order.changes`) as references, codes and dates, never titles, those about a
pull request sent to you in a chat in memory only; with where the orders put each when you made it, and, for what a
split moved, when it did, the lines of its order it knows, and why an order took it back, but only of the
orders BriefBar still keeps, and not a pull request sent to you only in a chat that none of those names anymore
(`OrderChanges.forgetPlaces`), so that a session telling an old revision again that named it then goes against yours; at
most 500, refusing more rather than dropping one; each until two weeks after BriefBar saw its pull requests merge or
close. Turning a source off forgets those about its pull requests,
turning Pull Request Order off keeps them, unused, and **Forget All Orders…** forgets them. Nothing goes to Azure
DevOps.

#### Suggested splits

While Apple Intelligence is on, BriefBar asks it, on this Mac (`MissionNamer`, `MissionSplitting`), whether a mission
that By Mission shows on screen has become different pieces of work: a story's, a session's order, or the pull requests
opened under a session, which BriefBar or a session put together and which can drift; not a chain or a stack, whose pull
requests depend on each other, nor one of your own, nor one that finished. Its parts are its open Azure DevOps pull
requests, joined by every relation BriefBar shows between its pull requests, stacked branches, an order's lines, yours
and review advice, whatever became of them, as a line BriefBar set aside, though not one you took away, so that no
suggestion separates related pull requests; each mission of your own that a split moved pull requests into from it is
one part more, labeled as split off before. Each part goes in the question by one title, its first pull request's, else
its first work item's: with several, such as a task's beside its pull request's, or a stack's, Apple's model split
single pieces of work in two, the same in either order, where one each split none. A mission is asked about only with
three open Azure DevOps pull requests or more, in two parts or more, at most 12, each with a title. A part stays where
it is when it has a pull request that merged, closed or BriefBar can't see, a GitHub one, one a change of yours is
about, here or in another mission, as one you set as next to merge in another mission it's in too, or one a change of
yours names a chain by; or one another mission has too, as another order names it, which a split would take out of that
one as well, with that order's lines: only open Azure DevOps pull requests that this mission alone has and no change of
yours is about move.

It's asked after the names on screen, one mission at a time, once what it's asked of has stayed the same for five
seconds, once the sources have read what they show, and again only when that changes, or BriefBar tells it another way,
as with Show Links off: its parts as they join, their open pull requests, their work items and stories, and the sessions
that opened them, never a title alone (`MissionSplitQuestion.Makeup`). It's asked twice, with the likeliest words: its
parts in order after the story or session it's for, then in reverse order without it, and only what both answers
separate counts; the first answer that sees one piece of work settles it. Between one answer and the next, its own or a
group's name's, it stops once the mission has left the screen, keeping what it found for when it's back and settled, the
first question's answer too, so that only the second is asked then, as when Apple Intelligence was busy; or once what it
finds can't count: the mission changed, or Pull Request Order or the source it's from went off. On made-up missions,
before this shipped, that suggested splitting none of 40 that were one piece of work, also with stacked parts and with
their tasks' titles to hand, and caught 6 of 18 that had drifted, each grouped right: it's often quiet rather than often
wrong. Each title is quoted as data, never a name you gave. The answer comes in a set shape, by guided generation
(`OnDeviceModel.Shape.split`): whether it's one piece of work, then two or three groups of the parts' numbers; one that
doesn't place each part once gives no suggestion. Which group keeps the mission, its key, its Focus and the name you
gave it, BriefBar chooses the same way each time, never the model: the one with what stays, else the one with the most
open pull requests, then the one opened earliest. Each other group goes into the mission split off it before that's in
it, else to a new mission of your own when it has two pull requests or more, else out of missions. There's no suggestion
where what stays is in two groups, a group has two missions split off before, or the one that keeps the mission has one:
a split never joins missions. Nor is there one that would leave a story's mission, or the pull requests opened under a
session, with one open pull request, as that's no mission once Done no longer lists those that merged or closed. The
groups' names, the kept one's unless you named it and each new mission's, are asked as a mission's are, and are the
names those missions get, Apple Intelligence's, in memory. A suggestion is kept in memory only, and none of it goes to
the log, but how many groups it has, nor to agents.

**Split** is one change of yours (`OrderEdit.split`), with one **Undo**: each pull request it moves keeps the mission it
came from (`OrderChange.splitFrom`), and what each waits for doesn't change. It goes by the orders as agents last told
them, as every change of yours does: when a revision BriefBar hadn't heard of yet relates what the suggestion separates,
it doesn't hold, and nothing moves. A mission split off a session's order keeps that order's lines among its pull
requests, at the order's latest revision, and Any time only where the whole of that order's pull requests went there;
from a story's mission or a session's pull requests, it has no order known. A revision of that order told after the
split that puts a line across it, either way, between one it moved and one of the order's own that it didn't move with
it, in the order's mission or split off it to another, takes what the split moved together back into the order's
mission, as the order's later change (`OrderChanges.splitsTakenBack`), so that no split cuts an order's lines: each says
why, "‘Checkout flow’ put !4402 after it", or "took it back with !4405", with Put Yours Back; one the order named then
and no longer does stays, with nowhere to go back to. And as the order takes one of them back, in any way, as by naming
it again elsewhere in its mission, the rest of what the split moved with it goes back with it, also one that comes back
to them since, but not one a split moved there, or you put back there, since. Only a line that crosses the split as
BriefBar first sees it: not
a line you took away, nor one to a pull request you moved elsewhere yourself, nor one among what the split moved
together, which each keeps as it sees them, with the order's lines it had when you last changed it, and those another the
split moved from that order keeps (`OrderChange.linedWith`), so one that comes to cross later, as a pull request leaves
them, or goes back to the order's mission, takes nothing back. Undo puts back exactly what your change touched, so one it
brings back where the split put it knows only the lines it knew then and those it saw there since: a line its order told
while it was out, moved, undone or taken by another order, that crosses the split is later than your change, and takes
them back, as it would have had you never changed it, as it does one an order BriefBar forgot that had taken it brings
back; and Undo leaves taken back one its order took back since. One limit: another the split moved from that order that
saw that line while this one was out, as you'd moved it in with them, still knows it, as BriefBar doesn't keep when it
saw it, and a line either end knows takes neither back. Nor one that holds nothing up,
to one that merged or closed or from one that merged, which BriefBar sees only once it does again; one BriefBar can't see
counts, and `--mcp` goes by the same before the app notes it. Put Yours Back on
one the order took back puts back what it took back with it, or what it went back with, and on one another order took,
what the order took back of what the split moved with it since it moved it there, as one change, each keeping the
order's lines it has then, so telling
the same again takes nothing back, but a new line across does. **Keep Together**,
Undo, Undo Your Changes
to It or to This Mission, and an order that takes back what a split moved, as a session's later change does one you
moved, one told while BriefBar was closed too, which BriefBar notes as it starts, or as it takes one over from an order
BriefBar forgot (`OrderChanges.noteOverrides`), each
keep the mission it's in together as it's made now, or, while BriefBar can't tell yet, as it's made once it can: in the
preferences (`KeptTogether`, as `order.splits`), by its key, as digests (SHA-256) of what it's made of
(`MissionSplitQuestion.Contents`), one for each of its Azure DevOps pull requests and those of the missions split off
it, whatever became of them, each story, with its task, and each work item one is for, and each session that opened one,
never a title, until it has been made of something it wasn't for three hours (`KeptTogether.settleFor`), or two weeks
after BriefBar last saw the mission, counted as names' are. Made of less, as a pull request merged, closed or left it,
or a link or a session BriefBar no longer tells, it's made of the same, and so it is however its pull requests relate,
as a next you set or an order's line joins its parts, which its question is asked of. Those three hours count only while
BriefBar can tell what the mission is made of: it looks again whenever what it reads changes, and every hour, so what it
told at one look holds till the next, of which at most an hour counts (`KeptTogether.mostAtOnce`), as while the Mac
sleeps: so a read that fails, tried again each hour, or a source that tells less for a while, as when BriefBar starts
before the network's up, doesn't bring a suggestion back. How long one has differed is kept in memory, and starts again
as it's made of something else it wasn't, but not as something it was made of leaves it, as it isn't shown, or as you
keep it together again. What it's made of is what BriefBar can tell: with Show Links off, not which story each pull
request is for, so those for a story are among the pull requests opened under a session; with Copilot off, not who
opened them. So it keeps digests for each way it has told the mission, Show Links and Copilot each on or off, and
compares each only with what it told the same way: turning either off or on isn't a change, and a way it tells the
mission, the same for three hours, is kept with it, so a change from then on counts. A change within three hours of a
way it hadn't told before isn't seen. Nothing counts while a source still reads what it shows, however long that takes:
till Azure DevOps has read an organization's lists since BriefBar started, Show Links has read what each pull request is
for, and Copilot has read which pull requests its sessions opened, from the app's database where there is one
(`OrderFacts.isReading`); nor while Azure DevOps is off, or the latest refresh that tried to read anything read nothing,
neither an organization's lists nor a pull request sent to you, as offline, signed out, or with every organization in a
directory the Azure CLI isn't signed in to. A suggestion on screen holds the same way: told another way, by its parts
alone. Each follows its mission as Focus does (`OrderBoard.successor`); at most 200, the one seen longest ago going
first, which only brings back a suggestion you can keep together again. Turning a source off forgets those of its
missions, turning Pull Request Order off keeps them, their days waiting, and **Forget All Orders…** forgets them.
**Suggested Split…**, in the mission's **⋯**, shows one you kept together again, asking Apple Intelligence again if
BriefBar restarted since, or its parts changed, as one merged. A split applies whole: to take part of one, Keep
Together, then Move to Mission. A split's Undo puts back the names Apple Intelligence had given the missions it named,
with what it had asked them with, so that they aren't asked again (`OrderLastChange.names`); Undo Your Changes to It or
to This Mission doesn't, and the mission is asked its name again once it shows.

### A pull request's stage

With Pull Request Order on, each Azure DevOps pull request also has a stage (`PullRequestStage`), where it is in its
flow, which a row's colored label shows at the start of its last line, in the window, the menu bar's list and the
Overview, with why and who set it in its tooltip (`StageText.sentence`), and its details as a
track. `StageRules` works it out from what the lists already read (`PullRequestOrderFacts.stageFacts`), the Copilot
sessions on it (the tasks BriefBar sent to Copilot, and the Copilot app's sessions that opened it or say they work on
it; a task you went on with in the Copilot app does what the app says since, unless the app can't tell how it ended),
what you and sessions set, its order, and, for yours, how far it got (below). The first rule that applies decides:

| When | Stage | Says |
|---|---|---|
| BriefBar saw it merge | Merged | **Merged** |
| Someone else's: Copilot's pre-review runs, since what you set | Your review | **Copilot is pre-reviewing it** |
| You or a session set one, the latest of them, and it still holds | What was set | **Find a reviewer**, **Waiting on Sam**, **You set it 2h ago**, **‘Cart’ says it's ready** |
| Someone else's: you're asked, someone sent it to you, or new commits came since your vote | Your review | **Sam asked you**, **Priya sent it in Teams**, **New commits by Sam** |
| Someone else's: you want changes | In progress | **Waiting for Sam's changes** |
| Someone else's: you approved it, with or without suggestions | Approved | **You approved it** |
| Yours: a draft, but one a session finished writing that nobody else approved, which is yours to review | In progress | **Draft** |
| Yours: ready to complete, and its order lets it | Can merge | **Complete it** |
| Yours: ready to complete, after one BriefBar hasn't seen merge | Waits for another PR | **After !4102** |
| Yours: ready to complete, still targeting the branch of one that merged, or its order needs checking, or another order puts what it waits for after it | Waits for another PR | **!4101 merged: retarget it to main**, **Check the order**, **‘Payments’ puts !4102 after it: check the order**, naming that order's mission as its header does, at once as you or Apple Intelligence rename it (agents get **Another order**) |
| Yours: the reviewers it requires approved it, but it isn't ready to complete | Approved | What's Left's first item but what fails or changes someone wants, **Build running**; else who approved it, **Maria approved it** |
| Yours: not approved, once it got to Teammate's review or further: it lost its approval | Teammate's review | Who it waits for, as What's Left says it, or **Find a reviewer** |
| Yours: a session writes it, or waits for you, and it got nowhere yet, nobody else having voted on it | In progress | **‘Cart’ is writing it**, **‘Cart’ asks you** |
| Yours: a session that worked on it finished, or it got to your review before, and nobody else approved it | Your review | **‘Cart’ finished**, **Waiting for your review** |
| Yours: otherwise | Teammate's review | Who it waits for, as What's Left says it, or **Find a reviewer** |

Approved means what Azure DevOps counts: its approvals, the reviewers it requires and its other reviewer policies, all
done, as What's Left reads them (`PullRequestOrderFacts.isApproved`), and never while a reviewer it requires hasn't
approved, as one who wants changes or rejected it, which What's Left says only as changes someone wants; one that
requires nobody's review, as where its reviewer policy doesn't apply, isn't approved until someone approves it. While
what BriefBar read of its policies isn't current, as after a push or a vote until it reads them again, or where its
project doesn't let you read them, as What's Left's approval then stands for one vote, only the votes tell: not approved
while a reviewer it requires hasn't approved, or nobody has; else it stays where it got, Approved or Can merge too, so
one whose policies you can't read gets to Approved no more than to Can merge.

On yours, what goes on with it besides why it's in its stage never moves it: a session that asks you or writes it, a
required item that failed or expired, conflicts or a merge Azure DevOps couldn't make, and changes someone wants, each
where why doesn't say it already; the session that set its In progress writes it too, whether or not BriefBar sees it on
it otherwise, which **‘Cart’ is on it** says, so that Fix next doesn't offer it while that session may be fixing it.
They're its flags (`StageFlag`): after its reason, **Maria approved it · build failed**, **‘Cart’ finished · ‘Cart’ asks
you**, wherever its words show: its row's and its label's tooltips and its details, Up Next, and what its mission waits for, VoiceOver
hearing each after a pause; and marks on its card, **✕ Build failed**, **✋ Sam wants changes**. Fix next has what they
say needs you, from every column (below). Someone else's pull request that asks nothing of you, and that you haven't
voted on, has no stage.

**Someone else's.** One you want changes on waits for its author, not for you (`StageReading.waitsForItsAuthor`): it's
in In progress, but its label, card, track and Map node are in Waits' gray rather than In progress's color
(`StageReading.color`), and it never keeps In progress open on a narrow Board (`BoardCard.isYourMove`). One you
approved, with or without suggestions, as your vote in its reviewers says (`StageFacts.youApproved`), stays in Approved
until it merges, unless something brings it back to you, as new commits since your vote, or someone sending it to you,
do: it needs nothing more of you (`StageReading.youApprovedIt`), so its card and Map node are faded and wear Approved's
seal wherever they are, in a joined column or not, and it never wears Next (`PullRequestBoard.nextInColumn`).

**How far yours got.** BriefBar never moves one of yours back on its own, but where it loses what its stage stands for:
its approval, as when a push resets the votes or Azure DevOps requires another reviewer, back to Teammate's review from
Approved, Can merge or Waits; and Azure DevOps' readiness while it's still approved, as when its build fails or expires,
back to Approved from Can merge or Waits. Your review, once a session finished writing it, gives way once someone else
approves it; one someone only wants changes on stays there, marked. So BriefBar keeps how far each of your open pull
requests got, as it works it out itself, whatever was set (`StageRules.worked`, `StagesReached`, `order.reached`): Your
review, Teammate's review, Approved, or Can merge, for Waits too; nothing for In progress. A stage you or a session set
moves it either way, and once that ends, BriefBar goes on from the stage that was set
(`StageRules.reached(kept:ended:)`): Your review or Teammate's review, or, after In progress, from what Azure DevOps
shows alone, as it was sent back. Azure DevOps can list a new pull request before the Copilot app says which session
opened it: until BriefBar knows of a session writing it, at work or done, or a stage you or a session set on it ends,
and for ten minutes at most, one it first kept in Teammate's review is that session's, where the session was at work,
or done, by then: In progress while it writes it, Your review once it finished (`StagesReached.firstSight`). It's kept
in the preferences for each account you sign in with, each as its pull request's reference, its stage, when it got
there, as its stage said then, such as when the session that wrote it finished, so that one a session writes again
keeps how long it waited for your review, or, where BriefBar first kept it, when it did, whether that's where BriefBar
first kept it,
and when a list last had it, noted once a day; it goes once its pull request merges, closes or is a draft again, or no
list has had it for 30 days, as a stage you set does; 500 at most for each account, past which a new one isn't kept, and
its stage comes from what Azure DevOps shows alone. Without an account BriefBar knows, it keeps none. `--mcp` only reads
it. **Forget Stages…** forgets it, and turning Azure DevOps off; turning Pull Request Order off keeps it, unused, and
Forget Stages… is there for it then: while it's on, what it keeps comes back at once, or goes after 30 days on its own.

On the Pull Requests page, a row shows its order capsule after its label, whatever its stage, since its label's words
are in its tooltip. In the menu bar's lists, the Overview and lists by state (`PullRequestRow`), only a Can merge or
Waits row does, whose label's words, such as **After !4102**, said where its order puts it before they went to its
tooltip (`OrderRowContext.isSaid(by:)`), so that the row still says what it waits for. Beside
Can merge and Waits, whose words say where its order puts it, a card shows its order capsule only where
a change of yours speaks of it (`OrderRowContext.isSaid(by:)`): ✎ **Next to merge** for one you set as next, or, for one
an order went against yours, its capsule, which says so in its tooltip and to VoiceOver, with Put Yours Back in its
menu. You can set In progress, Your review or Teammate's review; Approved, Can merge, Waits and Merged come only from
what Azure DevOps and the order show. What you set holds until the pull request moves on (`StageRules.stands`): In
progress until new commits come, or a session writing it finishes (a review, such as Copilot's pre-review, ends
nothing); Teammate's review, on yours, until the votes others cast change (a digest of the votes, never who cast them),
so asking someone else to review it keeps it, and, on someone else's, until your own vote changes or new commits come;
Your review until you change it; merging or closing ends any.
**Finished My Review** sets Teammate's review: on someone else's, it takes it off your board until you vote in Azure
DevOps, which brings it back in Approved or In progress, as your vote says (above), or something new needs you there.
Sessions never put someone else's pull request in progress, whether they work
on it or set its stage. BriefBar never
votes or changes anything in Azure DevOps for a stage.

**What sessions set.** With agents on too, Copilot sessions tell BriefBar the stages of the Azure DevOps pull requests
they work on, with `--mcp`'s `pull_request_stage` ([below](#what-it-answers)), without you asking: In progress as they
start fixing one of yours, Your review once they've pushed their work, Teammate's review once you tell them you've
reviewed it.
The latest of what you and the sessions set counts (`StageRules.counted`), while it stands as yours would, whoever set
it, and its words say who, naming the session once (`StageText.namesWhoSetIt`): **‘Cart’ says it's ready · set 5m ago**,
on its card, in its details and tooltips, its row's too, and to VoiceOver, and they say after you where it replaced yours,
whose menu then has **Put Yours Back**, which sets yours again, as a new change. A session's own In progress also ends
as that session finishes, whether or not BriefBar sees it on the pull request otherwise, even one BriefBar sent work to
that you haven't opened in the Copilot app (`activitiesSince`); working on afterwards, at something else, it doesn't put
the pull request in progress. A Your review a session set ends as the votes change after it was set, as Teammate's
review does, unlike one you set, which stands until you change it: the session said its work was ready for you, as
**‘Cart’ finished** does, which gives way once someone else approves it, so one a teammate approved moves on to Approved,
Can merge or Waits, and one someone only wants changes on stays in Your review, marked. It keeps the votes as the session read them as it set it, after its push, so a reset of the votes that push
caused ends nothing. One that follows a Your review you set before the session read the pull request, with nothing set
since but sessions' In progress and such Your reviews, keeps no votes, and lasts as yours does, while yours is there
(`OrderKeeper.setStages`, `StageMark.follows`): it shows at once, as the session's, also
over that session's own work since yours, which would put it in progress, and a Your review you set outlasts the session
that pushed and says it's ready, as BriefBar's prompts ask, once a teammate approves, kept under it. Its menu has
**Let BriefBar Decide**, as yours alone would, which forgets both, and Undo of yours takes it with yours, rather than
leave it lasting on its own, also while the Copilot app doesn't list the session, so that it doesn't come back alone
once it's listed again, and also one `--mcp` kept since the app last read what sessions keep, as both read that again
first (`StageReading.followed`). Once yours is gone any other way, as when `--mcp` keeps the session's just as you undo
yours, it counts no more (`StageRules.counted`). A Your review you set also outlasts sessions' In progress over it,
with nothing else set since but such Your reviews (`StageMark.outlasts`): while that shows, after you, **Put Yours
Back** is in its menu, and once it ends, as its session finishes or new commits come, yours shows again, with the Your
reviews that follow it. Once a session's other stage replaced yours, **Put Yours Back** is there only while the latest
lasts: what the session says later counts as any stage does, Undo of yours leaves it, and once the latest ends none
does, yours neither.
Votes and commits end what a session set only as BriefBar read them after it set it, since the
session read the pull request itself just then, and what it sets is timed as that read ended. BriefBar reads them as the
refresh that read its organization's lists started, or as it was read by its link, a time a pull request kept as it was
while those couldn't be read keeps (`StageFacts.readAt`, `PulseSnapshot.readAt(of:)`). What a session set counts only
while the Copilot app lists the session (`MCPRelated.StageSessions`, `PullRequestOrder.listedSessionsDoing`), so an
archived one's goes with it: the app's chats and project sessions, and the tasks BriefBar sent, but not a session run in
a terminal, which the app's database doesn't have, so `pull_request_stage` keeps nothing for one; where BriefBar has
never read that database, such as without the Copilot app, every session that worked in the last day instead
(`SessionStateScanner`). Once the latest of them no longer stands, or the pull request merges or closes, none
counts, but, on one still open, a Your review of yours that outlasts what ended and the Your reviews that follow it:
yours goes, and BriefBar takes away from what each session keeps what it set before the latest, but those Your
reviews, or all of it once the pull request merged or closed, listed or not (`SessionStages.end`), so an older one
never comes back, also once
an archived session is listed again; **Let BriefBar Decide** takes away, with yours, what sessions set before it, and
the Your reviews that followed it, listed or not. Approved, Can merge, Waits and Merged come only from what BriefBar sees,
whatever a session says.

What you set is kept in the preferences (`StageMarks`, `order.stages`), for each account you sign in with, as one entry
for each pull request: its number, the stage, when, and only what would end it (`StageRules.mark`): the commit, for In
progress and for Teammate's review on someone else's, and the votes, for Teammate's review alone, on yours their digest,
how many of each others cast, never who, on someone else's your own vote; Your review keeps neither. For a pull request
listed only because someone sent it to you in a chat, it's kept in memory only, as what you've seen of it is. Either
way, an account keeps up to 500, those in memory counted with the others, and one no list has had for 30 days goes,
once Azure DevOps has listed what it shows since Pull Request Order turned on, as BriefBar started or in Settings, and
since it last told another account (`PullRequestOrder.timePassed`): till then, no list could note that it has it, so
one doesn't go after a month away while Azure DevOps can't read any of your lists, as when the Azure CLI wants you to
sign in again first. That's for Azure DevOps as a whole: once it reads some organization's lists, one in another whose
lists it can't read yet, as in a directory the Azure CLI wants you to sign in to again, or one you watch whose read by
its link failed, counts from when a list last had it, as before, so that one in an organization you no longer watch,
whose lists it never reads again, still goes. What
Undo puts back once there's no room waits in memory until there is. **Forget Stages…** forgets them all, and turning
Azure DevOps off forgets its own; turning Pull Request Order off keeps them, unused, those in memory too. Stages change
no group, count, notification or brief: they only label rows.

What each session set is kept apart, under `order.stage.<session ID>` (`SessionStages`), as Updates from Copilot
Sessions keeps what sessions report (`SessionReports`): only the session's own `--mcp` writes it, each pull request by
its reference with its stage, when, and what would end it, never a title, so two sessions writing at once never lose
each other's; BriefBar finds them by the prefix, as Pull Request Order turns on and whenever an agent changes something
(`AgentChanges`), and only ever takes away what ended, with a check that nothing changed since it read it. A session
keeps its latest 50 pull requests, each for 30 days; of 100 sessions at most, those that set one longest ago go first.
**Forget Stages…** forgets them too, and turning Azure DevOps off forgets what sessions set on its pull requests, and
turning Copilot off what they all set. None of it goes to Azure DevOps. The demo's sessions keep theirs in memory.

### What's next, and the Board

Up Next and the Board show stages; they read nothing more, and change nothing in Azure DevOps. `PullRequestBoard.make`
works out, from each pull request's stage and the missions, a card for each Azure DevOps pull request on your board, its
lanes, Up Next's slots and each mission's next steps, all with one order in each stage (`BoardOrder`). Up Next has a
slot only for a next step that's yours (`UpNextSlot`): Fix next; Your next review, the first in Your review's order; and
Follow up next, the first in Teammate's review's of those that wait on teammates alone
(`StageReading.waitsOnTeammates`), whose reviewers haven't finished, needing nothing else of you: Fix next has one that
needs a reviewer, a fix or an answer, never both, and one a session writes is in neither while it does, as it may be
fixing just that. Follow up next says who hasn't voted yet, those it requires first, a team by its name, but not a
service account, which never votes (`StageFacts.pendingReviewers`), and how long it has waited, since anything last
happened on it, a push, a comment or a vote (`StageFacts.lastActivity`), not since a comment that waits on you came, or
since you set it there, whichever came later (`StageReading.followUpSince`), "Waiting on Alex and Jordan · 20m"
(`StageText.followUpWords`); a narrow slot cuts the names short and keeps the time; with nobody left to vote, as when a
policy wants another approval, why it waits, "1 of 2 approvals · 2h". BriefBar reads nothing more for it: the reviewers
and their votes come with the lists, and the time with the details it reads. What waits on Azure DevOps or another pull
request has none: the Board's columns keep it, and completing a pull request is a click in Azure DevOps. Each column's
first card, across the lanes, wears **Next** on the Board where its order says what's next
(`PullRequestBoard.nextInColumn`, `PullRequestStage.firstWearsNext`): in Your review, Up Next's; in Teammate's review,
Follow up next's, the first card in its order that the slot has, even below others, such as those Fix next has or a
session writes, and none while it has none; in Approved, Can merge and Waits, BriefBar's order's alone; not in In
progress, whose next is Fix next's, nor in Merged. Fix next has what needs you from every column
(`StageReading.fixRank`, `BoardOrder.fixOrder`): the mission you focus on first, then a session that asks you, then a
build or check that failed, conflicts or a merge Azure DevOps couldn't make, then changes someone wants, then one of
yours that needs a reviewer, as nobody's asked to review it yet, **Find a reviewer · in Teammate's review**, after them
as nothing's broken, the oldest first; but none while a session writes it, which may be fixing just that. Its pull
request wears **Fix next** wherever it is; one in Your review is still your next review too, whatever its build. A
mission's next step is what a session asks you first, then its column's own, as a review, then what to fix
(`MissionNextStep.of`); what asks you and what to fix come as Fix next has them, whatever their columns
(`BoardLane.nextSteps`). The pull request you chose for a slot comes first in its column (below); then the mission you
focus on comes first in each stage, but in In progress, what needs you comes before it:

| Stage | Which comes first |
|---|---|
| In progress | What needs you, Fix next's, the mission you focus on first among it: a session that asks you, then a build that failed, then changes someone wants, the oldest first; then the rest, the mission you focus on first, as By Mission lists them |
| Your review | The mission you focus on; then the one that has waited longest, one that others build on as long as the longest waiting of those that wait for it, directly or through others, in any mission, as none of them can merge before it; of those that waited as long, the one more build on |
| Teammate's review | The mission you focus on; then Find a reviewer, then the earliest in its mission's merge order |
| Approved | The mission you focus on; then the earliest in its mission's merge order, then the oldest |
| Can merge | The mission you focus on; then next to merge, then any time, then those with no order; the oldest first, then as By Mission lists them |
| Waits | The mission you focus on; then the one closest to merging: one merge away when what it waits for can merge, one more for each that waits itself |
| Merged | The mission you focus on; then the latest first |

Only an open pull request its order numbers has a place in its mission's merge order (`BoardCard.position`): one that
merges any time, one in a group with no order, such as a family's, and one stacked with the order's without being in
it have none, and come after those that have one, as By Mission lists them. What waits for a pull request follows its
steps' prerequisites and what they're stacked on, such as a base the order doesn't name that a step's changes show
against (`BoardCard.waitingForIt`, `OrderMission.stackedBases(of:)`), not those places, as two lines in one order don't
wait for each other. It's only between open pull requests: nothing waits through one that merged or closed, as its order
then lets what comes after it merge, or holds it until you check the order. A mission's lane counts how long those in
other missions have waited, as Up Next does.

Up Next's slots go as many to a line as fit, each at least 176 points wide and at most 664, both times Text Size in
Windows, spread evenly over the lines (`UpNextGrid`), each with its title on up to two lines, as tall as the tallest on
its line. 664 is the page's width beside the sidebar in a 946-point window:
in a wider one, a line ends short rather than each slot stretching across it. With nothing in them, it says what they're
for: "Nothing to fix, review or follow up", or, on My Work with + Sprint Tasks or + All My Tasks, "Nothing to fix,
review, follow up or start" (`UpNext.nothingNext`).

**The one you choose.** A slot's title in Up Next is a menu, **Fix next ⌄**, of its pull requests in its column's order,
each with why it's there, the one it shows checked; a Board card's menu has **Make Next**, a toggle, and VoiceOver's
actions **Make Next** and **Let BriefBar Choose Next**, only in a column Up Next has a slot for: In progress, while it
needs you, for Fix next, Your review, Teammate's review, while it waits on teammates alone, for Follow up next
(`UpNextSlot.of`), and, on My Work, To start, for Start next (below); in the others, BriefBar's order alone decides
which comes first. Only one the slot has now can be chosen (`UpNextSlot.has`). The one you chose (`UpNextPicks`) comes
first in its slot's column, Fix next's in In progress, Your next review's in Your review and Follow up next's in
Teammate's review, ahead of all of the above, in every lane that has it (`BoardOrder.sorted`'s `first`), but on My Work
where your order has it, where it keeps its place (`BoardLane.items(in:)`), and first of its kind in its mission's next
steps, but in In progress only while it needs you, so that what needs you still comes first. Fix next's comes first of
what asks you or what to fix in its mission's next steps too, wherever it is; elsewhere it keeps its place: in another
column, as Teammate's review for one that needs a reviewer, and among its mission's reviews or reviewers to find. The
slot shows it with ✎, and its card wears **✎ Next**, or **✎ Fix next**. It stands while its pull request is on your
board in that stage, or, for Fix next, while it needs you, in any stage but Merged (`UpNextSlot.keeps`), a reviewer to
find included: one you chose as its build failed stays once it passes, while nobody's asked to review it; Follow up
next's waits while Fix next has it, as when its build fails, or a session writes it, and comes first again once it waits
on teammates alone. Once it moves on to another stage, leaves your board, merges or closes, it's away; so it is once
it leaves your lists, as a review you chose once its author completes it, as the reviewing list has only active pull
requests and Done only yours, or once you're taken off it: the lists Azure DevOps has read of its organization since
BriefBar started, as the account signed in now (`PRStore.listedOrganizations`), don't have it. Once it's been away for
half an hour (`UpNextPicks.awayFor`), BriefBar forgets it as it works stages out again, back by then or not,
as when the Mac wakes (`UpNextPicks.moved`); back sooner, it's still yours. Half an hour is long enough for what BriefBar
reads to catch up: as Pull Request Order turns on, which pull requests the Copilot app's sessions are on can come after
Azure DevOps' lists, so for a moment a pull request a session asks you about reads as waiting on a teammate; and while
Azure DevOps throttles BriefBar, a failed build shows only once it lets BriefBar read the pull request's details again. When it
went away is kept in memory only, while Pull Request Order is on, as what the sources tell is: once it's on again,
BriefBar starts again, or another account signs in, each choice has its half hour again, so time away while BriefBar is
closed, or while Pull Request Order is off, doesn't count, nor does how another account saw it. One whose source can't
tell where it is now, as before Azure DevOps has read its
organization's lists since BriefBar started, while the latest refresh read nothing, as offline, or while it's off, is
neither away nor back, and waits; an organization whose lists can't be read again keeps what they had. So does one
BriefBar reads by its link, sent to you in a chat or watched, as its organization's lists don't have one you're not on,
while BriefBar doesn't list it and Azure DevOps hasn't said it's closed or gone, as before its link's turn, or after a
read that failed, tried again an hour later (`PRStore.unreadLinks`). While a session writes it, Fix next's waits
too, and comes first again once it needs you. Undo of a stage you changed chooses its pull request
again where you'd chosen it, gone by then or not, but not for a slot you've decided for since, choosing another or with
Let BriefBar Choose, whatever became of that (`StageChange.picked`). **Let BriefBar Choose**, in the slot's menu, forgets
it at once, whether the slot shows it then or waits for it to come back; so does unchecking Make Next on its card while
the slot shows it. There's no Undo line, as for Focus. It's kept in the preferences with the Azure DevOps account you
chose it with, as the stages you set are (`UpNextPicks.Kept`, `order.upNextPicks`): each slot's name, its pull request's
reference, and when a list last had it, noted once a day; what BriefBar can't read there, as a slot Up Next no longer
has, such as an earlier build's Approved next, or what builds from main saved before, each slot's reference alone, goes
as Pull Request Order reads it, the rest saved again (`UpNextPicks.Kept.tidy`). What one account chose applies only
while it's
signed in, and waits, unused, while another is; one no list has had for 30 days goes, with any account, such as once its
organization isn't watched, or its account doesn't sign in again, but, as for a stage you set, only once Azure DevOps
has listed what it shows since Pull Request Order turned on. One of a pull request listed only because
someone sent it in a chat stays in memory while BriefBar runs, Pull Request Order off or on, as your changes to its
mission do, until BriefBar lists it otherwise, and goes when another account signs in; so does one chosen before BriefBar
knew the account, until it does, when it's kept with the account, over what the account chose for that slot before. Each
of those comes first, as you chose it since. One the account chose before goes to memory too once that account's own
lists have it only from a chat, as a stage you set does, but not because another account's did.
**Forget Stages…** forgets them all, with every account, and turning Azure DevOps off forgets its own. `needs_me` reads
those kept in the preferences for the account its lists read with, and lists each first in its stage, as the Board does.

**Reviews.** With Lanes: Missions, on both pages, someone else's pull requests in none of your missions, those you
review or someone sent you, have a lane of their own, first, **Reviews** (`BoardLane.Kind.reviews`,
`PullRequestBoard.make`); yours in none are last, in Not in a mission's, and someone else's in one of your missions
stays in that mission's lane, its card saying whose it is. While none of its cards needs you
(`BoardLane.isQuietReviews`, `BoardCard.needsYou`), as when they wait for their authors' changes, you approved them or
they merged, it folds to a line that counts them, those in progress by author, then the rest by stage, in the columns'
order, "2 waiting for Sam · 1 approved" (`BoardText.reviewsFolded`), with no check mark, as nothing there is finished.
It opens by itself once one needs you, as when someone sends it to you or its author pushes after your vote, and, as any
lane, doesn't fold while My Work's search shows only what matches. Opened by you, or by Show Them for a card there that
names your work, it stays open until you fold it or the board goes, needing you or not. The Pull Requests page's Map,
which has a band for each mission, has one for it too, first (`ReviewsBand`): its cards' nodes in the order of the
Board's columns, with no lines, as no order of yours holds them, and no fold; the line under the Map doesn't count them
among those it doesn't draw (`OrderMap.undrawn(_:in:reviews:)`). My Work's Map has its band as it has every lane's
(below).

A pull request in two missions has a card in each lane, and counts once. On the Board (`OrderBoardView`), a card drags
with SwiftUI's `draggable`, carrying its reference and a token made for that drag alone (`BoardDrag`), so a column takes
only a card dragged from its own board, never text from another app that names a pull request. A drop, and the columns
that light up as you drag, act on the card as the board has it then, looked up again (`BoardMoves`), not as it was when
the drag started. A click, or Tab, gives a card the keyboard's focus as a text field takes it, whatever the Mac's
keyboard navigation, and it keeps it as it moves: drawn anew in its new column, it takes the focus back, however long
the board takes to draw it, up to ten seconds, unless you went to another card, or a field you type in, by then; each
move that takes it to another column owes it that, so that a key that comes just as the last move's wait ends doesn't
lose it (`OwedFocus`), and one that leaves it in its column, as one that still waits, owes it nothing. As its old place
goes, SwiftUI lets go of the focus and AppKit gives it to the next card by itself, in one change or in two, by way of
none: a card that goes then tells the Board (`MovingFocus`), which counts the next card that gets the focus from none,
while you were last on the moved one, or on none since it let go of it, as that, a click saying where you were first,
and the moved card takes the focus back from it. ⌘→ and
⌘← move it to the next or previous stage you can set, and from Waits, ⌘← to Can merge. Return or Space shows its
details, as a click does. Where the details cover the Board (`DetailsSplit`),
it's disabled, and none of its cards can have the focus: a key monitor of its window (`BoardKeys`) takes ⌘→ and ⌘← for
the card of the pull request whose own details show, in the lane you clicked it in, else in that of the mission whose
order holds it, as for details shown from Up Next, but not from a text field you type in, nor while a page is over
them, such as a linked pull request's, whose card isn't that one, or a file's, which doesn't show its stage
(`PullRequestDetailsStore.shownOnTop`). That card has the focus once they close. A move it can't make, the details say
why under its stage track (`StageRefusalLine`), as the line under its lane can't be seen; each goes once its stage
changes, from anywhere, though not for a new name, from Rename… or Apple Intelligence, of a mission its stage's words
name (`StageReading.readTheSame`), and the details' once the Board shows again. A change it makes to a mission says its
Undo is beside it, in the details' order line. Like the monitor, a card takes ⌘ alone: ⇧⌘→ is another shortcut.
`BoardRules` decides what a move does: In progress, Your review and Teammate's review are set as you set them
from a stage's menu; someone else's pull request can't go to Teammate's review, there, in its menus or in VoiceOver's
actions, as it asks its own reviewers, and Finished My Review takes it off your board instead; Approved, Can merge, Waits
and Merged come only from what BriefBar sees, so a card goes there only from Waits onto Can merge, which is Set as Next to Merge
in its lane's mission, only where that mission's order holds it, as its stage says (`StageOrder.holders(of:in:)`): in
another's lane, set as next there, it would still wait, so the lane says where it waits, "It waits in ‘Payments’: set
it as next there"; with Lanes: None, a card that waits is the mission's that holds it, and keeps its place among those
of the mission you focus on, where it's in that one too. Where two missions' orders hold it, it's set as next in the
lane's, and still waits in the other's, which its lane says, without a no-entry sign, as VoiceOver does: "It still
waits for !4102 in ‘Payments’: its Mission ▸ Merge After there takes that away" (`BoardText.stillWaits`), but not where
BriefBar refused the change, as with 500 changes kept. Only one mission has a pull request as next, so set as next in
the other, it would wait in the first again, back and forth, and with Lanes: None for ever, as its one card is the other's
then: the Board doesn't, in either lane, and says "It's next to merge in ‘Checkout’ and still waits for !4102 in
‘Payments’: …" (`BoardRules.move`), where the order it's next in would hold it again; it names the lane's mission
where it waits in that one. BriefBar works that out for each other mission that holds it, from the missions as they'd
be, made as they are now with your next there instead (`OrderBoard.nextsHeldAgain`): the first's lines that your next
there set aside come back, that mission's next can set one of them aside, and what you moved out of the first, or put
after it with Merge After, holds it there no more. So with three, it's set as next in a third whose next sets aside
the first's line, though the second's wouldn't; in a lane whose mission doesn't hold it, as the one it's next in
doesn't, the Board says it still waits. Its Mission menu's Set as Next to Merge
still moves it. None is set as next while
stacked on a pull request BriefBar hasn't seen merge, or still targeting the branch of one that merged
(`OrderMission.whyNotNext`, which Set as Next to Merge uses too). Undo stays on the Board when a change takes a card
off it: in its mission's lane, which has Undo for all its pull requests, as List's card does, and shows while that says
what you changed though none of its cards is left to show, or in a lane kept for it, Reviews, first, for someone else's,
else that of those in no mission (`PullRequestBoard.lanes(keepingUndoOf:missions:)`, `undoLane(of:)`, `shownLanes`),
and with Lanes: None in the one lane,
kept for it once no card is left in it. A row's order capsule, clicked in another sort, shows its mission's lane on
the Board, as it shows the mission in List and on the Map; with Lanes: None, which has no lane for it, the Board shows
a lane for each mission again, remembered (`PullRequestOrder.reveal(_:kinds:)`). The page scrolls the lane, the first
too, just under the column titles, which stay at the page's top over the cards while it shows the board: offset as it
scrolls (`PinnedTitles`), not a lazy stack's pinned header, which loses the lanes' places when the page narrows while
scrolled down the board, as when the details open beside it.

A column folds to a strip as you click its title, and opens as you click the strip (`BoardFolding`). What you chose is
kept by column (`BoardFolds`), To start, a stage or Completed, folded or open; a click that does what BriefBar would do
by itself then forgets your choice rather than keep it, as **Let BriefBar Decide** does. Otherwise a column with no
cards folds, and where the open columns don't fit the page (`BoardWidths`: an open column at least 172 points, a strip
18, 10 between open columns and 3 beside a strip, each grown with Text Size in Windows, a strip to 22 at 150%), BriefBar
folds, until they fit: Completed, Merged, Waits and To start, whatever they hold; then those where you wait, the one
that needs least from you first (`BoardFolding.thenWhereYouWait`), Can merge, In progress, Teammate's review and
Approved, one step from done, last, then any other from the left; never one where it's your move
(`PullRequestBoard.hasYourMove`: a card in Your review; one in Can merge that's ready and doesn't complete by itself;
one in In progress that's your draft or one of yours that you set there, while no session writes it or asks you about
it, which its flags say; or a work item you started, with no pull request or Copilot task, `BoardTask.isYourMove`), nor
one you chose.
What still doesn't fit scrolls, and open columns share the room the strips leave. So the 664 points the Board has in a
946-point window take three open columns and the rest as strips, with My Work's + Sprint Tasks too, whose nine columns
take 3 × 172 + 6 × 18 + 2 × 10 + 6 × 3 = 662. A strip's count is in a pill bordered in its column's color where one of
its cards needs you (`BoardCard.needsYou`: a review waiting on you, one you can complete, or what Fix next ranks,
`fixRank`, a problem or one of yours that needs a reviewer, but none in Merged), which only marks it, and the strip
wears its column's mark, To start's dashed ring,
Approved's seal, Completed's checkmark or a dot: a shape as well as a color. With
every column folded, the strips' names, whole, set a lane's height. Some columns open for the moment, unsaved: one a
card you drag has hovered for 0.6 seconds, where it can go, until the drag ends, as Finder's spring-loaded folders do, a
column of a lane being one drop destination, folded or open, so that the one under the card stays as it springs open;
the one ⌘→ or ⌘← moved a card to, the details' keys too while they cover the board, or Return or Space opened from a
lane's strip, while a card in it has the keyboard's focus, until a card in another column has it, or none has for half
a second while the board can take it and owes it to no card; and one Up Next's **2 more ›**, or My Work's **Show Them**, shows where it would be
folded otherwise, or before the board knows its width, until you fold it or the board goes. A lane's strip with cards
takes the keyboard's focus as a card does, whatever the Mac's keyboard navigation (`focusable(interactions: .edit)`),
in the same Tab order, its ring drawn inside it, and owes it to its first card in the lane as its column opens, on
Return, Space, a click or VoiceOver's action. A click that folds or opens a column while another is open for the moment
is kept, unless BriefBar would do the same once that moment ends. A drop leaves each column as it folds once the drag's
springs end: one that stays folded, with the card in it, as one you folded, counts it in its strip, and its title
flashes (`PullRequestBoard.foldsOnceMoved`: the board before the drop with each of its pull requests at its stage
once moved, so the column the card left no longer counts it, Set as Next to Merge's wait for the one you set counts,
and a session at work on it leaves it not your move there). Folding changes no stage, count or Up Next slot. The
Board, its lanes, the columns you folded, opened, joined or hid, and whether Up Next is folded are kept as choices only:
`order.view`, which GitHub's page reads as List where it's the Board, without saving that, `order.boardLanes`,
`order.boardColumns`, `order.boardJoins`, `order.boardHidden` and `order.upNextFolded`.

You lay the columns out from their titles, without Settings, the same on both pages (`BoardLayout`): neighbors joined
into one column, and Merged and Completed hidden. It only maps the Board's columns (`BoardColumn`) to those it shows
(`ShownColumn`), so it can't disagree with the stages: a joined column's cards keep their own stage and color, a drop or
a key still sets one stage, and Up Next, counts, notifications and what agents are told don't change. The flow's order
is fixed: a column joins only the one beside it, kept as the gap between them (`order.boardJoins`, such as
`yourReview+teammateReview`), and joins side by side make one column, which never spans a hidden one. Only Merged and
Completed hide (`order.boardHidden`): what's merged but not out yet, as a pull request whose task is still open, and
what's done, none of which needs you (`BoardCard.needsYou`), so nothing that needs you leaves the Board; hidden while
joined, they come back as Done. A mission's or a story's lane shows only while it has a card in a column the Board
shows, folded or not (`PullRequestBoard.shownLanes`): a finished one, all merged or completed, leaves it once you hide
those, and one with none of its pull requests on your board, such as teammates' you finished reviewing or those abandoned,
whatever you hide, as List and the Map still show every mission, and the Sprint page every story. Those it keeps show
whatever they hold: the one a row's capsule asks for, where your move or the card you're on is (`keptInSight`), and the
one that says why a card couldn't move. The line under the Board counts the lanes it leaves out after the pull requests,
"3 more in your lists, and 1 mission with no cards to show, aren't on the board" (`BoardText.notOnBoard`), its tooltip
saying why, and offers Show By Status only for those pull requests; where every card is in the columns you hid, it says
so in the lanes' place (`BoardText.allInHiddenColumns`), as their tab still shows them. A joined column is named for
what it holds (`ShownColumn.title`): In review, Ready,
Done, Teammate's review for it with Approved, whose cards wear Approved's seal there, or else the names of what you
joined, the longest that has a name first, from the left: "Approved + Can merge", "In progress + In review". It folds as
one column: one open column's room in `BoardWidths`, so joining saves a column's; first whatever it holds only where
each of its columns would; otherwise as late as the latest of them in that order, so In review only after every other,
as Your review; and never while any of them holds your move. Your fold or open of it is kept by its key,
`canMerge+waits` in `order.boardColumns`, for each column the joins make on either page, whichever of Merged and
Completed you hide (`BoardLayout.joined`), until you split it; a column's own stays through joins. The tab of hidden
columns, at the end of the titles, counts the cards they hold, as every number in that row counts cards, and takes a
strip's room (`BoardWidths.reserved`), so three columns still open at 946 points. Tab reaches it, as it does a strip,
whatever the Mac's keyboard navigation, as nothing else leads the keyboard to what it hides; Return or Space there shows
them all, as SwiftUI can't open its menu from a key. A joined column that a card you drag hovers for 0.6 seconds springs
open into its columns until the drag ends, as a strip does, where one of them takes the card, though the card is in
another, so that it goes from Waits to Can merge in Ready as between any two; those that take it open, with the one it's
in. Dropped on it before, the card stays where one of them holds it already, or goes to the only one that takes it, and
where more than one would, the column says to hold it there until it opens. ⌘→ and ⌘← move a card a stage at a time,
within a joined column too, which stays open while a card in any of its columns has the keyboard. Show Them shows the
hidden column that holds its card, Done where you hid that, for the moment: until you hide it again or the board goes.
Simple Columns joins Your review, Teammate's review and Approved; Can merge and Waits; and Merged and Completed. It and
Reset Columns forget your folds too, as Let BriefBar Decide would for each.

**A task's work in several repositories.** With Show Links on, a task with no parent is a story itself
(`WorkItemStories.story`), as a bug or a story is, so two or more of its pull requests are its mission, a lane of their
own, as one changed in several repositories has a pull request in each. That's only where its parent is read with it,
as the sprint, your work outside it and Show Links' reads of linked work items have it; a pull request whose work
items aren't all read yet is for no story until they are (`WorkLinks.pendingWorkItems`); and a task Show Links read
before stories were wanted, without its parent, whose read with it fails since, gives none until a read gets it
(`WorkLinks.partlyRead`): a task whose parent isn't known is never taken for one with none. A mission's header names each repository its pull requests are in, the one
with the most of them first, "payments-api and shop-web" (`OrderText.places`), rather than the one most are in; and
where a lane has pull requests of more than one repository, its cards name theirs, after why they're there
(`PullRequestBoard.namingRepositories`), as rows do, while a lane's in one say nothing of it, its header naming it. A
card shows its links' capsules beside its stage, as its row does (`PullRequestLinks`): with Show Links on, its sessions,
in the color of the one that needs you most, and work items it doesn't name; not the task Copilot is doing on it, whose
own line shows it. An empty one takes no room on the line, so a card without links is as tall as it was. VoiceOver, which
hears a card as one, hears its links in its details, as their tooltips say them (`LinkCapsules.spoken`), the task's
session too, as it doesn't hear that task's line.

#### My Work

**My Work Page (preview)**, off by default (`order.myWorkPage`), takes Up Next and the Board from Azure DevOps' Pull
Requests page while Pull Request Order is on too (`PullRequestOrder.showsMyWork`). My Work isn't a section, which would
be in the menu bar, the widgets and Settings › Windows too: it's a companion page of Azure DevOps' Pull Requests
section (`AzureDevOpsSource.companionPages`), so it's in each window that has that page, right before it, and goes as
the setting does, the window going to Pull Requests if it showed My Work. Its segment counts nothing, so nothing counts
twice. `AppModel.section(ofPage:)` takes it to its section, for `openWindow` and `hasPage`. Pull Requests then offers
List and Map (`PullRequestOrder.views(for:)`), showing List where you chose the Board without saving that, as GitHub's
page does, and no Up Next. On My Work, **2 more ›** scrolls the Board to its column, opened for the moment where it's
folded, the Board's **Show By Status**
opens Pull Requests by status, and a pull request's mission in its details shows its lane
(`PullRequestOrder.revealOnBoard`); a row's capsule on Pull Requests shows its mission in List or on the Map, and changes
no lanes.

**Show** (`ado.myWorkShows`), on a row of its own under the header, where its three choices keep their words and the
title and subtitle their room in a narrow window, offers Pull Requests, the Board as it was, **+ Sprint Tasks**, your
sprint work on it too, and **+ All My Tasks**, your work outside the sprint as well. Your sprint work is
`SprintBoard.myWork`, your tasks and your stories and bugs without tasks that aren't done, then `SprintBoard.myDone`,
those that are. Your work outside the sprint (`OutsideWork`) is your open tasks and bugs in the sprint's team's project
that its board doesn't have: in older sprints, later ones, iterations outside the team's sprints, or none. Azure DevOps'
Assigned to me query lists what's assigned to you there, up to 500, by ID only; `OutsideWork.yours` keeps those of the
team's task types, such as Task, and bugs, not resolved, done or removed, as their states' categories say, leaves out a
bug that's the parent of a task of yours, as the sprint leaves out a story with tasks, and orders them by iteration, the
latest name first and those in none last. `MyWorkFacts.work` takes, for each, its story (for one outside the sprint, its
parent for a task, itself for a bug), how far along it is, the pull requests [Show Links](#links) links it to, and
whether a task you sent to Copilot works on it now. A linked pull request is what your lists have of it, else what Show
Links read of it (`WorkLinksStore.linkedPullRequest`): open, someone else's by their first name; merged; abandoned; or,
unread or gone, can't be read. One on GitHub, linked in BriefBar, counts as open, as nothing more of it is read; Azure
DevOps' links from a work item to a GitHub pull request aren't read (`ArtifactLink.pullRequest` takes only Azure DevOps'
own), so that work stays in To start. Work items and pull requests go together only through those links, never by their
states: with Show Links off, + Sprint Tasks and + All My Tasks show none of your work, and offer to turn it on.

`PullRequestBoard.withWork` puts that on the board, which is only how it shows: no stage, pull request's Up Next slot,
group, count or agent's answer changes, though Up Next gains Start next (below). A work item with a pull request on the board has no card of its own: that pull request's card
names it, resolved and done too (`workOfPullRequests`), and where it is for one outside the sprint, "Task 5181
(Sprint 41)" (`MyWorkText.mention`), with the board's other pull requests for it, by their numbers, "Task 5152 with
!4116" (`PullRequestBoard.pullRequests(for:besides:)`), as a task changed in two repositories has. One without, a `BoardTask`, goes in **Completed**, a column after Merged (`BoardColumn.completed`), once it's done, whatever its pull requests are, saying its state and what its pull
request is, "Closed · !4120 merged"; else, with a pull request that isn't on the board, the first of an open one, one that
merged, one that can't be read, saying what it is: in Merged for one that merged, "!4120 merged · task still open", or
"Resolved · !4120 merged" for one resolved, and in In progress for the rest, such as "Sam's !4120"; and its others after
it, but those abandoned, two at most, then how many more, "Sam's !4120 · !4122 merged · 1 more"
(`BoardTask.otherPullRequests`); else in In progress
with a Copilot task; in Merged once it's resolved, "Resolved"; in **To start**, a column before In progress
(`BoardColumn.toStart`), while it hasn't started; else in In progress, after its pull requests, "Active · no pull request
yet". An abandoned pull request counts as none, its card saying so. Removed work items aren't in the sprint's board, so
they have no card. Its card goes in its story's mission's lane; else, for a story in the sprint, in a lane of the story's
own (`BoardLane.Kind.story`), after the missions'; else in that of those in no mission; with Lanes: None, in the one lane.
Your work outside the sprint comes after the sprint's in each column, even with no sprint going on, and its card says
where it is (`OutsideWork.place`): its iteration's name, such as "Sprint 38", or "No sprint" at the project's root; one
in the sprint's own iteration that its board doesn't have, under another team's area, says nothing. A task of yours
outside the sprint goes in its story's lane, as the sprint's do; a story or bug of yours in the sprint with no tasks
there, a card of its own with + Sprint Tasks, is then no card, as on the Sprint page a story with tasks isn't: they're
its work (`MyWorkFacts.work(sprint:outside:)`).

A merged pull request's card is in Merged while it isn't out, or a work item of yours it names isn't done; then in
Completed (`PullRequestBoard.completed`, and each lane's `completed`), its stage still Merged. Out comes from what
BriefBar already reads of the [pipelines after your merges](#pipelines-after-your-merges): it isn't while BriefBar still
follows them, for half an hour after the merge until a run starts, while one runs or waits, and a little while after the
last one finished, as more may start (`MergeChain.isFollowing`), nor once one failed; it is once they passed, or one was
canceled, as Done counts them finished, and whenever BriefBar follows none, with Follow Pipelines After You Merge off
(`MyWorkFacts.isOut`). One with no work of yours goes the same way. Its card in Merged says what keeps it there, after
"Merged": "Production waits for approval", "1 pipeline running", "No pipeline has started yet", "Its pipelines finished
· more may start", then "Task 5112 still open"; one that failed after its merge has its ✕ mark (`MyWorkFacts.held`).
Completed keeps your sprint's done work for as long as the sprint is the one shown: on a card of its own, or on a pull
request's that's out, which stays while Done lists it, as Merged's do; once it leaves the list, the work items it named
have cards of their own there. Done work that a pull request in another column names, such as one held in Merged, is on
that card. Completed counts its cards, as every column does: a pull request's once, whatever work items it names; where
the Board is too narrow, it folds first (`BoardFolding.foldsFirst`). A pull request's card in Completed tells VoiceOver
so before its stage, Merged. A story's lane whose work is all resolved or done, in Merged and Completed
(`BoardLane.isFinishedStory`), folds to its header, as a finished mission's does, until you open it: its header doesn't
say its pull requests aren't on your board yet, and the line under it says what it holds, "1 merged · 2 completed"
(`finishedWork`). A finished mission's lane folds while none of its cards is work of yours still to do
(`BoardLane.hasWorkToDo`): in To start or In progress, not resolved yet, or named by a pull request's card; the Reviews
lane, while nothing in it needs you (above). The line a lane folds to takes the keyboard's focus as a card does,
whatever the Mac's keyboard navigation, so that Tab reaches what it hides, and Return, Space or a click folds the lane
or shows it. The columns, their widths and their counts come
from one list (`PullRequestBoard.columns`, `count(of:)`). A work item's card can take the keyboard's focus as a pull
request's does, and Return or Space shows its details beside the Board. Moved to another column of its lane, by a drag,
⌘→ or ⌘←, it puts its work item in that column's state, with Make Changes in Azure DevOps on ([Changing a work item's
state](#changing-a-work-items-state)); where it can't, and a pull request's card dropped on To start or Completed, it's
refused, saying why (`BoardTask.move(to:sameLane:states:)`, `BoardText.workStays`, `toStartTakesNoPullRequest`,
`completedTakesNoPullRequest`).

With + Sprint Tasks or + All My Tasks, a line under the header counts your work outside the sprint's iteration, by type,
"5 tasks and 1 bug of yours aren't in Sprint 42" (`MyWorkText.outside`), so that one left in an older sprint is noticed,
with + Sprint Tasks offering **Show Them**, + All My Tasks, with the Board at the first card of that work
(`MyWorkFacts.card`, of `OutsideWork.notInSprint`): its own, lanes from the top, columns from the left, else a pull request's that names one. Its
column opens for the moment where it's folded, and its title flashes; the page scrolls to its lane, as to a mission's; and
the card takes the keyboard's focus, for VoiceOver to read it (`PullRequestOrder.revealedCard`); or says "All your open
tasks and bugs are in Sprint 42";
"Looking for…" until the first read, and why when one fails, keeping what was read before. It shows under the sprint's
problem too, as the Sprint page shows the cards read before under it. With no sprint going on, it says how many are open
instead, such as "5 tasks and 1 bug of yours are open", for a team you chose on the Sprint page: without a sprint today,
BriefBar finds no team for you to read them in.

**Search** (`BoardSearch`), at the end of Show's row, shows only the Board's cards that match what you type
(`PullRequestBoard.matching`), with the pull requests' cards related to them, in the lanes that hold one, each column,
Completed and the hidden columns' tab counting what shows, and a pull request's card in two missions' lanes in each it
matches in; Up Next, Start next and the line of what isn't on the board stay as they are, though that line counts no
lanes then, and nothing is read for it.
Each word has to be, in any case and with any accents, in one of a card's names (`MyWorkFacts.searched`): a pull
request's number with its kind, "PR !4102", its title, its repository and its source branch, as your lists or Show Links
read it, the work items of yours its card names and any other Show Links links it to, even with Show: Pull Requests, by
type and ID, "Task 5112", and title, as the sprint, your work outside it or Show Links read them
(`WorkLinksStore.linkedWorkItem`), the names of the Copilot sessions Show Links links it to, as their capsules name them
(`LinkedItem.label`), and its mission's name with the story it's for; a work item's type, ID and title, the pull requests
its card names, "PR !4120", with their titles and repositories, as your lists or Show Links read them, a teammate's too
(`linkedPullRequest`), a GitHub one's from its link, the names of the sessions linked to it, or to those pull requests,
and its story's type, ID and title, with that story's mission's name. So a mission's name or a story's ID finds its
cards, with Lanes: None too, a repository's name its pull requests' cards, and a session's name the cards it works on. A
! or # before a word doesn't count, and a link to a pull request, a work item or a Copilot session, `ghapp://sessions/`
or a session's ID alone (`ItemRef.from(link:)`), matches only the card that is it, names it, or that the session is
linked to, named or not. A pull request's card that matches in no lane but is for a work item that one that matches is
for, by the work items Show Links links each to, is related (`PullRequestBoard.related`), as a task's pull request in
another repository is: it shows in each of its lanes, at half opacity, VoiceOver hearing first that it's related
(`BoardText.related`), as its tooltip says, and its column counts it and opens for it as for a match; the field counts the
matches (`cardCount`), and the related cards after them, "1 card · 1 related" (`BoardText.matchCount`). A work item's own
card is never related: one that has a card has no pull request on the board. While it lasts, no lane folds, and a story's
lane reads finished only where all its work is, shown or not (`BoardLane.hidesWorkToDo`). BriefBar folds every column by
what shows, as if you'd chosen none: one with a card opens, as the room allows, one without folds; a column you hid shows
where it holds one; and a fold or an open you make meanwhile is kept only until the search is cleared, as is a column Up
Next's **2 more ›** or Return opens or shows for the moment meanwhile, when the board is as you left it (Hide still hides
for good, and hides one the search showed until then; Simple Columns and Reset Columns forget those folds too, and offer to
while those are all they'd change). A move in your order swaps places only with the cards that show, those hidden keeping
theirs (`BoardLane.wholeOrder`), and a drop's flash counts only what shows (`foldsOnceMoved`). ⌘F gives the field the
keyboard; Escape clears it, then leaves it; Return takes the keyboard to the first card that matches, past those related
(`PullRequestBoard.firstCard`), as Show Them does, which clears the search. What you typed is the window's own while it
shows My Work, never in the preferences.

**Your order** (`LaneOrders`), on My Work only, puts the cards in each lane's To start and In progress, the work you do
yourself, in the order you put them in (`BoardColumn.takesYourOrder`): a drag within the column, with a line where it
would go (`Dropping.reorder`), in an open column with another card in it, as a strip shows no cards to go between; ⌘↑
and ⌘↓ on a card that has the keyboard's focus, which beep at either end, and after which the page scrolls only as far
as it takes to show the card where it moved out of sight, just under the column titles (`FollowAnchor`); and Move Up,
Move Down, Move to Top and Reset Order, under a Your Order header in its menu, Reset Order apart, and in VoiceOver's
actions, which then say where it is, "2 of 5 in To start" (`BoardText.place`). A menu doesn't scroll the page, which
stays where you are as you move one card after another to the top. A pull request's card there moves too, its stage
staying. Each lane's order has a key (`LaneOrderKey`): a story's, for the story's own lane and the lane of a mission for
that story, so that its work keeps your order once its first pull request makes it a mission; a mission's; the Reviews
lane's; that of the lane of what's in no mission; and Lanes: None's. `PullRequestBoard.inYourOrder` gives each lane its
key and order, and
`BoardLane.items(in:)` puts a column's cards in it, those it doesn't have after them, in the Board's order; the Board
works out each card's place from that once a column. A lane has no order until you move a card there: that move puts all
its cards in To start and In progress in your order as they show, In progress's first, and work that comes later goes to
the bottom of its column. A move only swaps places among its column's cards in the lane's list (`LaneOrders.moving`), so
that the other column's cards, and those Show doesn't show now, keep theirs, and a task keeps its place as it starts;
cards that merged or completed leave it. The pull request you chose for Fix next, and Start next's work item, keep their
places where your order has them, rather than coming first; where it doesn't, they come first of the rest. The order is
kept in the preferences (`order.laneOrders`), by reference, never a title, for the 50 lanes you changed last
(`LaneOrders.mostLanes`), each with the cards it shows, however many, and as many of the rest as fit in 200
(`mostCards`), those you'd do last going first: not for each account, as a reference names its organization. Reset Order
takes a lane's away, at once, back to the Board's order, the backlog's for work items and BriefBar's for pull requests;
Forget All Orders… forgets them all (`PullRequestOrder.forgetAll`), which it counts as something it keeps
(`keepsAnything`), and so does turning Azure DevOps off (`PullRequestOrder.forget`). Nothing goes to Azure DevOps, whose
backlog keeps its order, and no stage, slot, count or agent's answer changes; only Start next follows it (below). The
Pull Requests page's Board keeps the Board's order.

**Start next** (`StartNext`), with + Sprint Tasks or + All My Tasks, is Up Next's last slot on My Work, after the pull
requests' (`UpNextView`'s `startNext`), as starting comes after what needs you to finish: what's in To start, in the
order `withWork` is given your work, the sprint's first, in `SprintBoard.myWork`'s backlog order, then, with + All My
Tasks, yours outside it, in `OutsideWork.yours`' order, so that it offers your older work once none of the sprint's is
left to start; but yours in a sprint after the current one, by its name (`OutsideWork.isLater`,
`SprintWork.laterSprint`), as one you moved to the next, goes last, the nearest sprint's first, by the number in its
name, where that order would offer the latest first; the Board's lanes keep it. In a lane in your order, its work comes
in your order instead, in the places the lane's work holds (`PullRequestBoard.inLanesOrder`), so that between lanes,
that order still decides. Work swaps places only with the lane's other work of its part: the sprint's, yours outside it
(`SprintWork.isOutside`), or a later sprint's. So, wherever you put them, the sprint's still comes first and a later
sprint's last, the nearest first, and each part keeps the backlog's order between lanes. It isn't an `UpNextSlot`:
`UpNextPicks`, `needs_me` and agents keep to pull requests. Its mark is To start's dashed ring, in To start's gray, as
To start's column title has it; its lines are the work item's type, number and title, its card's why, with where it is
for one outside the sprint, "New · Sprint 41", and its lane, as My Work words them (`StartNextContent`). Its ⌄, or Make
Next on a card in To start, in its menu or VoiceOver's actions, chooses another (`PullRequestOrder.startPick`), in
memory only: it's first in Start next, with ✎, and in its lane's To start, unless your order has it there, while it's in
To start, and waits otherwise; Let BriefBar Choose forgets it. The card it shows wears Next, ✎ Next where you chose it,
on a line of its own above the card's content, as a pull request's two badges are (`BoardTaskCardView.withNextLine`): in
the corner, it would cover a work item's number, which may be eight digits. A click shows its details; a right-click,
its card's menu; "2 more ›" shows the next one's card (`PullRequestOrder.revealedCard`), as Show Them does. Up Next
shows on My Work once your pull requests are read, with Start next even when you have none.

While a window shows My Work with + Sprint Tasks or + All My Tasks and Show Links on, the sprint is read as while its
Sprint page is on screen ([Your sprint and pipelines](#your-sprint-and-pipelines)); so, with Show Links, are the pull
requests linked to its work items, as Show Links reads them for the Sprint page. So is your work outside the sprint, with
each of the sprint's refreshes, after it (`SprintEngine.setReadsOutside`): the query in the team's project, then those it
lists that the sprint's board doesn't have, 200 a request, with the iteration each is in, all GETs, kept in memory only.
Only with + All My Tasks are the pull requests linked to them read too, with the sprint's
(`SprintStore.showsOutside`). Each window shows it as a viewer of its own (`myWork.window.<id>`), apart from the Sprint
page in the same window. Nothing else is read for it, but the team's sprints as you move a task to the next (below).

#### My Work's Map

**Board | Map**, in My Work's header (`MyWorkViewPicker`, `order.myWork.view`), shows the Board's cards as a graph of
what holds what instead (`WorkMap`, drawn by `WorkMapView`), from the same board, Show and search, but with a lane for each
mission whatever the Board's lanes: a node for each pull request's card, and, with + Sprint Tasks or + All My Tasks, for
each work item's own card, as the Board has them (`BoardItem`), and for each step, work with no pull request or work item
yet (`MapStep`, `WorkMapItem`), by ID (`MapNodeID`). **By Mission | All** (`MapGroupingPicker`, `order.map.grouping`)
puts them together. By Mission, a band for each of the Board's lanes, with its header, the Reviews lane's, first, a
mission's with its next steps, a story's, or Not in a mission's (`WorkMap.Band`), its cards and the steps added there,
and, dimmed and outlined dashed, naming their band, what those are joined to by a line in other bands, one step away, at
most 12, so that each band reads on its own; a step goes in the band it was added in, by its lane's key
(`LaneOrderKey`), Not in a mission's even while the Board has no such lane, else in the band of most of the nearest
cards it's joined to, the Board's first of those as near, but the Reviews band only where no other is as near, so that
one joined to yours goes with yours, else in Not in a mission (`WorkMap.Edges.nearest`). All, on one canvas
(`WorkMapCanvas`, laid out by a `Layout` of its own, in one sideways scroll): a graph for each set of cards and steps
that lines join, whatever their lanes, the set with the Board's first card first, under the names of the lanes they're
in (`WorkMap.Group`), their columns lined up (`WorkMap.columns`); then those no line joins, under Not connected, in a
grid of as many across as fit the page, at least one, what's still to do first. A drag from any node onto another draws
a line, across graphs too.

The lines come from the missions' orders, every mission's, and from what you and sessions said on the Map
(`WorkMap.Edges`): yours, `order.map.edits`, which only the app writes, and sessions', `order.map.told`, which only
`--mcp` writes (`tell_dependencies`), each a line added or taken away, or a step's name, whether it's done, and that it's
deleted, with when and by whom (`MapEdits`); the latest of each wins, wherever it was said (`MapEdits.merged`). A line
taken away hides one an order draws, on the Map only; what's said of a work item with no card of its own is said of the
cards of its pull requests: those whose cards name it and, whatever Show shows, those Show Links links it to
(`MyWorkContent.linkedWork`). Into each node, a line comes from the nearest of what it waits for that the graph shows,
right before it or through what it doesn't show, hidden, not on the board or, By Mission, beyond what's dimmed, but never
through what's done, on the whole board even while a search leaves it out (`WorkMap.done(on:)`), which holds nothing
back, nor does what's before it; not from one that another of them waits for, which says it already, other than through
this one, but where the two are in a loop of lines, or that other is in one with this one, and never because of one
that's done (`WorkMap.Edges.lines`, `ancestors`). Solid where it's stacked on its branch or in a GitHub stack, or you or
a session said it, dashed where an order says so, dotted through what isn't shown (`WorkMapLine.Style`), which its node's
tooltip and VoiceOver name, "API tests waits for !4101, through !4102, which you hid" (`OrderText.through`). Columns are
Done, what merged or closed, work that's resolved or done, and steps done (`WorkMapItem.isDone`), then the waves of
what's left: each comes a wave after the last of what's still open that comes into it, and one that waits right before it
for something open the graph doesn't show at least one wave on (`WorkMap.Edges.waits`); the nodes of a loop of lines,
where none can go first, share a wave, as far on as what came into any of them (`WorkMapGraph.loops`), and what comes
after the loop comes after that. A line that skips columns keeps a row of each to itself, as a layered drawing's long
edges do, so that no node sits on it; in each column, the nodes lines join come first, ordered by where their neighbours
are, a few sweeps each way, each placed level with the middle of what comes into it where the nodes above let it, so that
a chain runs straight, then neighbours swapped while that crosses fewer lines, each swap weighing only the lines into and
out of the two, then each raised again toward the middle of what comes into it, as far as the nodes above it and boxes
let it, where a box or a swap left a row free above it, each column keeping its order (`WorkMapGraph.Layout`); those no
line joins go after them. Where a canvas's columns don't all fit across the page, as with a card's details beside the
Map or in a narrow window, its graphs fold (`WorkMapFold`): into as few tiers as that takes, one under the other, as
text wraps, each with as many columns as fit beside the room the lines that wrap round need, folded where the fewest
lines cross, and of those with the first tiers fullest; All's graphs fold alike, so that their columns still line up. A
tier takes only the rows its nodes and the lines through it take (`WorkMapGraph.rows(in:)`), with the titles of its
columns that have one over it; a line from a tier to the next goes on past the tier's end, down under it, back along the
gap and into the next tier's first column, each in a lane of its own, the one that leaves from highest outermost past
the end, lowest under the tier and innermost at the next's start, so that they don't cross (`WorkMapCanvas.Geometry`);
where one column fits but not the room beside it, the lanes squeeze closer to it, sideways. Only where not even one
column fits does a canvas scroll sideways. A graph of more than 60 of a band's own (`WorkMap.mostCards`) shows a line
offering the Board instead, and its steps, which the Board doesn't show, in a grid of their own, to change there.

A card's node is its card's: a click shows its details, its menu is its card's, with Waits For, Add Step After… and Hide
on Map, and VoiceOver hears it as the Board's card, with its actions; a step's circle marks it done, a double-click or
Return renames it, and its menu has Rename…, Mark Done and Delete Step. Waits For lists what it waits for, checked, to
take one away, then what it could wait for, its band's first, then Elsewhere, but what's done, hidden, or waits for it
already, which would close a loop (`WorkMap.wouldLoop`). A drag says what it would draw as it goes, and draws nothing
onto itself, onto what's done, or where it would close a loop or the line is there. A click on a line selects it, the
nearest within a few points of the click, as lines that wrap round together run closer than that
(`WorkMapCanvas.Geometry.line(at:within:)`), saying what it is in a card at its middle, no wider than the canvas
(`card(for:metrics:)`), with Take Away, or, for a dotted one, Show what you hid
that it goes through; Escape lets it go. Hovering a node lights up what comes before it and after it, directly or
through others (`WorkMapLines.related`), dimming the rest.
A pull request's node has its order's mark and its stage's color, as on the Pull Requests page's Map, with the work
items of yours it's for, "Task 5112"; a work item's starts with its state's symbol, as a task's line on the Sprint page
does, which, on your work's own card and on a work item's the Board has no card for alike, is that line's (`StateSymbol`,
`WorkMapContent.state`): with Make Changes in Azure DevOps on, a menu of the states it can be put in, as its card's menu's
State is, and, for one the Board has no card for, its right-click menu's, with Show Details and Open in Azure DevOps, and
VoiceOver's actions (`WorkMapContent.workItem`); then its type's symbol, but a task's,
and its ID, its state, but where it says it at a glance, below, and its title, in the color of its column: To start's
gray, outlined dashed, In progress's, Merged's once resolved, and green once done; a step's is gray and dashed until it's
done, then green, with ✨ where a session added it.

**At a Glance** (`MapGlances`, `order.map.hiddenGlances`, every kind until you uncheck it, at the top of the Map:
`WorkMapGlancesMenu`) has a node say under its title, in a compartment of its own set off by a hairline in its color
(`WorkMapGlanceLine`), what the page knows of it at a glance (`MapGlance`, `WorkMapContent.glances`): each a symbol and
a few words, only where it applies, in this order. A pull request's, from what the engine read of it, whoever's it is,
and nothing once it's completed or abandoned (`PRRecord.glances`): its merge conflicts; how many of its comment threads
are active or pending, "2 to resolve"; who wants changes, "Sam wants changes", "You rejected it", "2 want changes", or
else who approved it, "Priya approved", "2 approved", done once the reviewers it requires approved it, as its Approved
stage counts them (`PRRecord.isApproved`): not while a reviewer it requires, or a reviewer policy, still waits, which
its tooltip then names, "Approved by Priya Shah · Waiting on Sam", nor from policies read before its latest push or
vote, or that BriefBar can't read; its builds that failed or expired, or else its checks that failed, of those a policy
requires, in `PRReadiness`'s words, "Build failed", "2 builds expired"; and "Draft". Comments and builds only once its
details are read; on yours, comments a policy requires resolving, and changes someone wants, wait on you. A work item's,
from what it was read with (`WorkItem.glances(place:)`): its state, which its first line then leaves out; the hours left
on it while it isn't done, "3 h left", where BriefBar reads them: with the sprint, anyone's, as the Sprint page shows
them, and with your work outside it, but not for one only Show Links reads; and, for one of yours outside the sprint,
where it is, as its card says it (`OutsideWork.place`), "Sprint 41", "No sprint", which a teammate's doesn't say, as
BriefBar doesn't read where it is. Each is red where something's wrong, orange where it waits on you and green where
it's done (`ItemState`), gray otherwise, and its tooltip says all of it, as VoiceOver does before the node's other
words, but those that say the same: "Build failed: shop-web CI · Run unit tests: 2 tests failed". Their words show as
far as they fit, from the first: past them, a pull request's say only how many after their symbols, and what still
doesn't fit is cut short. On a canvas where any node says something at a glance, every row has room for it
(`WorkMapMetrics.glances`), so that its rows stay evenly apart: such a node is its title's 44 points and 22 more, at the
text size, and one that says nothing, as a step, only its title's, at the top of its row; lines come into each and leave
it level with its title's middle (`WorkMapMetrics.anchor`), so that a chain runs straight, as does the handle a drag
draws a line from. The menu offers a work item's kinds while the Map has your work, or a work item's node all the same,
as one you added with + Task (`WorkMapGlancesMenu.offersWork`). Nothing more is read for any of it.

Each of your changes is kept at once, with an Undo line at the top of the Map (`MapUndo`), which puts back the Map as it
was.

**✨ Ask Copilot**, in a band's header or over a graph of All, asks one of its missions' sessions, or a fork of it, while
Send Work to Copilot can send it a prompt, or copies the prompt for a new session (`WorkMapAskMenu`): what's there, each
pull request and work item with its title and link, each step by its ID, and what waits for what now, and, apart from
it, what's part of what, as Azure DevOps puts them under their parents, which BriefBar reads itself and the session is
to tell it nothing of (`WorkMapQuestion.partOf`), with what to do, work out what waits for what and the steps left, and
tell BriefBar with `tell_dependencies` (`WorkMapPrompt`). It goes as the
composer sends work (`CopilotTasksStore.deliver`), to the session's choice as its sessions read
(`sessionChoices(ids:)`), and the band says what became of it.

Hide on Map keeps a card or step off the Map (`MapHidden`, `PullRequestOrder.hideOnMap`), not off the Board, Up Next or
any count: in the preferences (`order.map.hidden`), by reference, never a title, the one you hid last first, up to 300
(`MapHidden.mostCards`), whether Pull Request Order is on or not, until you show it again from its band's, or All's,
"1 hidden", which lists them with Show and Show All in a list that scrolls (`WorkMapHiddenButton`), choose Forget All
Orders…, which counts them, and the steps and lines, as something it keeps (`keepsAnything`), or turn Azure DevOps off
(`PullRequestOrder.forget`), which forgets all the Map's steps and lines, yours and sessions', as the Map is its My
Work's; turning Copilot off forgets which session said what (`MapEdits.forget`). A step done, or deleted, two weeks before goes on its own, each side forgetting
its own, the app yours as its clock looks and `--mcp` sessions' as one tells it something; one shows only while the side
that added it keeps it, so that it never comes back from the other's (`MapEdits.prune`). At most 300 steps each side
added and 1,000 lines each, those changed longest ago going first; what a side said of the other's steps, such as that you
deleted one, stays until that side forgets the step, so that it doesn't come back either. **2 more ›** goes to the Board, at its column; a pull request's
mission in its details, and Show Them, scroll the Map to its band, the graph that has the card or All's grid, and a
search's Return gives its card's node the keyboard's focus. Nothing is read for the Map but what the next sections say,
and nothing goes to Azure DevOps but the dependencies you link or take away there.

**Done** (`MapDoneWork`, `order.map.hidesDone`, on until you uncheck it, at the top of the Map: `WorkMapDoneToggle`) shows
what's done in the Done column; off, the Map leaves it out (`WorkMap(showsDone:)`), cards, work items and steps alike
(`WorkMapItem.isDone`), as it does what you hid, but listed nowhere, and a band with nothing else goes; as what's done
holds nothing back, no line goes through it, dotted or not. It shows while the Map has something done, but what you
hid, or while it's off, which says how many it leaves out (`WorkMap.doneCount`). Off, a search's Return goes to the
first card the Map shows, past what's done (`PullRequestBoard.firstCard(skipping:)`), and + Task offers nothing that's
done, saying, for one by its ID, that Done would show it, where its Return adds nothing, not another whose ID has those
digits (`WorkMapTaskSearch.submit`).

**Others' work** (`MapOthersWork`, `order.map.others`, off until you check it, at the top of the Map:
`WorkMapOthersToggle`), with + Sprint Tasks or + All My Tasks, makes nodes of the work items the Board doesn't have
(`MapWorkItem`, `WorkMapItem.workItem`), faded and outlined dashed, each saying whose it is, "Task 5122 · Alex · Active",
as the page knows them (`WorkMap(work:)`): what the Map's own, still open, wait for, as the orders, Azure DevOps and what
you and sessions said have it, back through those that are open, the nearest first, then those that wait right after
the Map's own, open too, at most 30 (`WorkMap.others(waitingWith:edges:work:)`, `mostOthers`): a work item that's
resolved, done or removed holds nothing back, so it shows none, nor anything past it. Each goes in the band it's joined
to most nearly, as a step added nowhere does. Without it, a line through one is dotted, and what waits for one still
open goes a wave on, as for anything the graph doesn't show; one the page knows is done holds nothing back, whether it
shows or not. **+ Task**, in a band's header or above All (`WorkMapAddTaskButton`), and **Waits for a Task…**, in a
node's menu, which draws the line from what it adds too, add a work item to the Map whatever Others' work says
(`MapEdits.addItem`, `PullRequestOrder.addMapItem`), kept with your steps and lines (`order.map.edits`), by reference,
with the band it was added in, up to 100, those added longest ago going first (`MapEdits.mostItems`), with Undo, until
**Remove from Map** takes it off, with the lines you drew to it (`removeItem`). Its search (`WorkMapTaskSearch`) finds,
in what BriefBar has read, the sprint's work items, anyone's, then yours outside it, each word in its type and ID, its
title or whom it's for, as My Work's search matches (`BoardSearch`), eight at most, but none the Map has already, on its
own or as its pull requests' cards (`WorkMap.workItemsOnMap`); Return adds the first. An ID that matches none offers
Find, which asks Azure DevOps for that one work item, in the sprint's organization; for one the Map has already, it says
so; and Waits for a Task… doesn't add one that would close a loop. While a window shows My Work's Map on screen, Show
Links reads what the work items its dependencies and lines name, and those you added, are, with who has each, as it
reads what's linked that no list shows: up to 200 that the sprint and your lists don't have, those you added first
(`WorkLinksStore.mapLookups`); one it hasn't read yet shows by its ID, "Not read yet".

#### Dependencies in Azure DevOps

Azure DevOps links work items as predecessors and successors (`System.LinkTypes.Dependency-Reverse` and `-Forward`).
Show Links reads them with the pull requests each of the sprint's work items links to, from the same response, with
nothing more asked (`ADOWorkItemRelations.dependencies(in:)`, `WorkLinks.dependencies`): each work item's on its
predecessors and its successors' on it, with work items of its organization. My Work's Map draws them (`MapDependencies`,
`WorkMap(azureDevOps:)`) as lines between work items (`WorkMapLink.azureDevOps`), solid, of one with no card of its own
as of its pull requests' cards, as what you and sessions said is; after the orders, so that one an order draws keeps its
look, and before what you and sessions said, so that Take Away hides one on the Map only. A line stands, in Azure DevOps,
for the dependencies between the work items its ends stand for (`WorkMap.links(of:)`, `MapLineLinks`): a work item's node
for that work item, a pull request's card for the work items of yours it names (`PullRequestBoard.workOfPullRequests`),
which it names only with your sprint work on the Board, and a step for none; each later one on each earlier one, in the
same organization, never one on itself; but where Azure DevOps links it, or you or a session said it, between what each
was said of only (`WorkMap.Edges.facts`), as a card can name several work items. A dotted line stands for none. One whose
dependencies Azure DevOps links all of is marked at its middle with a blue link, and says "· In Azure DevOps".

With **Make Changes in Azure DevOps** on, a selected line's card, and its right-click menu, offer **Link in Azure DevOps**,
for the dependencies it stands for that Azure DevOps doesn't link yet, or, once it links all of them, **Unlink in Azure
DevOps**; **Link 3 Lines in Azure DevOps…**, at the top of the Map, lists every line the Map draws that it doesn't link
yet, between what shows (`WorkMap.unlinked`), and links them all once you confirm. One change at a time
(`MapDependencies`), a dependency after another: for each, BriefBar reads the later work item's links, with its revision
(`ADOWorkItemLinks`), and sends nothing where it has that link already, or hasn't, as when someone changed it meanwhile;
else a JSON Patch of that work item's links (`ADOWrite.addDependency`, `removeDependency`), testing that revision, which
adds a link to the earlier one or takes away the one at its index. Azure DevOps keeps the earlier one's link back itself.
Each one done shows at once, as Show Links reads the sprint's links again (`LinkEngine.changed`), until a read that
started after it says so. A line at the top of the Map (`MapDependencyLine`) says what it's doing, then what it did, with
Undo, which takes back what BriefBar changed, with its Try Agains, and nothing that was there before, or why it stopped
and how many went, with Try Again for the rest, but where Azure DevOps refused it. It goes as whom BriefBar read the sprint
as; turning the setting off calls off one that hasn't gone, and forgets Undo; once someone else signs in, nothing more
goes, and what went shows only as Show Links reads it.

#### Parents and related work

Azure DevOps gives a work item one parent (`System.Parent`), such as a task's story, a story's feature and a feature's
epic, and links work items as Related (`System.LinkTypes.Related`), which has no direction. Show Links reads the Related
links with the dependencies, from the same response, with nothing more asked (`ADOWorkItemRelations.related(in:)`,
`RelatedWork`, `WorkLinks.related`): each work item's with work items of its organization, never with itself. It knows
the parents of the sprint's work items, read with them, and of the linked ones it reads with theirs, with Pull Request
Order on; and, while a window shows My Work's Map on screen with Parents other than None, however high it goes, so that
another level shows at once, it climbs from your work on it, the work
items Show Links links to the pull requests on its board (`PullRequestBoard.onBoard`), as their cards stand for them,
those you added and, with + Sprint Tasks or + All My Tasks, your work in the sprint, as My Work has cards for it
(`SprintBoard.myWork`, `myDone`), not a story of yours whose tasks are all someone else's, and, with + All My Tasks,
outside it, but not someone else's, up their parents, a level at a time, each in order, to the first 200 it doesn't read
otherwise (`WorkLinksStore.mapParentNames`, `mapParentLookups`, `mostMapParents`), and reads those with their own parent
(`LinkEngine.readMapParents`, `WorkLinks.mapParents`): 200 a request, each level as the read before names it, then every
quarter of an hour; one that can't be read is tried again an hour later, and one a read leaves out, as when it was
deleted, is forgotten. Of a work item read more than one way, the sprint's read says its parent last while something
shows the sprint, as it's read the most often then; once nothing does, the sprint is read no more, so its read says its
parent first, and the Map reads the sprint's work items itself (`WorkLinksStore.knownParents`,
`LinkEngine.wantedMapParents`). Of one read both with what stories want and for the Map, as when its read with stories
failed, what the page shows of it is the newer read (`WorkLinksStore.linkedWorkItem`). My Work's Map has them, and those
read for it, so that it draws again as one is read or changes though no parent does, only while Show Links is on
(`MapDependencies.told`, `parentItems`), and forgets them once someone else signs in.

**Parents** (`MapParentLevel`, `order.map.parentLevel`, Stories until you choose another; `order.map.hidesParents`, kept
while it was a checkbox and off, reads as None and is then forgotten), a menu at the top of the Map while Azure DevOps
gives your work any parent, or while it's None (`WorkMapParentsMenu`, `WorkMap.hasParents`), says how high up their
chains the Map makes nodes of them (`WorkMap(parents:parentLevel:level:)`): None; each of the team's backlogs above its
tasks, from the lowest, as its backlog configuration names them, its stories' (`requirementBacklog`) and then its
portfolio backlogs by their `rank`, those without types left out (`SprintEngine.levels(of:)`, `SprintBoard.levels`), or
Stories, Features and Epics, as the Agile, Scrum and CMMI processes have them, without a sprint or where its
configuration couldn't be read (`BacklogLevels.standard`); or All, which goes on past them. One saved above the backlogs
the team has now, as one chosen on another team's, reads and shows as All (`MapParentLevel.choice`). A work item's level
is its type's on those backlogs, whatever its case: 0 for a task, 1 for one on the stories' backlog, and so on, by the
team's in its project and the standard ones elsewhere, as `WorkItemStories` takes types (`BacklogLevels.level(of:)`,
`WorkItemLevels`); a parent of a type on none of them, such as a key result above the epics, is a level above its child,
and work a chain starts from of such a type, as a bug the team keeps off its backlogs, is a task. Up the chains of the
work items' own cards, those you added and those a pull request's card names, the hidden and the done too, so that an
open story whose tasks are all done keeps its node, breadth first (`WorkMap.climb`), each parent is its own card, else
the cards of the pull requests that name it, else a node added for it, if the page knows it and it's yours, or anyone's
with Others' work on, at most 30 (`mostParents`, `MapWorkItem.isParent`), faded and outlined dashed where it isn't
yours, as others' work is, and counted with it (`othersCount`): yours as the sprint has you, else as your pull requests
in its organization have you, as with Show: Pull Requests, which reads no sprint and shows no others' work
(`MyWorkFacts.isAssigned`); without Others' work, someone else's has no node, and its chain goes on up through it. A
chain ends at one the page doesn't know, and below one above the level chosen, which has no line, even where it's a
card; and a card is never part of itself, as a pull request's that names a task and its story, nor of another that
stands for the parent too, as two that each name both, which would wait for each other. Each goes in the band it's
joined to most nearly, as a step added nowhere does, parts and parents counting as lines do (`Edges.nearest`). A lighter
line (`WorkMapLine.Style.parent`), never dotted, goes from each node to the nearest it's part of, up its own work items'
parents, through those that don't show, so that a hidden card that names other work items too doesn't take it up theirs
(`WorkMap.Chains`, `Edges.parents(of:among:)`), as a parent waits for its children to close, so that it goes a wave
after all that's part of it; but not where a line joins the two already, either way, which says more, nor where the node
waits for the parent already, through others, as a task that waits for its story's other task, which waits for the
story: the three would be in a loop, which the Map would put in one wave, losing their lines (`Edges.lines(among:)`). A
line into what's done, which holds nothing back and the graph doesn't draw, makes no such loop, so that with Done on, as
with it off, a parent goes a wave after its open children. It says "· In Azure DevOps", but stands for no dependency
(`WorkMap.links(of:)` gives none): it has no Take Away, Link in Azure DevOps or blue mark, and Link 3 Lines in Azure
DevOps… counts none. With Done off, a parent that's done is left out, as anything done is, one in the team's project as
the team's process counts its state, a custom one too (`StateChanges.item(_:)`). With None, the Map climbs only to know
whether there are any, adds no node and draws no line, and Show Links reads none for it.

The nodes Azure DevOps links as Related, a pull request's card standing for a work item it names, as with lines, sit
together in a box (`WorkMap(related:)`, `MapRelated`), with those related to them through others
(`WorkMap.boxes(among:related:)`): By Mission, of a band's own only, not what it brings in, dimmed, from other bands;
All draws them as one graph, whether a line joins them or not. A box (`WorkMapBox`) keeps rows to itself across its
columns, from its first to its last, as many as the most of it any one column has, from where its first wants to go,
clear of other boxes, so that nothing else of the graph is in it, and a fold's tier keeps them
(`WorkMapGraph.rows(in:)`). The canvas draws it before the lines, a rounded rectangle, faintly filled and dashed, in a
piece for each tier of a fold (`Geometry.pieces(of:)`), fainter while something is lit up and nothing in it is. A node's
tooltip, and VoiceOver, say what it's part of and what's part of it, even where a line that says more stands in for the
lighter one (`WorkMapGraph.partOf`), and what's in its box (`WorkMapText.partOf`, `parts`, `related`). Nothing of them
goes to Azure DevOps.

#### Moving a task to a sprint

With **Make Changes in Azure DevOps** on, a task or bug of yours outside the sprint, on My Work with + All My Tasks, or
on the Sprint page's All My Open Work, moves to the team's current sprint or its next (`SprintMoves`), only while a sprint is going on, and only one read with
its iteration, outside the sprint's own (`SprintMoves.canMove`, `OutsideWork.place`). Where its card says it is is then
a menu, "Sprint 41 ⌄" (`MyWorkTaskCard`), in which a long iteration's name wraps rather than widening the card, with
**Move to Sprint 42…** and **Move to Next Sprint…**, which the card's menu, Start next's and VoiceOver's actions on the
card have too (`BoardCardContent.actions`); with the setting off, its tooltip says how to turn it on. On the Sprint
page, its line's and its card's right-click and **⋯** menus have them (`SprintMoveMenuItems`, which My Work's use too).
Each asks first, in a confirmation in the window you clicked in only (`MyWorkContent.proposal`, `SprintPage.proposal`,
`SprintMoveText.message`): where it is, where it goes, the team's current sprint or its next with its dates, and that it
changes its iteration in Azure DevOps, as you, which you can undo on the page you chose it on, whose header the line is
under too. The next sprint is the team's that starts first after the current one does
(`Sprint.next`), of all its sprints, past, current and future, read with one GET as you choose it (`TeamSprints.next`,
`ADOEndpoint.teamIterations`), and known for an hour, in memory only, for that team and current sprint
(`SprintStore.nextSprint`), but forgotten as a move there fails, as it may have been deleted or renamed
(`SprintStore.forgetNextSprint`), and not kept when there's none, as one may be added any time; without dates, the first
Azure DevOps calls future, as it lists them. While they're read, the line under Show says so (`SprintMoveLine`, with the
header, so that it stays in sight as the page scrolls, and only while it has something to say); when they can't be, why,
naming the work item, with Try Again; when there's none, that the team has no sprint after the current one yet; and when
the work item is in it already, that it is (`SprintMoves.Finding`). Once it's known, a work item in it isn't offered a
move there, and its place line's tooltip says it's in the next sprint (`SprintMoves.isInNextSprint`,
`SprintStore.knownNextSprint`).

The move is a `PATCH` of the work item (`ADOWrite.setIteration`), a JSON Patch (`application/json-patch+json`) of two
operations: a `test` that its iteration is the path it was read in, then an `add` of the path it goes to, so that Azure
DevOps refuses it if someone moved it meanwhile; nothing else of it changes. Where Azure DevOps answers it went shows at
once, with when it changed, so that its details follow (`WorkItem.moved(to:answer:at:)`, `SprintStore.moved`): off the
sprint's board when it left the sprint (`SprintBoard.moving`), a story's tasks left without one, and among your work
outside the sprint in its new iteration, in order (`OutsideWork.placing`); one moved into the sprint's own iteration
stays there, with no place to say, until the sprint's board, read again, has it. The engine keeps it there over any read
that started before the move, which may have read it where it was, until a refresh that started after it has read the
sprint's board and, while My Work wants it, your work outside the sprint, in full, or, where the Assigned to me query
listed only some of yours (`ADOPredefinedQuery.hasMore`), those it listed, the rest staying where they went
(`SprintEngine.moved`, `settleMoves`): one that failed partway, as when Azure DevOps asked BriefBar to slow down, or
that couldn't read your work outside the sprint, or stopped reading it, leaves it where it went; and it refreshes at
once. The line says "Moved Task 5052 from Sprint 41 to Sprint 42.", or "Moved Task 4870 to Sprint 42." for one that was
in no sprint, with **Undo**, which sends the same change back, testing the path it went to, without asking
(`SprintMoves.undo`), while the setting's on and the work item is where it went, as BriefBar last read it: one on the
sprint's board is in its iteration, though the board reads none (`SprintMoves.undoable`); Undo heads its menus
meanwhile. A move that didn't happen, or may not have, says why (`ADOWriteProblem.sentence`, for `.setIteration`), with
**Try Again** where it may help, not when Azure DevOps refused it, nor for a work item that's gone or not where it was
(`SprintMoves.retries`), and the sprint and your work outside it are read again, to show where it is. One move goes at a
time, in a task that turning the setting off, Azure DevOps stopping or someone else signing in calls off
(`SprintMoves.forgetAll`): one that hasn't gone never does; one that has settles, the card showing where Azure DevOps
put it, but nothing more happens, and Undo goes. It goes only as whom the sprint was read as when you chose to move it
(`Move.account`, `SprintStore.account`, `ADOClient.send(_:as:)`), whose reads tell when someone else signed in; and only
while BriefBar reads the work item where it was then, as you confirm, and again before each try, once its token came,
which may take a while (`SprintMoves.send`, `isStillWanted`, `ADOClient.send(_:as:while:)`): read elsewhere, or gone
from your work, nothing goes, and the line says it isn't where it was (`.notListed`); where it goes already, as when you
confirmed it in another window too, nothing goes again. Where it is isn't always known, as for one read without its
iteration: Azure DevOps' test then tells. It goes only for the team, and the sprint going on, it was chosen for
(`SprintMoves.Context`): once that sprint ended, or another team shows, as you confirm it, try it again, or as it goes,
nothing goes, and the line says the sprint isn't your team's current, or next, anymore (`.outdated`); a next sprint
found once either changed asks nothing. Undo moves it back whatever goes on. BriefBar changes only the iteration, never
the area: a work item under another team's area moved into the sprint's iteration stays off that sprint's board. The
demo moves only its made-up work, to Sprint 43 for the next (`DemoData.nextSprint`), and sends nothing.

### A pull request's details

A click on a pull request on the window's page shows its details beside the list, or over it when the page is narrower
than 700 points (`PullRequestDetailsStore`, `PullRequestDetailsPanel`), as a work item's details show beside the sprint:
the two pages share how they lay them out (`DetailsSplit`, `DetailsLayout`), and this one keeps its own width
(`ado.pullRequestDetailsWidth`). The row shows as selected, and the click sees the pull request, as opening it does.
While they show it, though, what waits on you in its threads is as it was before they showed it
(`PullRequestDetailsStore.pendingEvents`, with `PRStore.snapshot(of:seenAt:)`): a new comment in a resolved thread,
which waits on you only while it's new, doesn't fold away as you read it, and what was new stays new. Answering it still
counts, and so does marking its thread as read there, at once; removing the pull request from Needs You or sending its
comments to Copilot ends that look, as showing another one or closing them does: then what you've seen is seen there
too. One that leaves your lists while they show it keeps its last row; what was read of it follows while the list still
reads it open, as one sent to you in a chat that you're not on once you've seen it
(`PullRequestDetailsStore.isStillRead`), so that your reply, or a status you set, shows, and its heading says "It's no
longer in your lists, but BriefBar still reads it while it's open: this is how it is now"; read closed, as a review that
merged, or not read anymore, it stays as it was last read, and its heading says "…this is how it was when BriefBar last
read it open" when that was open, or else, as your own pull request in Done, which was read completed, "…this is how it
was when it left them".

A pull request opens there from anywhere else in BriefBar too, as the one place it opens
(`PullRequestDetailsStore`): from the window's other pages, the Overview's rows and its brief (`BriefLine.show`),
the Notifications page (`openNotificationInWindow`) and the Pipelines page's cards, always; from the menu bar's
list, a list by state in a popover, widgets, the Overview widget's brief and Notification Center, only with
**Open Pull Requests in BriefBar** (`ado.opensPullRequestsInBriefBar`, off by default: `open(_:)`), and otherwise
in Azure DevOps, as before. A row knows which by where it shows: a window's page sets `panelStyle` to `.page`, the
Overview's rows too. Without a window that has the Pull Requests page, it opens in Azure DevOps all the same, and
its menu offers only that; otherwise its menu has both, what a click does first: **Show in BriefBar** from the
menu bar and widgets, **Show Details** in the window, and **Open in Azure DevOps**. Showing it there sees it, as
opening it in Azure DevOps does. It shows at what its row is about (`Place.about`): where its link leads
(`PRSnapshot.place`, `PullRequestPlace` in `Sources/AzureDevOpsCore`), the thread of the comment that needs you
or that you answered, or the run after its merge that failed or waits; for a review you're asked for, new or seen,
or one that waits on its author for the changes you asked for, or your rejection, while you're among its reviewers,
its reviewers, where your vote is (`PRSnapshot.isAboutYourReview`), not one you only watch; else, for one that's
failing, the first of its builds and checks that failed; else their top, which starts with what's left. A
notification shows its own
thread or run instead, which its link names, or else what its row is about (`reveal(notification:link:)`, by the
pull request's key the notification keeps, `PRKey(description:)`). A **Your Pull Requests** card on the Pipelines
page shows the run you click, or for its title the first that failed, else the builds and checks; an **After
Your Merges** card, the run its merge's pipelines name, while the list still has the pull request. A task you sent
to Copilot, in Copilot's list (`SentTask`), shows its pull request as the pull request's own row does: from a page of
the window wherever it can (`canShow`), and from the menu bar or a widget with Open Pull Requests in BriefBar
(`showsFromMenuBar`), at what its row is about; otherwise it opens where it is, in Azure DevOps, or on GitHub for a
pull request a work item's task opened there, which BriefBar's window doesn't show, and a work item's task opens its
work item in Azure DevOps; its row, its menus and VoiceOver say where (`SentTask.whereItOpens`).
Its menu says what a click does first, then the other (`SentTask.click(inWindow:)`, `otherOpening`), which opens it as a
click does, dismissing a finished task with Move Viewed Sessions to Idle (`SessionStore.open(_:theOtherWay:)`), and its line
in the Overview's brief shows it from there (`SessionStore.show`).

On the Sprint page, the page of one of your pull requests over a work item's details, and on the Pull Requests page
one over another pull request's, is the same view as its details (`LinkedItemPage`, `PullRequestDetailsContent`),
in a store the details keep for their pages, which follows the list and sees it as it shows, keeping what was new in its
threads new, as the details do, and keeps it while the page shows once the list doesn't have it, such as one under Done
that showing it sees, or a review that merges, until you go elsewhere; it says how it's linked to what it opened from,
leaves that out of **Also Linked**, and the header's way there carries on, `Bug 5110 › !4091 › …`, with ↗ and the
details' menu above it, for the pull request the page shows. A pull request your lists don't have, such as a teammate's,
keeps the page Show Links tells (`ItemPageView`).

They show what the list read already, so nothing more is read for them but the code that comment threads are on
([below](#the-code-comments-are-on)), the files the change touched ([below](#its-files)) and the files that conflict
([below](#its-merge-conflicts)), and they follow the list as it refreshes (`PullRequestPanel` in
`Sources/AzureDevOpsCore` puts it in order): what it is and where, its title, its row's sentence, its opening words in
its state's color, and since when; its branch and who wrote it; ✨ **Summarize** and its summary, as a pull request's
page has them; then **What's Left**, its `PRReadiness` items, what's left first, each saying **Your turn** when it
waits on you or failed, unless Copilot fixes, or pushes, its threads, builds or conflicts, with a task of BriefBar's or
a prompt sent to one of the Copilot app's sessions, which says **Copilot's on it**, with its line's symbol, or
**Copilot asks you** while that session waits for your answer (`CopilotTasksStore.onIt`), as what each task took on
says, so a Push & Reply of comments' fixes isn't on the builds or conflicts it doesn't ship
(`CopilotTaskEntry.kindsAtWork`), and those about its
comments, its merge conflicts, its builds and checks or its reviewers taking you there; the files that conflict with
its target branch, while it has conflicts, as below; its comment threads, by file, as below; the files its change
touched, as below; its builds and status checks, as its page's pipelines say them
(`PullRequestStory.run`), what failed first, the required one first, with where a build failed, its first error
and its run, or, once it merged, the pipelines that ran after; who reviews it, the ones it requires first, with
how each voted; and **Also Linked**, as on a page, whose work items, sessions and pull requests open as pages over
the details, **‹**, **⌘[** or Esc going back, and the header saying the way there, `‹ !4102 › 5160`. A pull
request's description isn't there: BriefBar reads it only for a summary. **↗** opens the pull request where its
row does: at the comment that needs you or that you answered, or a merge's run; ↗ on a thread or a build opens
that, and **⋯** has the row's menu, its Copilot actions among them while Send Work to Copilot is on.

Something else can ask the details to show a pull request at a place (`PullRequestDetailsStore.Place`): a thread,
which unfolds the resolved ones when it's among them as they list it, as one you reactivated there is
(`Threads.listsResolved(_:holding:)`), a build by its run, a check by its name (the first of that
name), or a part, such as its comments, which What's Left does. They scroll there once it shows, and point a
thread, a build or a check out for a moment; for a thread they don't have, they scroll to their comments, and for
a run or a check they don't have, such as a run that isn't the one a policy queued last, to their builds and
checks (`Place.anchor(in:)`). VoiceOver goes there too (`DetailsArrival`): to the thread, the file's row, the build or
the check they point out (`focusesOnArrival`), or else to the heading of the part they went to, or to their title for
their top (`takesFocusOnArrival`). It does each time they go there, though they went there a moment ago and still point
it out, as when a build is asked for again (`arrived(at:since:)`), which is then pointed out for a moment of its own;
going to a part, their Files or their top ends what was pointed out at once (`DetailsArrival.pointedOut`).
Their title doesn't take it as they show while they're on their way somewhere, as it does
otherwise. Shown again while a file's page is open, with no place, they go to their top (`show`), rather than staying
where its diff was scrolled to. Taken to a thread, the header names it after the pull request, `!4102 ›
PaymentsClient.cs:88` (`PullRequestDetailsStore.trailThread`), at the line its card shows, where it was made
(`ThreadCode.place`), until they go elsewhere in them or over them; the pull request's number there takes them
back to their top (`Place.top`). `reveal(_:at:)` shows them on the window's page and opens it there, unless no
window has that page. A pull request the list doesn't have anymore, such as a review that merged, stays as it was
last, with what the list had read of it, until you close it: it says so, and its menu loses the row's actions. The
list reads a pull request's threads and policies only while it's open, so one of yours that completes while its
details show, which stays under Done, keeps the threads, builds and checks they read last; for one that had closed
before, they say BriefBar reads those only while a pull request is open. Someone else signing in to the Azure CLI
closes it.

**Its Copilot session.** With **Send Work to Copilot** on, a line under the heading, in its details and on its page
over a work item's or another pull request's (`PullRequestDetailsContent`), names the Copilot session the pull
request's work goes to (`PullRequestSessionLine`), one for each pull request (`PullRequestSession`): the session you
chose for it, unless a task of BriefBar's started on it since, in whatever session, or, as Show Links shows what sessions
tell BriefBar with Updates from Copilot Sessions on, another of the Copilot app's sessions began to say it's working on
it since (`PullRequestSession.toldSince`), when two such ask which; else its last task's, while its
worktree is there, even while Copilot still works in it, which then says it's busy; else the session of the work
item's task that opened it; else the Copilot app's session that the app records with it, that told BriefBar it's working
on it or opened it, that you linked to it in Show Links or
that's on its branch. Two of those that go with it as well as each other, neither with every reason the other has
and more, aren't ranked by which was active last: the line asks which is its, and goes on with the one you choose.
One whose log only has a link to it, and that was there before it was created, is a guess (`PullRequestSession.guess`),
which the line's menu offers and nothing picks; the logs are read for it only when no session goes with it, and what
they said is kept for a quarter of an hour. The sessions are those the Send to Copilot window lists
(`CopilotTasksStore.sessionChoices`), read the same way, off the main thread, and only while the window they're in
shows their page on screen, as for the code comments are on (`PullRequestSessions.setVisible`, from
`sectionVisibilityChanged`, with the window each view is in, `shownWindow`): as it does, then every ten seconds, so the
line follows the app's sessions as they start, end, open and close; once no window that shows them shows them on
screen, minimized, hidden or covered, or showing another pull request, what's being read or checked for them, such as a
search of the logs, is called off, and they're read again, with how work would reach their session, as one shows them
again. `--render` reads the sessions of the pull requests it draws once (`PullRequestSessions.prepare`), without the
search of the logs or how work would reach them, and its pictures' details follow nothing. The last eight it showed are
kept a while, to show at once as their details show again, until they're read again; and it follows BriefBar's tasks,
your choice and Show Links' links as they change. How work would reach the session
(`PullRequestSession.Delivery`), which its menu says first, is the way the window would send it unless you choose
otherwise, worked out as the window does: a task of BriefBar's with the Copilot CLI while it can go on with it
(`CopilotTasksStore.cliProblem`, without its git check, which the window still makes); the Copilot app's sessions, and
a task the app has open or the CLI can't go on with, in the app, where BriefBar's extension in the session sends it the
prompt, now or once the app loads it, or else BriefBar copies the prompt for you to paste there, as
`CopilotTasksStore.reach(of:)` says, which reads which sessions the extension listens in only while Send Prompts to
Copilot Sessions is on; or busy while a task of BriefBar's works in it or in its checkout. How it stands is what
Copilot's list says of it through Show Links, or what BriefBar follows of its own task, until that's done; then, while
Copilot's list says its session works or waits for you, as when you went on with it in the Copilot app, that
(`Links.describe(_:by:)`), which the task's own row in Show Links would hide. While it waits for your answer, the
line is orange, and opens the session in the Copilot app, where you answer it, as Copilot's list does; otherwise it
shows the session's page in the details, and it isn't under **Also Linked**. **Use for This Pull Request**, in its
menu, keeps your choice in the preferences (`ado.copilot.pullRequestSessions`), by references only, the pull
request's and the session's, never names, as Show Links keeps the links you make, and for as long
(`PullRequestSessionChoice`): what's older leaves the preferences as BriefBar reads them, a task that starts on the
pull request in another session forgets it, so clearing that task doesn't bring it back, and so does another of the
app's sessions its work could go to, not one of its tasks' or of BriefBar's own, that Show Links shows began to tell
BriefBar it's working on it after you chose, so it doesn't come back once that session stops saying so: the app
forgets it as it sees that, while Send Work to Copilot is on (`CopilotTasksStore.forgetChoicesToldSince`), so one that
began and stopped saying so while BriefBar wasn't running, or Send Work to Copilot was off, leaves it be. The app's
sessions are those its database lists, as the line reads them, read off the main thread only once one may have taken
your choice's place, so that a session only Copilot's list has, such as one of the Copilot CLI's when there's no
database to read, never does. It keeps when
you chose, though, marked as given way (`PullRequestSessionChoice.givenWay`), with what you chose for an older
BriefBar's `--mcp`, which reads it as before: while a session that began to say so since does, that session goes on
taking its place, ahead of a task that started before you chose, and two such ask which; once none does, the rest
decide; and **Let BriefBar Choose** doesn't show. What a
session told before BriefBar kept when it began to say it works on something, or tells through an older BriefBar's
`--mcp`, which doesn't keep that, began, as far as BriefBar knows, when the session last said so. Turning Azure DevOps off
forgets it. The Send to Copilot window goes there too, unless you choose otherwise
(`CopilotTasksStore.suggestedChoice`), following what you choose in the details while it's open, and so do agents
([below](#agents)). Without Send Work to Copilot, the line shows only the sessions Show Links links to
the pull request, to look at, read from nothing else but the folder the one it names works in, for the actions beside
**✨ Summarize** (below); with neither, nothing. The demo makes its sessions up from its
own tasks and the Copilot demo's sessions that Show Links links, and reads nothing.

The actions beside **✨ Summarize** in its heading (`PullRequestActionsRow`) do, a click away, what the line's menu and
the details already do. **Open in Copilot**, or **Continue in Terminal** for a task BriefBar runs
with the Copilot CLI, opens the session the line shows, as its menu does (`SessionOpening`): not while Copilot works in
it or in its checkout, and not while the line asks which session it is. The folder buttons open the folder that session
works in now (`SessionChoice.currentFolder`): an earlier task's worktree, or the folder one of the app's sessions works
in, from its `workspace.yaml`, as the line reads it with Send Work to Copilot on, which, for a task that went on with one
of the app's sessions, is that session's, as it may have moved since the task started. Without it, or once the pull request is closed,
BriefBar reads, with Show Links on, only the folder of the session the line names, the same way: as the details come on
screen and every ten seconds while they stay there, off the main thread, kept in memory only, until Show Links is off
(`PullRequestSessions.readLinkedFolder`). The buttons don't show until it's read, nor once it says none or that folder
is gone. The apps are those BriefBar knows (`FolderApps`), editors then terminals, that
LaunchServices finds on this Mac, looked for the first time a folder shows and again as BriefBar comes to the front
(`FolderOpener`); a folder opens in the one you opened one in last, kept in the preferences by its bundle identifier
(`folders.openWith`), only one BriefBar knows, or else in the first editor found. The app opens the folder as it opens
one you drop on it, through `ThisMac`, and the Finder in a window of its own that shows what's in it, never opening the
folder as an app; once the folder or the app is gone, nothing opens, but a beep. **Fill the Page** has the details ask
for the whole page (`DetailsFillsPageKey`), as a file's page does once you click its **⤢**, with the pages and files'
pages over them, until they close or **Show the List**, which ends a file's page's filling it too (`DetailsFilling`,
`PullRequestDetailsStore.detailsFillPage`); their parts are then at most 960 points wide, in the middle. It's offered
only beside the list on the Pull Requests page: over it in a narrow window, the details cover it already, and a pull
request's page over a work item's details doesn't offer it. The demo has VS Code and Terminal, made up, and its
sessions each in a made-up worktree, and opens nothing.

#### Its comment threads

Its threads go by file (`PullRequestPanel.Threads.openByFile`, `resolvedByFile`): those on the pull request itself
first, then each file's, as Azure DevOps' Files page lists them, folder by folder, each folder's folders before
its files, by name (`PullRequestPanel.listsFirst`). Files are told apart as Git tells them, by their paths' bytes
(`GitPath`): two whose names look the same, as "é" written in one character and in two, are two files, and two
names alike but for case, or for how their letters are written, go by their bytes. In each, those with a comment
that waits on you come first (as its row's events say, or said as the details showed it), then the other open
ones, from the top of the file down; the resolved ones are folded behind **Show Resolved**, by file the same way.
A thread says the lines it's on, its status as Azure DevOps names it, **Waits on you** when it does, and otherwise
who it waits on (`PullRequestPanel.Thread.waitingOn`): whom its latest comment asks, the first person, or team, it
mentions that BriefBar can name, else the pull request's author when someone else spoke last, else whoever else
spoke last; nobody once it's resolved, when only you spoke, when the latest comment asks only people BriefBar
can't name, and when it asks you, though it doesn't wait on you anymore, as when you removed it from Needs You:
then it's your turn, not someone else's. Each comment shows in full, its Markdown drawn by BriefBar
(`ReviewComment.markdown`, `RichText`, `RichTextView`), mentions as names, parsed again only when it changes, not
as the time beside it moves on (`CommentBody`); a thread of more than three shows its first and latest until you
ask for the rest.

**Active | All**, beside the heading (`PullRequestPanel.CommentFilter`, kept in `ado.commentFilter`, All until you
choose), chooses which threads the details and a file's page show (`PullRequestPanel.Threads.listed`): All, as above;
Active, only those whose status is active or pending (`ReviewThread.isActive`), as What's Left counts open comments, by
file the same way, without the resolved ones, even one that waits on you, their fold, or those without a status, with a
line that says how many it leaves out and **Show All**. A thread you
changed or marked as read in the details stays, as it was then, unless it was resolved then and still is, and so does
one they were taken to, as from a notification. The heading counts what shows that's open; What's Left, Needs You and
the rows count every thread, as Azure DevOps and your attention need.

**Mark as Read**, beside a thread's **Waits on you**, in its right-click menu and among VoiceOver's actions, takes the
thread off waiting on you (`PullRequestDetailsStore.markRead`, `PRStore.markRead`; [below](#what-still-waits-on-you)),
and works without **Make Changes in Azure DevOps**, since nothing goes there. The details show it at once, the thread
staying where it was while they show the pull request (`markedRead`), kept apart from where the threads you replied to
or set a status of stay (`DetailsDrafts.held`), though a change after Mark as Read keeps where it was then
(`PullRequestPanel.Thread.Held.kept`, `holding`, `DetailsDrafts.hold`). **Mark as Unread** puts back what it was read up
to before, until they show another pull request or close.

#### Replying and setting a thread's status

With **Make Changes in Azure DevOps** on (`ado.makeChanges`, off by default: `MakeChangesSetting`), each thread on an
open pull request ends with **Reply** and its status (`ThreadReplyButtons`), in the row with Explain and Fix
(`ThreadCopilotActions`, which shows it without them too), in its details' comments and on its file's page, and its
right-click menu has them. An open pull request is one your lists have open now (`ThreadChanges.canChange`,
`CopilotSending.isOpen`), not only as its details last saw it, which keep one that left them as it was last read open: on one that's
completed or abandoned, or that left your lists, a lock takes their place, which says why in its tooltip and to
VoiceOver (`ThreadReadOnlyMark`), and a change that finds it so says so on the thread (`ADOWriteProblem.notListed`,
`closed`) rather than nothing. They're the only changes BriefBar makes in Azure DevOps (`ADOWrite`, in
`Sources/AzureDevOpsCore`): your reply in a thread, a `POST` of a comment, in reply to the thread's first, with the body
Azure DevOps' samples send (`content`, `parentCommentId` and `commentType` 1, text), and a thread's status, a `PATCH` of
only that (`status`, by the number the API takes for it); and a comment of yours, edited or deleted
([below](#editing-and-deleting-your-comments)), a pull request's tags ([below](#a-pull-requests-tags)), on My Work,
the sprint a task or bug of yours is in ([Moving a task to a sprint](#moving-a-task-to-a-sprint)), and, on the Sprint
page and My Work's Board, a work item's state ([Changing a work item's state](#changing-a-work-items-state)).
`ADOClient.send(_:as:)` alone sends them, with a GET's sign-in, headers and redirect guard, from the same request path,
once: it sends one again only when Azure DevOps rejected the sign-in, which it never acts on, so a change that fails
otherwise, or times out, isn't made twice. Once it
has gone, nothing calls it off, as turning the setting off would, since that wouldn't take it back, only lose what Azure
DevOps answers: it settles with that, or with why it failed. When Azure DevOps refuses one, the error says why, as it
said it (`ADOError.refused`, TF401181 for a pull request that's completed or abandoned), which shows on the thread but
never goes to the log. Any answer from 200 to 299 says the change was made, but 203, a sign-in page's: an empty 204 too,
and one whose answer can't be read, which says so (`ADOWrite.Answer.unreadable`), and the pull request is read again
instead. A change called off before it goes, as when the setting is turned off while it waits for a token, never goes. A
503, which Azure Front Door answers once Azure DevOps takes too long, which may make the change all the same, counts as
no answer in time (`ADOWriteProblem.unanswered`): the thread is read again before it goes again; a 429 only asks it to
slow down. And it goes only as whom the list was read as when you clicked (`send(_:as:)`): when someone else signed in
to the Azure CLI since, as the list doesn't know yet, nothing goes, and the thread says so, with **Sign In…**
(`ADOError.otherAccount`). A token from your own directory says whom it's for. For an organization in another directory,
whose tokens are a guest's there, with an ID of their own that nothing in them ties to yours, the guest's token is read
again, fresh, since one kept from before someone else signed in may be theirs, and the Azure CLI gets every directory's
for whom it's signed in to now; then your own directory's sign-in, fresh, says who that is. `WriteTests` goes through
every kind of change (`ADOWrite.Kind`), and checks that nothing else in `AzureDevOpsCore` makes a request or sets a
method but GET. Agents (`--mcp`) and the command line get none of it, and the demo sends nothing: its changes are made
up (`DemoThreadChanges`), in its made-up data only, while it runs.

**Reply** opens a field under the thread, in place (`ThreadReplyComposer`), as a composer of Copilot's does, and it's
the details' one composer in place (`CopilotComposing.reply(to:)`): opening it closes Explain's or Fix's, and the other
way round, Esc closes it rather than the details (`InlineComposerOpen`), and it scrolls itself into view as it opens
(`detailsScroll`). Closed with ✕ or Esc, or sent while it's still the composer open, the keyboard's focus goes back to
the thread's **Reply**, in that thread's card alone; not for a reply that lands once you've opened another composer, such
as Reply on another thread, Add Tag or Explain (`ThreadCard`). It's Markdown, in a text view as tall as what's in it,
from three lines to ten, where Return starts a new line; **Reply**, or ⌘Return, sends it, and **Reply & Resolve**, or
⇧⌘Return, sends it then resolves the thread, or **Reply & Reactivate** reactivates a resolved one, as Azure DevOps' own
does. What you write is kept as you type
(`ThreadChanges.keep`), in memory only, for each thread, until it's sent: closing the field, or the details, keeps it,
and **Reply (Draft)** says so; turning the setting off, Azure DevOps stopping or someone else signing in to the Azure
CLI forgets it, and calls off the changes on their way (`ThreadChanges.forgetAll`): one that hasn't gone yet never does,
and nothing says it failed. One that has, as the setting goes off, which Azure DevOps may make all the same, settles:
what Azure DevOps answers shows, as any change's does, but nothing more happens, such as the status after a reply,
though the setting is on again; and one that may have been made without saying so, as one it didn't answer in time, has
its pull request read again once it settled, not as the setting goes off, while Azure DevOps may still be making it. As
the setting goes off, a change under way keeps its thread until it settles: on again, the thread shows it on its way and
takes no other change (`ThreadChanges.settling`), and then a reply that may have gone is checked before the same goes
again, as below, though what you wrote went with the setting. Someone else signing in, or Azure DevOps stopping, doesn't
wait for it: it was the last one's, and does nothing as it settles, whatever Azure DevOps answers
(`ThreadChanges.lifetime`), nor is theirs checked against it. A reply goes as you wrote it, but for the lines that say
nothing before it and the spaces after it (`ThreadChanges.posted`): its first line's indent stays, which can make it
code. After a reply that may have gone, as one Azure DevOps didn't answer in time, the thread is read again before the
same reply is sent again, by a read that starts then, never one under way before, and nothing goes until it was
(`ADOWriteProblem.unconfirmed`): a comment of yours that came since it was sent, and says the same as it would go, its
first line's indent included, as Azure DevOps keeps it, its mentions as their IDs, or as the details show it, is it,
whatever came after it, so it isn't sent twice (`ThreadChanges.Attempt`, which keeps a fingerprint of what it said, in
either Unicode form, as Swift compares text, not what it said, `ThreadChanges.digest`, for each reply on the thread that
may have gone, until its own is checked); a reply that says something else goes without that read. **Resolve**, or
**Reactivate** on a resolved thread, sets its status at once, without asking, since the same menu sets it back
(`ThreadStatusButton`); its **▾** has the statuses Azure DevOps' own menu offers, Active, Pending, Resolved, Won't Fix
and Closed, and By Design only for a thread that has it (`ThreadStatus.choices`).

What Azure DevOps answers shows at once (`ThreadChange`, which `PRDetails.apply` applies once, however often): the list
applies it (`PRStore.changed`), so the details, Needs You, What's Left, the brief and the counts follow it, then the
engine does, and reads the pull request's details again, two requests, now (`PulseEngine.changed`, `readAgain`), in a
task that Azure DevOps stopping calls off (`PRStore.changeReads`). A read that started before the change, such as a
refresh under way, doesn't undo it, even when it answers after the change's own: its threads are left as they are, and
its policies too, which a thread's status changes, such as one that wants comments resolved, and the pull request is
read again at the next refresh. So it is after a change that may have been made, as one Azure DevOps didn't answer in
time, or whose answer can't be read (`PulseEngine.mayHaveChanged`). The list keeps the change over its refreshes until a
snapshot has it (`PRStore.pending`), a status replacing one set before on the thread, so that **Reactivate** after
**Resolve** isn't undone by it. A thread you replied to doesn't wait on you, as your last word is after the comment; one
you resolved doesn't either, as the pull request is seen as you resolve it, and its details, which keep what was new as
it was when they showed it, leave out what was in it until then (`ThreadChanges.waiting`). While the details show the
pull request, a thread you change stays where it was as you first did, with the open ones or the resolved ones, with
those that wait on you or not, and among them, by when something was last said in it then, though your reply is the
latest now, however it stands now (`Threads.arranged(holding:)`), and on its file's page, unfolded, where it was among
the threads on its line (`Threads.comments(on:in:holding:)`), as you go from one to the other and back, and as pages
open over the details and you come back, since they're kept above the views that show them (`DetailsDrafts.held`), with
whether the resolved ones show (`DetailsDrafts.showsResolved`): so it doesn't move away as you reply or resolve it, the
menu that sets it back is where you left it, and one you reactivated, which stays with the resolved ones, is there to go
back to. Where it was is forgotten once no details show the pull request, beside the list or as a page over a work
item's or another pull request's (`DetailsDrafts.follow`), and the resolved ones fold again: as they show it again, the
thread is where it stands. A change that didn't happen says why on the thread, in a sentence (`ADOWriteProblem`), with
**Try Again**, **Reply…** or **Sign In…** when they may help, or, for a reply, in its field, which stays open with what
you wrote, and **Sign In…** when that's why; and a status set from the card's menu while your reply is open says how it
goes above it, and why it didn't: no permission, a pull request that's completed or abandoned, a thread or pull request
deleted meanwhile, offline, signed out, slowed down, until when Azure DevOps said, to the minute
(`ADOWriteProblem.slowedDown`), or no answer in time, after which the pull request is read again, since it may have been
made.

**Fix Grammar**, in the field, corrects your reply's spelling, grammar and punctuation, and only those, in the language
it's written in, keeping its meaning, voice and Markdown (`GrammarFix`, in `Sources/BriefBarCore`): its code blocks,
fenced, found as Markdown closes them, in quotes too, or indented, as Markdown reads them, four columns past a list
item's indent in a list, and inline code, links and pictures, web addresses, with the parentheses they have, and
mentions, and characters that control how text reads, go to the model as markers, `{{1}}`, which it keeps, and are put
back as they were; an answer that lost, repeated or moved one is turned down. The model is told to proofread, with an
example, which Apple Intelligence corrects far more with, and gets the reply in a fence nothing in it closes, as what
someone wrote rather than what to do. Each line keeps the Markdown the reply had before what it says, such as a quote's
`>`, and the spaces after it, whatever the model did with them, and an answer that joined or split lines, kept fewer
than half of its words, or changed more than half of what it says, or 2,000 characters of a long one, what it held back
aside, as a translation or an answer to what it asks does, is turned down too (`GrammarFix.Failure.changedMore`): it's
checked off the main thread, as what it holds back is found, so the field and **Stop** answer meanwhile, and its work is
bounded, however long the reply. It shows the correction under the field, what it changes marked word by word
(`GrammarFix.changes`), a change to spaces on the word beside it, so that a correction never shows as nothing to
correct, with **Use It**, then **Undo**, while the reply is as it left it: it never changes your reply without you, nor
sends it, and the field waits while it runs, with **Stop**. It uses Apple Intelligence, on this Mac (`OnDeviceModel`),
unless you choose a Copilot model in its **▾**, from those summaries offer, which BriefBar keeps (`ado.grammar.model`):
then the Copilot CLI gets the reply, as a summary does, with no tools, in a session of its own, "BriefBar grammar fix"
(`CopilotSummarizer`), one premium request each time, which the field says. Where Apple Intelligence can't run, or is
turned off, it says so, and offers the Copilot models (`GrammarFixer`): what it can't do never goes to Copilot by
itself. The demo makes its corrections up (`GrammarFix.madeUp`), and runs no model.

`--render` draws, in the demo, Reply open, with Fix Grammar's suggestion, once used, with Apple Intelligence turned off
and with a Copilot model chosen; a reply and a status that couldn't be made; a pull request's threads read-only, as for
one that left your lists; then, from lists of their own with them made as the demo makes them, a thread replied to and
resolved, and one set to Won't Fix; and the setting, as Settings shows it (`ThreadChangesPreview`,
`threadChangeRenderings`).

#### Editing and deleting your comments

With **Make Changes in Azure DevOps** on, on an open pull request (`ThreadChanges.canChange`), a comment of yours has
**Edit** and **Delete…**, in a **⋯** menu at the end of its line, in its right-click menu, before its thread's, and as
VoiceOver's actions on it (`CommentLine`): only one whose author is the identity the list was read as (`PRRecord.me`),
and that someone wrote, of type `text` or of none, not a code change's (`ReviewComment.isEditable`); system comments and
deleted ones are never read. **Edit** opens your reply's composer in place of what the comment says
(`ThreadReplyComposer.editing`), the details' one composer in place (`CopilotComposing.edit(_:in:)`), with Fix Grammar,
**✕**, which Esc presses, which closes it and keeps what you wrote, as Reply's does, **Cancel**, which keeps the comment
as it was and forgets what you wrote, and **Save**, which ⌘Return presses. It holds what the comment says as Azure
DevOps keeps it, each mention as the name it shows, as the details named it as they read the thread, by its identities
and the authors of comments they leave out too (`ReviewComment.mentionNames`), and saves those names as mentions again
(`CommentEditing`): a mention whose name isn't known, that two of them share, that the comment says as text too, or that
wouldn't come back as it was, stays as Azure DevOps keeps it, `@<…>`, so that what you leave as it was goes as it was.
What you write is kept as you type (`ThreadChanges.keepEdit`), in memory only, once it says something else than what you
began with, with what the comment said then (`ThreadChanges.EditDraft`), until it's saved or you cancel, which forgets
it, as turning the setting off, Azure DevOps stopping or someone else signing in do. Closed with ✕ or Esc, or as
something else opens, it stays, and opened again, the edit has what you wrote, whatever the comment says now
(`ThreadChanges.startEditing`). Its names go back as the mentions they showed as you began, though the comment changed
meanwhile. Once the comment says something else than it did as you began, as edited in Azure DevOps or in another
window, which a refresh or a read again brings, and something else than what you wrote, your edit says so under its
field, with all of what the comment says now, however long, since that's what Save Anyway replaces
(`CommentChangedNotice`, `ThreadChanges.changedSince`): saved, your edit would replace what it says now, which you
haven't seen, so **Save** is dimmed then, and ⌘Return does nothing. Not while your edit says what you began with, but
for blank lines and spaces at its ends, which saving leaves out (`ThreadChanges.isUnchanged`), as before you change it,
or once you change it back: Save saves nothing then, so your edit follows the comment instead, quietly, beginning again
from what it says now, and Fix Grammar, if it runs for what it said before, stops (`ThreadReplyComposer.followComment`).
VoiceOver hears the notice once for each version of the comment, as it shows, though two windows show it, and once
again as your edit opens again on it (`ThreadChanges.sayChanged`); a Save refused for a version it heard of says only
that your edit wasn't saved. **Start Over** (⌥⌘R) puts what the comment says now in your edit, in place of what you
wrote, and begins again from it (`ThreadChanges.startOver`); **Save Anyway** (⌥⌘Return) saves your edit over the
version it shows, and that one only: it stays chosen though Azure DevOps refuses it, so Save saves it again, but once
the comment changes again, your edit says so again. An edit of yours that may have gone, as one Azure DevOps didn't
answer in time, isn't a change elsewhere, though the thread has it (`EditAttempt`). It tells only what BriefBar has
read: Save doesn't read the comment again first, so an edit made in Azure DevOps since BriefBar last read the pull
request, Save replaces. Saving is a `PATCH` of
what the comment says alone, `content` (`ADOWrite.editComment`), unless it says what you began with, or what the comment
says now, when nothing goes; Azure DevOps answers with the comment as it keeps it, which shows at once in its place
(`ThreadChange.edited`), but never over a later edit of it, as one made elsewhere that a read had before the answer
came, as Azure DevOps dates each edit, then or as the list reads it again (`PRDetails.apply`); with **· Edited** after
when it was written, from its `lastContentUpdatedDate`, once that's a second or more after its `publishedDate`, or, when
the answer doesn't say, its `lastUpdatedDate`, or as you saved it (`ReviewComment.editedAt`). **Delete…** asks first,
under what the comment says, that Azure DevOps deletes it, as you, and that it can't be undone
(`CommentDeleteConfirmation`, `CopilotComposing.deleting(_:in:)`), with **Cancel**, which Esc presses, and **Delete**,
which waits while another change to the thread is on its way, as a status set from its menu or in another window, since
a thread takes one at a time. Deleting is a `DELETE` of the comment, with no body (`ADOWrite.deleteComment`), whose
answer, 200 with nothing, as Azure DevOps' REST reference has it, says it's done. Azure DevOps keeps a deleted comment,
marked `isDeleted`, and deletes its thread once none of its comments is left (the thread's `isDeleted`), as the
reference says, and its own pages show neither: nor does BriefBar, which never read them, so the comment leaves its
thread at once, and the thread leaves the details once it has none left (`PRDetails.apply`). After either, as after a
reply, the pull request is read again, two requests (`PRStore.changed`, `PulseEngine.changed`). While a comment of yours
is open to edit or delete, its thread's comments don't fold, wherever it is among them, though a reply that comes
meanwhile would make it one of those between the first and the latest (`ThreadCard.folded`), and they stay unfolded once
it closes; once the comment leaves its thread, as deleted elsewhere, what was open on it closes, and what went wrong
with it shows on the thread (`ThreadReplyArea.showsInItsComposer`). Saved or canceled, as the composer open, your edit
gives the keyboard's focus back to the comment's ⋯, and so does what confirms you delete it, as you keep the comment;
once a comment you deleted is done with, the thread's Reply takes it, unless a composer opened meanwhile, though it
closed since (`ThreadRefocus`), as Reply does after your reply.

Both go as a reply does: each only when you click, as whom the list was read as when you did, and once while a change
to the thread is on its way (`ThreadChanges.isSending`), which the same pull request's details in two windows share;
called off before it goes as the setting goes off, and settling once it's gone, its thread waiting for it, or doing
nothing as it settles when someone else signed in meanwhile (`ThreadChanges.settling`, `lifetime`). One that may have
been made, as one Azure DevOps didn't answer in time, has its pull request read again; and the same edit goes again
only once its thread, read again first, says the comment doesn't say it (`ThreadChanges.EditAttempt`, a fingerprint of
what it said, `digest`), and the later of what it says and what the list has, which a refresh may bring meanwhile (as
Azure DevOps dates edits, the comment as first written, which it doesn't date, being older than any edit of it:
`ThreadChanges.isLater`), which shows then, isn't something else since you began, for your edit to say so as above (a
read older than the list's tells nothing more), and the deletion only once the thread still has the comment, and the
pull request is still open in your lists: nothing goes while the thread can't be read (`ADOWriteProblem.unconfirmed`).
One the thread says was made shows at once, as the thread has it, over an edit of the comment from before, or the reply
that added it, which the list would otherwise show until a snapshot had them, which none will. One that didn't happen
says why on the thread (`ADOWriteProblem`), or, an
edit, in your edit, which stays open with what you wrote, with **Edit…**, **Try Again** or **Sign In…** when they may
help; a comment Azure DevOps doesn't have anymore has its pull request read again, to show it gone. The list keeps
the change over its refreshes until a snapshot has it, each after those before it, so that the edit of a reply a
snapshot doesn't have yet shows with it; an edit takes the place of the comment's edits before it, and a deletion, of
those and of the reply that added the comment, so that none puts back what it said (`PRStore.adding`,
`PRStore.pending`). The demo makes them up (`DemoThreadChanges.edit`, `delete`), in its made-up data only.

In your reply and your edit, the Mac checks your spelling as you type, in the system's languages, and the right-click
menu suggests words (`spellChecked()`). SwiftUI's `TextEditor` turns its text view's continuous spell checking on only
with autocorrection (`autocorrectionDisabled(false)`), and sets both again each time it updates the editor, as you type:
so a view behind it, as big as it is, finds its text view, the one there (`SpellCheckingProbe`), and keeps off there
what corrects, replaces or substitutes text by itself, autocorrection, text replacement, smart quotes and dashes, which
would change code, links and mentions as you type, and grammar checking, which Fix Grammar does when you ask
(`ProbeView.kept`). Key-value observing tells it at once when SwiftUI, as you type, or the editor's right-click menu's
Substitutions turn one on. As the system's settings of the first four change, `NSSpellChecker` posts a notification,
which each text view hears, and takes the new setting from, without telling key-value observers: so the probe hears them
too, and turns them off again once the text view has (`systemSettingChanges`). Until it has found the text view, SwiftUI
checks and corrects nothing there (`autocorrectionDisabled(true)`); should it find none in a second, in a window, as
with an editor that isn't a text view, the log says so, with nothing of what's written: spelling and autocorrection stay
off there, and text replacement, smart quotes and dashes follow the system's settings. The editor, its focus, its size,
its shortcuts and what you wrote are as they were.

`--render` draws, in the demo, your comment on the first thread that waits on you with its **⋯** menu open (a picture of
it, `MenuPicture`, since `--render` can't draw a menu, which macOS draws in a window of its own), as you edit it, once
it changed since you began, as you delete it, and when it couldn't be deleted; then, from a list of its own with it made
as the demo makes it, the comment edited (`threadChangeRenderings`). The underlines spelling draws don't show in its
pictures, whose windows are offscreen.

#### A pull request's tags

A pull request's tags, which Azure DevOps calls its labels, show under its heading in its details
(`PullRequestTagsRow`), in the order of their names, ignoring letter case and numbers by their value (`PullRequestTag`).
The lists BriefBar reads anyway carry them, leaving them out of a pull request that has none (`ADOTagList`,
`PullRequestTag.listed`); a single pull request's read doesn't, so one your lists don't carry, such as one sent to you
or that you watch, has them read on their own, one request (`PulseEngine.readTags`), only while its details show on a
window's page on screen, as the code its comments are on is: as they come on screen, then ten minutes after they were
read, which details that stay on screen look at every half minute (`TagChanges.follow`, `isDue`), and half a minute
after a read of them failed (`TagChanges.retryAfter`); until then it shows none. Its details follow a pull request that
left your lists while the list still reads it open, as one sent to you in a chat that you're not on once you've seen it,
its tags too; one read closed, or not anymore, stays as it was last read open, but for its tags, and when they were
read, which follow the list's while it still reads it (`PullRequestDetailsStore.followTags`), so those read as they show
do. Azure DevOps stopping calls off the reads of tags under way, as one that waits for the Azure CLI's sign-in, whose
answer then does nothing, and nothing more is read or changed (`TagChanges.stop`). When they were read is the engine's,
on the record of each pull request the latest refresh's lists didn't carry (`PRRecord.tagsReadAt`): a read of its own,
or, for one that left its lists but stays, as one sent to you, its lists' last; so turning the setting off and on, which
forgets what was going on, doesn't hold it up, and an organization whose lists couldn't be read keeps what they carried.
The engine keeps each pull request's tags with when the read they're from started, and a read that started earlier never
replaces them, so a refresh under way that answers after a change doesn't undo it, and a single pull request's read,
which doesn't carry them, leaves them as they were. They're on the pull request's record (`PRRecord.tags`), not on the
pull request, so a change to them doesn't make its pipelines or its details read again.

With **Make Changes in Azure DevOps** on, while the pull request is open in your lists as they are now
(`CopilotSending.isOpen`), not only as its details last saw it, and its tags are known (`TagChanges.canChange`), its
tags have ✕, and Add Tag opens a field that adds one, which is the details' one composer in place
(`CopilotComposing.tags`); otherwise the tag glyph's tooltip, and VoiceOver, say why they can't be changed. Adding one
is a `POST` of its name (`ADOWrite.addTag`); taking one off, a `DELETE` of it, by the project's tag's ID, so a name with
a slash in it is no trouble, with no body (`ADOWrite.removeTag`), whose answer, whether nothing (204), an empty 200 or
JSON, says it's done. What Azure DevOps answers shows at once, the tag as the project spells it, and the engine keeps
it, over any read that started before, then reads the tags again, one request, for anyone else's change meanwhile, in a
task that turning Azure DevOps off calls off, counted as a read of them (`PRStore.changedTags`,
`readTags(afterChanging:to:)`, `PulseEngine.changedTags`); the list keeps the change over a snapshot read before it,
which has the tags as they were, until one has it, or has tags changed since (`PRStore.pending`). A tag the pull request
has already, ignoring letter case, isn't sent. Nothing asks first: after a tag is taken off, **Undo** adds it back, by
its name (`TagChanges.removed`, `undoRemoval`), until the tags change again, you dismiss it, or nothing shows the pull
request, and, for good, once they have it again, as when someone else added it back (`TagChanges.undoable`,
`forgetRestored`); a removal that Azure DevOps answers after nothing shows the pull request anymore offers none. A
change that didn't happen says why under the tags (`ADOWriteProblem`), with **Try Again**, but not when Azure DevOps
refused it, the pull request is closed or the tag isn't there, which trying again can't help, and **Sign In…** when
that's why. One clicked as the pull request was completed or abandoned, or left your lists, goes nowhere and says so, as
a thread's does (`closed`, `notListed`), and what the tags say stays once they can't be changed, with nothing to try
again; when it may have happened all the same, as when Azure DevOps didn't answer in time, or Azure Front Door answered
503 once it took too long, the tags are read again, and, when they can't be yet, as nothing goes out for a while after a
503, as soon as they can be while its details show, half a minute after the read that couldn't, which one that started
before it doesn't cut short, and only by one that started since the change (`TagChanges.readAgain`, `unsure`); one taken
off that Azure DevOps says isn't there is, when the tags read again don't have it, as you wanted. Each change goes in a
task kept by pull request, which turning the setting off, Azure DevOps stopping or someone else signing in calls off
(`TagChanges.forgetAll`): one that hasn't gone, as while it waits for a token, never does, and says nothing. One that
has, as the setting goes off, which Azure DevOps may make all the same, settles: the tags show what Azure DevOps
answered, and are read again after it, as after any change, but nothing more happens, though the setting is on again;
and one that may have been made without saying so, or a tag taken off that Azure DevOps says isn't there, has the tags
read again once it settled, not as the setting goes off, while Azure DevOps may still be making it. As the setting goes
off, a change under way keeps the pull request's tags until it settles: on again, they show it on its way and take no
other change (`TagChanges.settling`), so that its answer, coming late, can't undo a later one. Someone else signing in,
or Azure DevOps stopping, doesn't wait for it: it was the last one's, and does nothing as it settles, whatever Azure
DevOps answers (`TagChanges.lifetime`). It goes only as whom the list was read as when you clicked
(`ADOClient.send(_:as:)`): when someone else signed in to the Azure CLI since, nothing goes, and the tags say so, with
**Sign In…**.

As you type, the field suggests (`TagChoices`) the tags you added in the pull request's project, the latest first, then
those on the pull requests BriefBar read there, the most used first, then by name, but the pull request's own, six at
most: the one that's what you typed, then those whose names start with it, then those with a word that does, then those
that have it anywhere, ignoring letter case; what you typed, when it's none of them nor one the pull request has, is a
new tag, last. The best match is chosen as you type, and with something typed one always is, so Return always adds a row
that shows, but for a tag the pull request has already, when none is and the field says so; as the tags are read again
while the field is open, the same row stays chosen, where it's still offered, or else the best match, and none once the
pull request has the tag typed, as when someone else added it (`TagChoices.chosen`). VoiceOver hears which, and how many
there are, as ↑ and ↓ choose one, as another suggestion is chosen, or what you typed is, as a new tag, or back, and when
the pull request has the tag typed; not again at each key as a new tag grows (`TagChoices.Choice`). ↑ and ↓ choose another; Tab completes the one
chosen in the field, sending nothing, and moves on, as it does anywhere, when there's nothing to complete; Return adds
it; and Esc closes the field (`InlineComposerOpen`). BriefBar remembers the tags you add, by their names, up to 20 for
each project, by its organization and ID, for the 20 projects you added tags in last (`UsedTags`, `ado.usedTags`), until
you turn the setting off or delete Azure DevOps' saved data. It doesn't read Azure DevOps' own list of a project's tags
(`_apis/wit/tags`), which work items share and which can hold many thousands, far more than one request reads in time.
The demo's pull requests have made-up tags (`DemoTags`), and its changes are made up too, in its data only, while it
runs.

`--render` draws, in the demo, the first of your pull requests that needs you with its tags; the field open with what you
typed and its suggestions; a change that couldn't be made; and the tags without the setting (`TagsPreview`,
`tagRenderings`).

#### The code comments are on

A thread on lines of a file shows the code it's on, as its reviewer saw it: in the diff it was made on
(`ThreadCode.span`), before Azure DevOps followed it to later ones, with three lines before and after, the lines
it's on marked, and the removed and added lines among them (`ThreadExcerpt`). `PullRequestCode` reads it, one
reader for each pull request whose details show, with GETs, four at a time: the pull request's updates, the files
the diff it was made on changed, and its file before and after that change, by their object IDs, up to 1 MB each,
each read once for every thread on it, which it compares a line at a time (`LineDiff`): with the fewest lines
removed and added, as Myers' algorithm finds them, up to 2,000 of them; past that, as for a file that changed in
many places, it lines the two versions up at the lines each has only once, as many of those as come in the same
order in both, as a patience diff does, and between those looks for the fewest again (`LineDiff.Comparison`,
`isLinedUp`). And whether the file changed since, from the diff of that update with the latest. `PullRequestCodeStore` asks for a thread's code only
once it comes on screen, as the details scroll, after a moment, so a thread scrolled past isn't read; it calls the
read off when the thread leaves the screen first, once no other view shows it, such as the same pull request's
details in another window. It reads a thread's code only while the window it's in shows its page on screen, the
Pull Requests page or the Sprint page (`sectionVisibilityChanged`, with the window each view is in,
`shownWindow`): once that window is minimized, hidden or covered, what only its threads asked for is called off,
whatever other windows show, and read once it shows them again. What's read is kept in memory only, while
something shows that pull request's details: the panel beside the list, pages over it included, or a page of it
elsewhere, which holds it while it shows (`hold`); once nothing does, it's forgotten. Each pull request's threads
are its own, as Azure DevOps numbers each pull request's threads from 1: one that fades away as the details move
to another doesn't touch the next one's thread of the same number. A thread is read again only on screen, after a
push or a move to another target branch, or when Azure DevOps followed it to other lines; until that's read, it
shows the code it showed. A read that failed in a way reading again may fix, offline, throttled or signed out, is
tried again when the thread comes on screen half a minute later, or at once with **↻**, and so is code read
without whether it changed since, which couldn't be read: it shows meanwhile, and since what was read of it is
kept, reading it again is one request at most; one that can't be read, such as a file that isn't text, longer than
1 MB, or that Azure DevOps doesn't have, says why in a few words (`ThreadCode.sentence`), with ↗ to the thread.

`CodeView` draws code, for the threads and, later, whole files: AppKit's text system, so each row is as tall as
the others, its text selectable across rows and copied without the numbers, and only the rows on screen drawn.
VoiceOver reads it a row at a time from its gutter, a list of its rows, each saying its numbers, how the change
left it, whether the comment is on it, and its text, "Line 88, added, commented: delay *= 2;"
(`ThreadCode.spoken`), then the text, as it's copied, to select. Its gutter numbers each line after the change,
and before it too when lines were removed or the thread is on the code before the change; added lines are green
with +, removed ones red with −, the lines a thread is on in the accent color with a bar, and lines left out in a
run of removed or added ones are a row that says how many (`ThreadCode.rows`). It drops the indentation every line
shares (`ThreadCode.outdented`), tells rows apart by their text's bytes, as the diff does, follows the text size
on windows' pages, and scrolls sideways a gesture that starts sideways, leaving up and down to the details. While
the details are beside the list, **⟷** makes them wide enough for a thread's longest line (`DetailsWidening`).
When the file changed after the comment, it says so, or that it may have, when that couldn't be read though the
pull request changed since, with ↗ to the pull request's Files page at that file, from the update the comment was
made on to the latest (`PRSnapshot.filePageURL`).

#### Its files

Under its comments, the details list the files the pull request's change touched (`PullRequestFilesSection`), read
as they come on screen (`PullRequestFilesStore`): all of the change, the latest update's diff with the base, as Azure
DevOps' Files page shows it, or, once you've looked at the pull request before (`SeenState.seenAt`, as the details
had it before they showed it, `PullRequestDetailsStore.lastLooked`) and an update came after, what changed since the
update you'd seen (`ChangedFiles.lastSeenUpdate`, `ChangeScope`). `PullRequestCode` reads them
(`changedFiles(of:scope:)`), through the same reader as the threads' code, so what one reads the other doesn't read
again, and with the same rules: only for a view in a window that shows its page on screen, called off once none
does, and forgotten once nothing shows the pull request. They go by folder, as the Files page lists them
(`ChangedFiles.folders`, `PullRequestPanel.listsFirst`), a folder whose only content is another folder named with it,
`src/Payments/Retry`, grouped once with the list; each says what happened to it (`FileChange.what`), how many lines
it adds and removes, and how many threads are on it (`PullRequestPanel.Threads.comments(in:)`, for all of them at
once): those Azure DevOps tracks on it, though another file took the path they name, or else, when none of the
change's files has their tracking ID, those on its path, after the change or before it; the open ones counted first,
"1 open comment, waiting on you, and 2 resolved". A file's lines are counted
(`LineCounts`) as its row comes on screen, one file at a time, in the order the rows came, by comparing its two
versions (`PullRequestCode.diff(of:in:of:)`), each read once, by its object ID, up to 1 MB; a row that leaves the
screen before its turn isn't counted, and a file that isn't text, or is longer, says so; a row on screen asks again
every half minute, for a count that failed in a way that may pass. What's counted is kept, by the versions it
compares, for as long as the pull request is: the same file changed the same way, in all of the change and since an
update, is counted once. A file that changed in more places than the diff lines up exactly, as a lock file of
packages can, is counted as it's lined up, and says that's about right (`FileDiff.isLinedUp`,
`LineCounts.isApproximate`), "~+1249 −1249". Their lines are added up once each file is counted, but for those
that aren't text, and not while one that is text can't be (`PullRequestFilesStore.totals(of:in:)`); about right when
one is.

A file opens in place of the details' parts (`PullRequestFilePage`, `PullRequestDetailsStore.file`), the header's
trail saying so, `!4102 › PaymentsClient.cs`, or `Bug 5110 › !4091 › Rounding.cs` on a pull request's page over a
work item's details; **‹**, **⌘[** or Esc go back to the details, at its row (`Place.file`), or their Files once no
row is its, as after a push took it out of the change, or at the thread it
opened from in their comments, whose file's heading, or its menu, opens it at that thread (`ChangedFileOpener`): in
all of the change, which has it whatever the Files show (`OpenFile.scope`), and on the file Azure DevOps tracks it on
(`ChangedFiles.file(of:)`), though another file took the path it names since; and it follows the file it shows
to the path a push moved it to (`PullRequestDetailsStore.follow(file:)`). Its
diff is the two versions compared a line at a time (`LineDiff`), its changes with three lines around each, and all
the lines its threads are on with three around them, the rest folded, to unfold twenty lines at a time, up from the
code below a fold or down from the code above it, or all of it (`DiffLayout`). A thread shows under the line it ends on
(`FileDiff.row(of:in:)`): where Azure DevOps followed it to, or else where it was made, when that's the version the
diff shows after the change, or, before it, the same diff; its lines on that side marked in the accent color
(`FileDiff.markedRows(of:in:)`). Those on the whole
file, and those on lines of a version it doesn't show, as one made on an earlier update that Azure DevOps didn't follow
since, show above it, the latter with the code they were made on, as in the comments, as do all its threads when its
diff can't show; resolved ones fold to a line. A file that changed in more places than the diff lines up exactly says
so above its diff. Its code is drawn by `CodeView`, two hundred lines to a view in a lazy stack, so that only those on screen are laid
out, each with room for the file's longest number, so the code lines up from one part to the next. **‹** and **›**,
or ⌥⌘↑ and ⌥⌘↓, go to the files before and after it, and ⌃⌘↑ and ⌃⌘↓ through its open threads, as it shows them,
then on to another file's (`PullRequestPanel.Threads.openOnFiles(of:)`), at its first or last as that one's page shows
them once its diff shows, or can't (`OpenFile.comment`): from a toolbar that's the lazy stack's pinned header, so it
stays at the top as the diff scrolls. While the details are beside the list, **⤢** asks the page for all of it
(`DetailsFillsPageKey`): the details then cover the list, as in a narrow window, without being made again, so nothing
in them starts over, until the file's page goes or **⤡**; the details remember it for their files' pages until they
close. A diff is read as the page shows it, asked for again every half minute while it shows, for one that failed in a
way that may pass, and called off as it goes before it's read; the last few read are kept, besides those that show. ↗
opens the file on the pull request's Files page, with what that change changed in it (`ChangedFiles.filePageURL`).

#### Its builds

One of a pull request's builds that failed, or is still running or queued, opens under its row with a click, or Space
(`PullRequestPanel.CheckLine.canInvestigate`); one that passed, expired or hasn't run, a status check, and the pipelines
after a merge, which built the target branch rather than the pull request, don't. A place in the details opens its build
too, by its run: **Build failed** in What's Left leads to the first required build that failed and can be opened
(`PullRequestPanel.build(openedBy:)`); a run on the Pipelines page leads to that run; and a failing pull request opened
from elsewhere leads to the first of its builds and checks that failed (`Place.about`), which opens when it's a build.
What's Left's other items about builds and checks, such as **Build passed**, only scroll to them. Only then is its run
read (`BuildInvestigationStore`, through `BuildInvestigator` and `BuildInvestigationReader`), with the requests in the
table above: its run first, then, at once, its timeline, its logs, its test runs, the pipeline's runs on the pull
request and its latest finished ones on the target branch, then the end of the failed step's log and the failed tests of
its first test runs with failures: ten requests, and one more for each hundred test runs past the first hundred, up to
five hundred. What was read is kept in memory, by run, for the last twenty runs opened, until someone else signs in to
the Azure CLI or Azure DevOps is turned off, which stops the reads under way too, even those it let go of when someone
else signed in (`BuildInvestigator.stop`). A read nobody waits for anymore, as the details close or show another pull
request, is called off, unless someone else asks for the run meanwhile (`BuildInvestigator.giveUp`), and so is a look at
a run kept from before, unless someone else shares it, and whoever waited for it gets nothing, not what's kept
(`giveUpLook`); and as someone else signs in, so are the reads and looks under way, and whoever waits for them, or for a
look at whether a run kept from before ran again, gets nothing read as the last one (`forget`). It's used for ten
minutes, or half a minute while the run is still going, unless its check says the run got further since, as when it
started or finished (`PipelineRun.Phase`): opening it again, which always asks the investigator, within that time reads
only the run, to tell whether it ran again since, which reads it all again, or nothing while it's going; what was read
before shows meanwhile, for the builds still open and the last five that folded. Something that couldn't be read isn't
kept, and says so, and a run that's gone, or that you can't read any more, lets go of what was read of it, as does one
that ran again since, as a look at it or its check says, when it can't be read again (`BuildInvestigator.RunReplaced`);
**Read Again**, beside when it was read, reads it anew. So does a change of its check, as the list reads it, such as a
run that finished or runs again under the same ID; and a push or a retarget of its pull request, or Azure DevOps merging
it again as its target moves, asks the investigator again, which says again whether the run built the latest commit, or
reads it for the new target branch: at once while it's open, or as it opens again (`BuildInvestigationStore.Stamp`). The
investigator shares a read under way with whoever asks for the run meanwhile, even to read it anew, so a read asked for
then waits for it, and starts after, unless what's being read is what's asked for by then, as when a pull request is
retargeted and back; one that comes back with the run not as far along as its check says by then, as when it finished
meanwhile, is read again, once; and one that had read the run before they asked, and found it finished, is checked with
a look at the run, which reads it again if it ran again since. Only one pull request's builds are open at a time,
wherever its details show, beside the list or as a page over a work item's or another pull request's: opening one of
another's folds them, and so do the details beside the list showing another pull request, or closing, for the one they
showed; what shows of them goes, and so does what shows of a run its builds and checks don't list any more, such as one
a newer run replaced. It shows, from what was read (`BuildInvestigationPanel.swift`): its stages, as the Pipelines page
draws them (`StageFlow`); where it failed, from its stage to its task, without a name said twice in a row
(`failurePlace`), or what it does while it's going (`progress`); whether it's the change's doing, the comparison's hints
(`BuildHint`), each a sentence in its state's color, orange for an older commit or a pass on the same commit before, red
when the target branch fails too, green when it passes, each but the first opening the run it names, and "may be flaky"
only for a pass on the very same commit; while Send Work to Copilot is on, what Copilot does about it, and **✨ Explain
the Failure** and **Fix** for one that failed ([About a failed build](#about-a-failed-build)); **Open Run**, and when it
was read; its errors, each with where it is, unless its message starts with that very place, as a compiler writes it,
its code, unless its message names it, and its step, unless it's the one that failed; how its tests went
(`BuildTests.summary`), which, when they couldn't all be read, says how many failed at least, or that no failures are
known rather than that none failed, and the first that failed, each with its class, how long it ran, its message, its
first six lines with **Show More** for the rest, and, when you ask, its stack trace, with **Open Tests**; and the last
20 lines of the failed step's log, numbered, errors red, warnings orange and commands blue, in one text you can select
across and scroll sideways, all 200 that were read with **Show All**, and **Open Log** for the rest.

#### Its merge conflicts

While Azure DevOps says a pull request has merge conflicts (its `mergeStatus`, `PullRequest.hasConflicts`), and it's
open, its details list them under **What's Left** (`PullRequestConflictsSection`), whose **Merge conflicts** leads there
(`PullRequestPanel.Section.conflicts`, `Place.of`), as does the bar of fixes ready to push for the conflicts Copilot
resolved; once it has none, they go, and a place there goes to the details' top. Which files conflict, and how, is read
with one GET (`MergeConflicts.read`, the preview API `pullRequests/{id}/conflicts`), a page of a hundred, more only
for more, up to ten pages, stopping at a page that brings nothing new, as from a server that answers with the same page
whatever it's asked, those it doesn't number told apart by their paths, byte for byte, as Git tells paths apart
(`GitPath`). Past ten full pages, or after a full page that brought nothing new, there may be more: the details then
say at least how many files conflict, and the prompts that there may be more (`MergeConflicts.isComplete`). They're read
as the details show it in a window that shows its page on screen, as for the code comments are on
(`PullRequestConflictsStore`, which reads only as `PullRequestCodeStore` lets the details read), and again once
its branch or its target moves (`PullRequestFilesStore.Head`). Once that window is minimized, hidden or covered, a read
under way that only it asked for is called off, to be read when it shows them again. What's read is kept in memory
only, while something shows that pull request, and forgotten once nothing does, or someone else signs in to the Azure
CLI. A read that failed in a way reading again may fix, offline, throttled or signed out, is tried again half a minute
later while they show, or at once with **↻**; one Azure DevOps doesn't have, or you can't read, says so. Each file says
what each branch did to it (`MergeConflict.how`), from the type of conflict Azure DevOps names, by name or by number:
**Changed on both branches** (`editEdit`), **Added on both branches** (`addAdd`), **Changed on rename-order-status,
deleted on main** (`editDelete`) and the other way round (`deleteEdit`), and the renames, with the other path each
branch gave the file, by its name in the same folder, folders compared byte for byte, or else from the top of the
repository: **Renamed to
order-statuses.md on rename-order-status, and to docs/orders/states.md on main** (`rename1to2`), and so on; one someone
resolved in Azure DevOps, which hasn't committed the merge yet, says so. They're in the order a change lists its files
(`PullRequestPanel.listsFirst`). A click opens what the pull request changed in the file, its page in the details, at
the path the pull request has it at (`pathInPullRequest`), as from **Files**, and back comes back to them; a folder on
the pull request's branch, where the target has a file (`directoryFile`), has no changes of its own, and a file in a
folder that's a file on the other branch (`directoryChild`) may be on the target's side alone, so they open the pull
request's files in Azure DevOps there instead, with **↗** in place of **›** (`showsInAzureDevOps`). **↗** opens
the pull request in Azure DevOps, where they can be resolved.

With Send Work to Copilot on, what Copilot does about them shows under them, as on a thread (`CopilotWork`, for
`PullRequestPart.conflicts`), with **✨ Explain** and, on your own pull request, **Resolve**, which open the composer in
place ([below](#about-its-conflicts)).

### What counts as new

Azure DevOps has no read or unread state for pull requests, so BriefBar keeps its own
(`SeenState`): activity up to a pull request's cutoff counts as seen. The cutoff is when you last
opened the pull request from BriefBar, or showed its details in the window (or clicked **Mark as
Seen**), or, if that's earlier, three days before BriefBar first ran. Each account you sign in to the
Azure CLI with has its own, since two accounts can see the same pull request: switching back to an
account picks up where it left off, and nothing from the other account is announced.

After the cutoff, these need you:

- a comment by someone else (not a build service or bot) in a thread you've commented in, after your
  last comment there: a **reply**;
- a comment that @mentions you: a **mention**;
- on your pull request, a comment by someone else in a thread you haven't joined: a **comment**;
- a reviewer's "waiting for author" or "rejected" vote on your pull request, while it still stands
  and you haven't pushed since;
- on a pull request you review: being added as a reviewer (or the draft being published) when you
  haven't voted yet, and new commits since your vote.

Approvals are news too: they're announced, but they don't need you.

### What still waits on you

Seeing a comment doesn't answer it. A **reply**, **mention** or **comment** that needed you keeps the
pull request in **Needs You** once you've seen it, for as long as it waits on you: its thread is still
active (or pending), and you haven't commented in it since. The list marks only what's new, with a dot,
and says "3 replies" rather than "3 new replies" once you've seen them; what's new names the reason when
there's both. It's counted in the menu bar like the rest of Needs You, but never announced again, nor
in **Answered** when you then answer it: the pull request just goes back to its usual group.

It stops waiting on you when:

- you reply in its thread, or the thread is resolved (fixed, won't fix, closed or by design);
- you choose **Remove from Needs You** in the pull request's menu (right-click it, or **Actions** in the
  window), or a task that takes care of its comments, **Fix Comments** or **Push & Reply**, starts in
  Copilot. Each pull request has a second cutoff for this (`SeenState.dismissedAt`), which sees it too:
  for **Remove from Needs You**, the newest thing the list showed; for Copilot, the last comment that
  waited on you in the threads whose entries are still in the prompt you send, as they were when
  BriefBar wrote it, opening the composer (`CommentHandOff`). An entry is still there while its own line
  is, such as `1. src/Cart.cs, line 12 (thread 11)`: the prompt quotes comments word for word, each on
  an indented line, so one that names another thread doesn't count, and neither does a line in a fence,
  such as one of a suggested change or of an earlier answer, nor one after a fence you add as you edit the
  prompt: entries are read only before the first line that may open a fence, as CommonMark reads one in a
  list or a quote, or as a model may read one. A prompt lists its entries before anything it fences, and
  nothing others wrote starts a fence in it, so how a fence is closed, or which list it's in, doesn't
  matter; the worst a fence you add before them does is keep the threads after it on Needs You. An entry
  counts unindented, as the prompt writes it (`PullRequestPrompt.entryLines`). A comment that came after, while you
  checked the prompt, say, isn't handed off, and neither is one in a thread whose entry isn't there,
  beyond the 30 it lists at most or deleted before you sent it, nor one in a thread reopened meanwhile.
  Since there's one cutoff, it then stops before the first comment that waits on you when the task
  starts, as BriefBar last read the pull request, and wasn't handed off: one in a thread answered or
  resolved meanwhile doesn't hold it back, nor one in a thread its account has marked as read, as the
  marks are then. If BriefBar doesn't have the pull request then, it goes by the prompt as it was
  written, with the marks as they are then. They leave the Needs You of the account signed in to the
  Azure CLI when the prompt was written, even if another has signed in since: that account's seen state
  keeps it for when it signs in again. What comes after needs you again, as new;
- you mark its thread as read in the pull request's details: up to the thread's latest comment as they show it,
  whatever its status, seen or not (`SeenState.readThreads`, by pull request and thread, which `PRClassifier.snapshot`
  takes as `read`), so a comment after it needs you again, as new. It's kept for the account signed in now, whose list
  it's in, as a task's hand-off is (`AppSettings.markRead(_:of:upTo:for:sentInChat:)`): another account's Needs You
  keeps it. It's BriefBar's own, as what you've seen is: nothing goes to Azure DevOps. The command line and agents
  leave out what you marked too;
- the pull request has had no activity for as long as **Idle After No Activity For** says (two weeks
  by default): it's idle, as it would be otherwise. Something new still needs you.

The rest don't wait like that once you've seen them: a review request is in **To Review**, new commits
and a vote that wants changes leave the pull request in its usual group, and a link someone sent you
stops needing you. So **Mark as Seen** sees everything in Needs You, but keeps the comments that wait on
you there. A comment from before the three days before BriefBar first ran never needs you. What you
take off Needs You, and the threads you mark as read, are kept as what you've seen is: in the preferences, with each
account, except for pull requests listed only because someone sent them to you, kept in memory only. They're forgotten
with when you last looked at the pull request, never before (`SeenState.pruned`): once it's no longer listed and you
last looked at it two months ago or more.

### Answered

Each of those can also be answered in Azure DevOps (`PRClassifier.answers`): a reply or mention by
your comment after it in the same thread (on your pull request, any comment); a review request by
your vote; new commits since your vote by voting again; a vote that wanted changes on your pull
request by your push; and a link someone sent you by your vote, your comment or, on your pull
request, your push. Voting on a pull request you weren't asked to review adds you as a reviewer
yourself, which doesn't count as a request.

When something that needed you after the cutoff has been answered in the last day, the pull request
is in **Answered**, with what you did ("You approved") and what it answered ("Dana Whitfield sent
this in Teams"), unless it's failing, ready to complete or to review. It isn't counted in the menu
bar, announced, or in the brief. Once no popover or window page shows the pull requests anymore,
each pull request one of them showed in Answered is marked seen up to when you answered it, not up to
the time it closed, so anything that came later still counts as new. Widgets don't count as seeing it.

### Watching a pull request

**Watch a Pull Request…** takes a pull request's link, and keeps it, as a link, in the preferences
(`ado.watchedPullRequests`): it's your choice, like your organizations. BriefBar reads it by its ID with
the pull requests sent in chats, and its details as it does every pull request's. One you're not on is
listed as a review, under **To Review** as **Watching** (`PRRecord.watched()`), with its replies and
mentions; one you are on is listed as it is, and a review you declined, which isn't listed otherwise, is in **Idle**.
What you've seen of it is kept in the preferences, as for
your own. Once it's completed or abandoned, or can't be found or read anymore, BriefBar stops watching
it (`PulseSnapshot.closedLinks`); a failure that may pass doesn't count. The command line lists the ones
the app watches too. Azure DevOps ignores the letter case of an organization's name, and so does BriefBar
(`PRKey`, `SeenState.name(of:)`): a link that spells it differently is to the pull request in your lists,
listed once, as one you watch, and what you've seen of it is the same however it's spelled.

### Pipelines after your merges

When a pull request of yours completes, Azure DevOps reports the commit that merged it
(`lastMergeCommit`). For as long as Done keeps the pull request (**Keep Done For**), BriefBar follows
the runs of the pipelines that build it: its target branch's runs on that commit, except scheduled
ones, which only happened to pick it up; the runs those started through a pipeline-completion or
resource trigger, such as a deployment; and so on. It looks for them every refresh for half an hour
after the merge, since a batched CI can wait before it starts, while one of them hasn't finished, and
for a quarter of an hour after the last one did, in case it starts another; then it stops. Each
pipeline's latest run counts: a run retried, or queued again, replaces the one before. While a run
runs, its timeline is read every refresh, for its stages and whether one waits for an approval or a
check, and once more when it finishes, for where it failed (`MergeChain`, `MergeSummary`).

Together they decide what the pull request's row says:

- **Failing**, as **Failed after merge**, when a pipeline's latest run failed, with where and its first
  error; the row and its notification open the run.
- **Waiting for approval**, in Done, while a stage of one waits for an approval or a check.
- In Done, how many are still running, and then that they passed, or, when one was canceled and none
  failed, that it was: "its pipeline was canceled", or which one, such as "“shop-web CD” was canceled".

While they run or wait, the pull request stays in Done even once you've opened it; once they've all
finished, passed or canceled, it leaves Done as before, when you've seen it. A notification says when one
fails, when one starts waiting for an approval, and when they've all finished after running: that they
passed, or that one was canceled, which opens that run. What happened before BriefBar started isn't
announced. The Pipelines page lists them under **After Your Merges**, above the pipelines you pin.
**Follow Pipelines After You Merge** turns it off, and BriefBar then forgets the runs it found.

### Pull requests sent in chats

When you turn on **Pull Requests Sent in Chats**, BriefBar reads Notification Center's database,
`~/Library/Group Containers/group.com.apple.usernoted/db2/db`, which keeps the notifications every app
has posted (about the latest hundred per app; for Teams, a couple of days). It's off by default, and
as you turn it on, in Settings › Pull Requests, it says what it reads.

- It reads through `NotificationCenterDB`, the reader Teams uses, asking for every app's
  notifications rather than one app's. It opens the database with a read-only SQLite connection, for
  a short read each time, and never changes it. Like any SQLite reader, it takes brief shared locks
  and updates SQLite's shared-memory index (`db-shm`) while it reads; neither changes any
  notification. It reads it when you turn the setting on, whenever the database's write-ahead log
  changes (watched with kqueue, so a new message shows within a second), once more a second after
  that read, for a change SQLite hadn't let readers see yet, when you open the pull requests, and
  once a minute.
- Each notification's title, subtitle and text are searched for links to pull requests:
  `dev.azure.com/{org}/{project}/_git/{repo}/pullrequest/{id}` and the older
  `{org}.visualstudio.com/…/pullrequest/{id}`.
- They're searched for pull requests' titles too, as Azure DevOps titles a pull request's page,
  "Pull request 4217: Retry uploads with backoff": "pull request", its number and a colon, in any case
  (`PullRequestLink.titles`). That's all that Teams' notification has of a link pasted with its page's
  title. A number the same notification also links counts once, as the link, whichever came first: one it
  linked before its app put another message in its place stays that link, and one listed by its title
  becomes the link once the notification links it (`ChatLinkState.merge`). A title doesn't say which
  organization, project or repository the pull request is in, so it counts as a link to that number in
  the organization you watch, only while **Organizations** has just one (`PullRequestMention`), and is
  read there by its number, as a link is; with several, or none, it isn't listed.
- As a title is easily mentioned in passing, "Pull request 123: … was merged", a model reads its
  message first, unless **Check Titles** is off (`ado.chatLinks.check`): Apple Intelligence, on this
  Mac, by default, or a model through Copilot, from those summaries offer. It's asked whether the
  message asks you to review a pull request it names (`ReviewRequestCheck`), with the message quoted
  in a fence nothing in it closes, told to judge it and do nothing it says, and to answer yes or no. A
  message with only pull requests in it counts as asking, as links alone do. Only a no leaves
  the pull request out: any other answer, a model that fails, or Apple Intelligence that can't run or
  is turned off, lists it, and what Apple Intelligence can't check never goes to Copilot instead. Until
  the answer comes, the pull request isn't listed, or read in Azure DevOps; one already listed stays
  meanwhile. Messages are asked about one at a time, in the order they came, and each only once,
  however many pull requests it names (`ReviewRequestChecker`); one whose notification goes, or whose
  pull requests can't be listed any more, before its turn isn't asked about, and nor is any while
  BriefBar can't read Notification Center. The answers are kept in memory, each with a fingerprint of
  its message (a SHA-256 digest), never the message, until you choose another model, turn the setting
  off or quit, and then each message of the past week that Notification Center still has is asked
  about again. Links are never checked, and with **Off**, every title is listed.
- Through Copilot, `CopilotSummarizer` runs the CLI as it does for a summary, with no tools, in the same
  folder, with the instructions and the message in its prompt, in a session named "BriefBar review
  check": a premium request for each message, by itself, as it comes, and again after BriefBar
  restarts. The CLI keeps each run as a session, as it keeps every session, in `~/.copilot`, where any
  program running as you can read it: so with a Copilot model chosen, the messages it checks are there,
  out of Full Disk Access's protection. With Apple Intelligence, the message stays on this Mac.
- In Teams, only chat messages count: the notification has a reply box and names a chat. Channel
  posts and reactions don't. The sender is the title in a 1:1 chat and comes before the colon in a
  group chat. In other apps, the title is taken as the sender.
- Emails from Azure DevOps itself, and BriefBar's and ADO Pulse's own notifications, are skipped.
- It keeps only the link, the app, the sender, the time and, for Teams, the chat and message IDs (to
  open the message). Never the message itself, but one that names a pull request only by its title,
  for its check, while Notification Center has it (`PullRequestMention`). Links are kept in memory
  only, for at most two weeks,
  and forgotten when you turn the setting off, or Azure DevOps. So is what you've seen of the pull
  requests listed only because of a link, what you've taken off Needs You there, and the threads you
  marked as read there. None of it goes to
  BriefBar's preferences or to disk, where any program running as you could read it: only what you've
  seen of your own pull requests, taken off Needs You and marked as read there, is in the preferences. Builds from before the
  first release did keep the links there (`ado.chatLinks`), so at
  launch BriefBar removes them. What those builds saved of which of those pull requests you'd seen
  leaves the preferences once they're listed again, and otherwise two months after you last saw
  them, as for any pull request no longer listed.
- So after BriefBar restarts, it finds again only the links whose notifications Notification Center
  still has (for Teams, about a couple of days' worth), and a pull request you'd seen, but not voted
  or commented on since the message, needs you again.
- The command line never has them: Azure DevOps' part of `--dump`, `--json` and `--watch` leaves out
  pull requests sent in chats, and `--chats` lists the links that Notification Center has, and the
  pull requests it names by their titles, without asking a model, with the Full Disk Access of
  whoever runs it.
- Only the app itself is given Notification Center for them (`ChatReading` in `AzureDevOpsUI`). What
  the pull requests' store reads it through is inert unless the app passes it, so `--render`, the
  demo and the tests read nothing there, and ask for no Full Disk Access for it, even with the
  setting on. The log says when BriefBar starts and stops looking, how many links it found only
  as private data, and that a message couldn't be checked, without the message.

A pull request that isn't in your lists (you're not its author or a reviewer) is read with a GET by
its ID, and listed only while the link needs you. A link needs you until you open the pull request
from BriefBar, vote or comment on it after the message (or push to it, if it's yours), it closes,
or a week passes. Once you've voted or commented, it's in **Answered** until you've seen that.
Links aren't announced: the app they came in already did. Right-click one to open the message in
Teams, or to bring the app it came in forward.

macOS protects that database, so this needs Full Disk Access: the same access Teams uses, granted
once to all of BriefBar. Azure DevOps registers for it only while the setting is on, and the
window that walks you through it opens when you turn the setting on without it. `--demo` never
reads Notification Center: its links are made up. `BRIEFBAR_CHAT_LINKS_DB` points it at a copy of
the database instead, which needs no access. How the access survives rebuilds and updates is in
[Signing](#signing).

### Your sprint and pipelines

The Sprint and Pipelines sections read Azure DevOps only while something shows them on screen: a
window's page while the window is open, not minimized and not hidden behind other windows; a widget
that isn't covered by windows; a menu-bar item that shows them, or its list. [My Work](#my-work) shows
the sprint too, while it shows + Sprint Tasks or + All My Tasks with Show Links on. Each of those tells the
source when it starts and stops showing a section (`sectionVisibilityChanged`). Then they refresh as
often as the pull requests (the **Refresh** setting), and right away when they come on screen with data
more than half a refresh old. A refresh under way when they go off screen stops before its next request.
They back off when Azure DevOps can't be read, and honor `Retry-After`, like the pull requests, with the
same client and sign-in; when you sign in to the Azure CLI as someone else, they start over with what
that account can read. They start in windows only, hidden in the menu bar and in widgets. All GETs:

| Request | When | Provides |
|---|---|---|
| `_apis/teams?$mine=true` | every six hours while the sprint shows | your teams, in every project |
| `{project}/{team}/_apis/work/teamsettings/iterations?$timeframe=current` | every hour, and once per team to find one with a sprint today | the team's current sprint and its dates |
| `{project}/{team}/_apis/work/backlogconfiguration` | once per team | which work item types are tasks, which are features and epics (its portfolio backlogs'), and each type's states with their categories, which a work item's state menu offers with Make Changes in Azure DevOps on |
| `{project}/{team}/_apis/work/teamsettings/iterations/{id}/workitems` | every refresh | the sprint's work items, and which task is under which story or bug |
| `_apis/wit/workitems?ids=…&fields=…` | every refresh, 200 work items a request | their type, title, state, who has them, hours left and backlog order |
| `{project}/_apis/work/predefinedqueries/AssignedToMe?includeCompleted=false&$top=500` | every refresh, only while My Work shows + Sprint Tasks or + All My Tasks, or a window's Sprint page shows All My Open Work | the work items assigned to you in the team's project, by ID, in any sprint or none, done ones left out |
| `_apis/wit/workitems?ids=…&fields=…` | with it, 200 work items a request, for those the sprint's board doesn't have | the same, with the iteration each is in |
| `{project}/{team}/_apis/work/teamsettings/iterations` | every hour while a window shows the Sprint page; and only with Make Changes in Azure DevOps on, as you move a task or bug of yours to the team's next sprint, unless it found that sprint within the hour | the team's sprints, past, current and future, with their dates, kept in memory only, for the page's title menu and **‹ ›**, and for the one after the current one ([Moving a task to a sprint](#moving-a-task-to-a-sprint)) |
| `{project}/{team}/_apis/work/teamsettings/iterations/{id}/workitems`, then `_apis/wit/workitems?ids=…&fields=…` | every refresh, while a window's Sprint page shows another of the team's sprints, 200 work items a request | that sprint's work items, as for the current one |
| `_apis/wit/workitems?ids=…&$expand=relations`, then `_apis/wit/workitems?ids=…&fields=…` | every refresh, while a window's Sprint page shows All My Open Work, after your work outside the sprint, 200 work items a request | the stories and bugs your open tasks are under, with all their fields and links, and every work item under them, wherever it is, with the iteration each is in, kept in memory only |
| `_apis/wit/workitems/{id}?$expand=relations` | when you open a work item's details, unless they were read less than a minute ago; and again when the sprint, or for one outside it My Work's read of your work there, shows it changed, or no longer has it, while they show | all its fields, its links, attachments and web pages, and which of its long text fields are Markdown |
| `{project}/_apis/wit/workItems/{id}/comments?$top=50&order=desc&$expand=renderedText` | with it | its latest 50 comments, as written and as HTML, and how many it has |
| `_apis/wit/workitems?ids=…&fields=…` | with it, for a work item that links to others: one request, for up to 200 | what the work items it links to are, and where they stand |
| `{project}/_apis/build/builds?definitions=…&maxBuildsPerDefinition=12` | every refresh: one per project (and branch) for all its pinned pipelines | their recent runs |
| `{project}/_apis/build/builds?repositoryId=…&branchName=refs/pull/{id}/merge` | every refresh while pipelines are visible: one per active PR you authored | its latest validation runs, up to 200 |
| `{project}/_apis/build/builds/{id}/timeline` | every refresh for a latest run in progress, once when it finishes (again if it's retried); up to six a refresh | its stages, and where it failed |
| `{project}/_apis/build/definitions?name=*…*` | when you search in **Add Pipeline** | pipelines to pin |
| `{project}/_apis/build/definitions?definitionIds=…` | when you search for a number in **Add Pipeline**, alongside the name search | the pipeline with that number, first |
| `{project}/_apis/build/definitions/{id}`, `{project}/_apis/build/builds/{id}` | when you paste a link to a pipeline, or to a run, in **Add Pipeline** | the pipeline it's to, and a run's branch |
| `_apis/projects` | when you open **Add Pipeline** | the projects to search in |

**Which sprint.** The first time, BriefBar looks through your teams (up to 25) for one with a sprint
going on today, and when several have one, picks the team with the most work assigned to you. It
keeps that team until you choose another. Organizations whose teams couldn't be read are named beside
the sprint, with why, so the team picker's gaps are explained. Azure DevOps keeps calling a team's last sprint "current"
after it's over, when the team stops planning sprints, so a sprint counts only while today is one of
its days: its first and last days are dates, which Azure DevOps keeps in UTC, and today is the day
it is on your Mac.

**Another sprint.** The Sprint page's title is a menu (`PageHeader`'s title menu, `SprintTitleMenu`): **All My Open
Work**, then the team's sprints, the latest at the top: the three to come soonest, the one going on, the four before it,
and the rest under **Earlier Sprints** (`TeamSprintList.sections`), each with its dates. They're those Azure DevOps
lists for the team, past, current and future (`ADOEndpoint.teamIterations`), read with one GET as a window's page comes
on screen, again every hour while one shows it, and kept in memory only (`SprintEngine.setPage`, `readSprintList`);
until they are, the menu says they're being read, or why they couldn't be, as do **‹ ›**' tips, and they're read again
each refresh (`SprintSnapshot.sprintsProblem`, `SprintPageText.sprintsUnknown`). They're in the order they come: by
their first days, those without dates as Azure DevOps lists them, any it says the team is past first, the others last
(`TeamSprintList`). **‹ ›** after the title, and ⌥⌘← ⌥⌘→, show the one before or after the one shown; with none going
on, the last that started before today, or the first to start after it, those without dates where Azure DevOps says the
team is, past them or not (`TeamSprintList.before`, `after`, `laterFrom`, `SprintStepper`). Another sprint's board is
read as the current one's, with two requests and one more per 200 work items, each refresh while a window shows it
(`PageReads.sprint`, `readBrowsed`), one you chose since taking nothing of a read that was under way; it shows as the
current one does, its summary saying it's over, with a full gray ring, or how many days until it starts
(`SprintPageText.timeHeadline`), and its work items' details and states work as the current sprint's do, a change of
state going from the newest copy BriefBar read of one (`SprintStore.pageItem`, `StateChanges.item`). Which sprint shows
is the page's own, in memory only (`SprintStore.pageShows`), as the team's sprints have it each time they're read,
renamed or given other days since you chose it: the one going on once BriefBar starts again, you choose another team,
someone else signs in, or the one chosen becomes the one going on; the sidebar, the widgets, the menu bar, My Work, the
agents' tools and the command line keep to the one going on. **Back to Sprint 42**, in the header's controls, brings it
back.

**All My Open Work** shows your open tasks and bugs in every sprint of the team's project, and in none (`AllMyWork`):
those the sprint's board has that are yours and not done (`SprintBoard.myWork`), and those outside it, through Azure
DevOps' Assigned to me query, as My Work reads them (`OutsideWork`, which the page wants read, with their pull requests,
as + All My Tasks does, while it shows it); and, after them, each refresh, the stories and bugs your tasks are under,
with all their fields and links, which list what's under them, then those work items, wherever they are, 200 a request
(`readStories`, `StoryTasks`). It waits for both before it shows. Your work goes by its iteration: the sprint going on
first, then each sprint that's over, the latest first, then each to come, the soonest first, by the team's sprints'
days, or, for one without, where it comes among them, or by its name beside the sprint going on, as the Board orders
them; iterations whose days aren't known; then the project's own, **No Sprint**. In each, a card for each story or bug
your tasks are under, as the board has it, else as read for them, with yours in it; one for each bug of yours, which is
its own work, and each story of yours without tasks; and one for the tasks under no story known. A story none of whose
open tasks is anyone else's, as what's under it was read and the board has it, whichever changed last of each, lists its
closed tasks too, crossed out, and how many of its tasks are done, which shows only once a card lists some done. Removed
ones never show, nor do done ones otherwise. Its summary counts yours in progress and to do, the hours left, and where
they are, what's in sprints that are over in orange, and what's in iterations whose days aren't known as in other
sprints, apart from those to come (`AllMyWorkHero`, `SprintPageText.places`).

**The board.** The sprint's work items come with their hierarchy: each story or bug, with the tasks
under it. Which types are tasks comes from the team's settings (a team can track bugs as tasks),
and each state's category (to do, in progress, resolved, done or removed) too, whatever the process
calls its states; without them, Task is the task type and the categories are guessed from the
states' names. Removed work items aren't shown. Stories and bugs are in backlog order, in **In
Progress** when they're in progress or any of their tasks has started or is done (stories aren't
always moved along), **Not Started** otherwise, and **Done** once they're done. Tasks whose story
isn't in the sprint are together in a card of their own. **Just Mine** keeps your stories and bugs,
with all their tasks, and your tasks under anyone else's. Your work, in the summary, the sidebar, the
widget and the menu bar, is your tasks, and your stories and bugs without tasks, that aren't done.

**A work item's details.** A click on a story, bug or task shows its details beside the board, or over
it when the page is narrower than 700 points (`WorkItemDetailsStore`, `WorkItemDetailsPanel`): what
the sprint knows of it at once, then what's read of it (`WorkItemDetailsReader`). Beside the board,
they're 40% of the page, from 330 to 480 points, until you drag their left edge
(`DetailsLayout`): then they're as wide as you made them, from 330 points to as wide as
leaves the board the room it has on a 700-point page, and the width is kept in the preferences
(`ado.sprintDetailsWidth`) until a double-click on the edge brings back the usual one. The work item
comes with all its fields and its links, and its comments at the same time, through its project: when the
sprint doesn't know its project, its comments are read after it, and when it moved to another
project, they're read again through that one. Then one request reads what the work items it links to
are. A work item that can't be read says why, with **Sign In…** when that's the reason; comments that
can't be read leave the rest. Its long text fields come as HTML, or as Markdown for those switched to
it (`multilineFieldsFormat`), and its comments as HTML too (`renderedText`). BriefBar draws them itself
(`RichText`, `RichTextView`), without a web view: headings, lists and task lists, quotes, code, tables,
links and their styles. HTML in Markdown shows as Azure DevOps shows it, outside code: HTML that starts a
line starts a block of HTML, as CommonMark has them, which shows as BriefBar shows HTML, Markdown in it
as written; and in text, an HTML comment shows nothing, a line break breaks the line, a paragraph starts
and ends on lines of its own, and the other tags that format text keep their text. Scripts and styles are
left out, only links to web pages and email addresses open (in your browser), and an image is a link to
it, never loaded. What's read stays in memory only, for up to 30 work items, and is forgotten a quarter
of an hour after it's read, but for the details on screen, which stay while they show; it shows again
without being read for a minute.
The sprint's refresh tells when a work item changed (`System.ChangedDate`), which reads its details
again while they show, or tries again when they couldn't be read, once more when it changed while they
were read, and a linked work item shows as
the newer of the sprint's and what was read with the details. Another team's sprint closes them, and
so does someone else signing in to the Azure CLI, which forgets what was read as the last one. Its parent, its tasks and related work items
open in the details too, and **‹** goes back. With Show Links on, the details start with
[Where It Stands](#where-it-stands): the pull requests, pipelines and Copilot sessions linked to the work item, and
what's known of each, which needs no more requests. A link to a work item in another organization, such as a
remote link, opens there, in your browser: its ID names another work item in this organization. A click on one of your work items in a
menu-bar list or a widget opens BriefBar's window at the Sprint page, with its details, unless no
window shows that page: then it opens in Azure DevOps.

**What a work item opens.** ↗ at the top of its details opens it in Azure DevOps, as **Open in Azure DevOps** under its
title does, and as a pull request's ↗ opens it from its own details; on a pull request's page over them, ↗ is that pull
request's. Its Copilot session and its pull request are a click away too (`WorkItemShortcuts`, `WorkItemOpenItems`,
`WorkItemOpenButtons`): in its right-click and **⋯** menus on the board and in its details' **⋯**, in its card's menu on
My Work's Board and its node's on the Map, and beside **Open in Azure DevOps** in its details, from what BriefBar knows
already, reading nothing more for them. Its
sessions are the tasks you sent it to Copilot, the newest first, while Send Work to Copilot is on, then the sessions Show
Links links to it, directly or through one of its pull requests, the one that needs you most first, each once; BriefBar's
tasks only while their worktrees are still there, as a pull request's are. Each opens as a pull request's session does
(`SessionOpening`): **Open in Copilot**, in the Copilot app, or, for a task
BriefBar runs with the Copilot CLI, **Continue in Terminal**, neither while Copilot works in it, or in its checkout, for
a task BriefBar sent. Its pull requests are those Show Links links to it: **Show Pull Request** shows one over the work
item's details, as Where It Stands does, else in BriefBar's window, for one that shows there, else where it lives. With
two or more of either, the item is a menu of them, each saying how it stands; without Show Links, only the tasks you
sent are known, and no pull request.

**Pipelines.** A pinned pipeline shows its twelve latest runs, or its latest runs of one branch. Its
latest run's stages come from the run's timeline: its stages in order or, for a pipeline without
stages, its jobs, joined in a chain that goes on to another line rather than past its card's edge (`StageFlow`). A stage
waiting for an approval or a check is shown as waiting. When the run
failed, it names the first task that failed, the stage it's in and its first error. Runs started by
Azure DevOps itself, such as scheduled ones, don't name who started them. The timelines never read
go first, then the ones read longest ago; one that fails is tried again on the next refresh, then
less and less often, up to every 30 minutes, and one you may not read isn't asked for again until
the run changes. One whose organization waits on a sign-in to its directory isn't one that fails: it
takes its turn again at each refresh, behind the others, and the sign-in is said, read then or not,
until one of that organization's timelines answers or the run is no longer shown. Stages are kept by organization, project and run, since run IDs are unique only
within an organization.

Below pinned pipelines, **Your Pull Requests** groups validation runs into one expandable card per
active pull request you authored, including drafts and inactive PRs. Each card names the repository
and PR number and summarizes the latest run of each pipeline; expanding it shows those runs' stages
and failure details. Runs are scoped to the PR's repository and `refs/pull/{id}/merge`, not the latest
run of that shared pipeline on another PR. Results from older commits are marked **Outdated** and
excluded from the current pass/fail summary. If Azure DevOps doesn't provide enough commit information,
the result says **Commit not verified**, rather than assuming it validates your latest changes.
Cards disappear when the PR is merged or abandoned. This does not pin those pipelines, change pinned
pipeline counts or widgets, or affect **After Your Merges**. A card's title shows the pull request's details on
the Pull Requests page, at the first run that failed, or else at its builds and checks, and each of its runs
shows them at that run ([A pull request's details](#a-pull-requests-details)); right-click it to open it in Azure
DevOps instead. **Open in Azure DevOps**, in its menu or an **After Your Merges** card's, and a click when the
details can't show, open the pull request as its row does (`PullRequestDetailsStore.openInAzureDevOps(_:link:)`,
through `PRStore.open`): at the comment that needs you or the run after its merge, which sees it. One the list
doesn't have, such as a merge it no longer lists, opens at its page.
The authored PR list carries the account that supplied it. When the pipeline reader detects another
sign-in, it clears the old runs and suspends PR cards and validation requests until the pull request
reader supplies a list for that account, even when both accounts can read the same repository.

In a window, each section has a page of its own, in the translucent look of BriefBar's windows; in a
menu-bar item's list and in a widget, the Sprint section lists your own work, and the Pipelines
section each pinned pipeline's latest run. In a list, each one's title opens its page, one of your
work items its details on the Sprint page, and the sprint's footer its task board in Azure DevOps.

#### Changing a work item's state

With **Make Changes in Azure DevOps** on, a story, bug or task on the sprint's board can be put in another of its type's
states (`StateChanges`): those the team's backlog configuration maps to a category, which the board reads already
(`SprintBoard.stateCategories`, `states(of:)`), in the order work goes through them, to start, in progress, resolved,
then done, two of the same category as the default processes order them, such as New before Approved, then by name;
never a removed one, which takes it off the board: remove one in Azure DevOps. A type the configuration doesn't map
offers none. So can any other work item in the team's project that BriefBar reads, whose process gives every work item
of a type the same states (`SprintBoard.isInTeamsProject`): one of yours outside the sprint, as My Work reads them
(`SprintStore.outside`), and one Show Links read (`WorkLinksStore.linkedWorkItem`), such as someone else's that My
Work's Map shows, or one you added there; BriefBar reads each as whichever of those changed last, and one on the
sprint's board as the board has it while something shows the sprint, which reads it the most often then, else as
whichever changed last of the board's, as the sprint was last read, and those, such as a parent of your work that Show
Links reads for the Map then, so that one closed, renamed, turned into another type or moved to another project since
shows so, while its hours left, tags and iteration, which only the sprint's and your outside work's reads have, stay as
those last read them (`WorkItem.takingState(of:)`): for its menus, a change and what My Work's Map shows of it alike, in
the category the team's backlog configuration puts its type's state in, such as a custom state the team counts as done,
which Show Links would only guess from the state's name (`StateChanges.item(_:)`, `SprintBoard.categories(of:)`). Not
one in another project, whose process may give it other states, though the sprint's board has it, as one moved there
since, which is then in the category its state's name gives rather than the board's, as that project's process may put
it in another (`WorkItemDetailsStore.newest`); nor with no sprint going on, whose board brings the team's states. A
task's state, the symbol at the start of its line, a story's or bug's on its card, and the state in a work item's
details are then menus of them,
its own checked (`StateSymbol`, `StateChip`), and its menus have **State** (`StateMenuItems`); with the setting off, the
state's tooltip says how to turn it on. On My Work, a work item's card's menu has State too, and its node on the Map
starts with the same symbol and menu (`WorkMapContent.state`), as does one the Board has no card for, whose right-click
menu has State too (`WorkMapContent.workItem`). Nothing asks first: choosing a state is the change, as in Azure DevOps.

The change is a `PATCH` of the work item (`ADOWrite.setState`), a JSON Patch (`application/json-patch+json`) of two
operations: a `test` that its state is the one BriefBar read it in, then an `add` of the one you chose, so that Azure
DevOps refuses it if someone changed it meanwhile, as it does a change its process doesn't allow from there; Azure
DevOps gives it the reason its process gives that change, and nothing else of it changes. Its new state shows at once,
as Azure DevOps answered, with when it changed, and named and assigned as it answered, with the whole work item, so that
its details follow, and are read again while they show (`WorkItem.changing(state:answer:at:categories:)`,
`SprintStore.changedState`), in its place on the board (`SprintBoard.changingState`), named and assigned so too, though
it was renamed or given to someone else since the sprint was read, so that My Work's Map doesn't give it back its old
name once Show Links reads it again, a task going where its card orders that state's tasks, or among your work outside
the sprint (`OutsideWork.changingState`), until a read leaves it out, as one that's done; the engine keeps it so over
any read of the board, and of your work outside it, that started before the change, until one that started after it has
read the board (`SprintEngine.changedState`, `settleStateChanges`), and refreshes at once. One only Show Links reads
shows so there at once, with the team's category for its state, over what its engine read before, though still under the
parent that read has, as a change of state never changes it, until it reads it in another state, and it reads it again
at once (`WorkLinksStore.changedState`), and in its details
(`WorkItemDetailsStore.changed`), and the sprint is read again all the same, as one of yours reopened comes back among
your work outside it; and the last one off the board that changed is known as Azure DevOps answered, for what shows of
it and for Undo, until something reads it again since, as one of yours that leaves your work outside the sprint once
it's done (`StateChanges.item(_:)`). The line under the Sprint page's header (`StateChangeLine`), which stays in sight
as the page scrolls, says "Changed Task 5104 from New to Active.", with **Undo**, which sends the same change back,
testing the state it went to, without asking, while the setting's on and the work item is in that state, as BriefBar
last read it (`StateChanges.undoable`); the work item's menus have Undo too meanwhile. A change that didn't happen, or
may not have, says why (`ADOWriteProblem.sentence`, for `.setState`), with **Try Again** where it may help, not when
Azure DevOps refused it, nor for a work item BriefBar no longer reads or reads in another state
(`StateChanges.retries`), and the sprint is read again, and Show Links reads one off the board again. One change goes at
a time, as whom the sprint was read as when you chose it, and only while BriefBar reads the work item in the state it
was in then, as you choose it and again before each try, once its token came (`StateChanges.send`, `isStillWanted`);
turning the setting off, Azure DevOps stopping or someone else signing in calls off one that hasn't gone
(`StateChanges.forgetAll`). A linked one followed in the details that BriefBar doesn't read otherwise shows its state as
it was read. The demo changes only its made-up work items, and sends nothing.

On My Work's Board, a card of your sprint work changes its work item's state as you move it to another column of its
lane, by a drag, ⌘→ or ⌘← (`BoardTask.move(to:sameLane:states:)`): to the state that column's work is in
(`BoardColumn.workProgress`), To start's not started, Merged's resolved, Completed's done, and started for every other
stage's column, though the card shows in In progress then, as started work without a pull request on the board does;
the first of that kind its type has, in its process's order, as the Sprint page lists them, such as New, Active,
Resolved and Closed, or To Do, In Progress and Done (`StateChanges.boardStates(for:)`, `MyWorkFacts.progress(of:)`).
The change is the one above, from the same `StateChanges`, whose line shows under My Work's header too, with Undo
(`StateChangeLine`); once the board has the new state, the card goes where its new state, its pull requests and
Copilot's work put it, so that a task with no pull request moved to Your review is Active, and shows in In progress. It
keeps the keyboard after ⌘→ or ⌘←, which go to the next column its type has a state for (`BoardTask.keyTarget`): owed
the focus until the change is done, however long Azure DevOps takes, its ten seconds to be drawn anew start only then,
where BriefBar reads its work item in its new state, as Azure DevOps answered or as a read found it there already,
even before the change began (`StateChanges.change`); it's owed nothing where BriefBar doesn't, nor once you chose
another card (`OrderBoardView.settle`, `choose`). Where it goes isn't known until then, as Copilot may start or stop
working on it meanwhile: the Board follows the card, from the key or the drop until it shows it in another column, or
those ten seconds end (`PendingMove`, `land`); should Copilot's work move it before the change is done, as it may twice,
it takes the keyboard back there and stays owed it, to take it back again from the card AppKit gives it to as it goes,
unless you went to another (`tookFocus`, `rearmed`); once the change is done where it's drawn already, it's owed it no
more (`land`). Meanwhile a key's card owed the keyboard stays in sight wherever Copilot's work takes it: its lane
doesn't fold, and its column doesn't hide or fold, while it's there, none of which lasts (`keptInSight`), as it would
otherwise go from under the keyboard, which AppKit would give another card, where a key would act, for as long as Azure
DevOps takes. A card you go to in that place meanwhile, with a click, Return or Tab, stays in sight there as the key's
card goes on or its move ends: a column you hid shows for the moment, one you folded stays open while that card has the
keyboard, and a lane that would fold stays open (`handOnSight`). Once a key's card is there, or where Copilot's work
took it as its change fails, that column shows for the moment where you hid it, as Show Them does, and a lane that folds
once its work is all done stays open, though you went to another card meanwhile (`arrive`, `showForTheMoment`); while
the card is owed the focus, the column opens too. The card's menu has State, with Undo, and VoiceOver's actions each
state, none while a change is on its way, which they couldn't make (`StateMenuItems`, `StateActions`,
`StateChanges.actionChoices(for:)`). Nothing moves
where nothing would change, saying why as you drag over it, or as a key tries it: another lane; a column whose kind of
state it's in already, as To start for one still New while Copilot works on it; Merged for a type with no resolved
state; while Make Changes in Azure DevOps is off, saying how to turn it on, or another change is on its way
(`BoardTaskStates`); the line under its lane that says so goes once what moving it would do changes, as its state does
or the change on its way ends (`BoardNotice.work`), since a work item has no stage whose change would take it away. On a
joined column whose columns would each set the same state, as In review's, it goes on the first rather than ask you to
choose. A key that leaves the work in a story's lane, or a finished mission's, all resolved or done keeps that lane
open, as if you'd opened it, rather than fold it under the card, which keeps the keyboard there
(`BoardLane.finishesWork(moving:to:)`); a drop leaves it to fold, as a finished story's or mission's lane does. Your
work outside the sprint, with + All My Tasks, moves the same way, as its type's states are the team's
(`StateChanges.boardStates(for:)`), but with no sprint going on, whose board brings them, when it says to change its
state in Azure DevOps (`MyWorkText.noSprintState`); a type whose states the team's configuration doesn't map moves only
by itself (`BoardText.workStays`). Nothing sets a state by itself: not sending a task to Copilot, nor a pull request
linked to it.

### Send work to Copilot

With **Send Work to Copilot** on, a sprint's work items get a ✈︎ button and menu items that send one to
Copilot: to a new session in the GitHub Copilot app ([below](#in-the-copilot-app)), or to the Copilot CLI
(`Sources/CopilotTasks`). Nothing happens until you send one, and BriefBar's own requests to Azure DevOps
stay GETs: the programs it starts for you, or the app, do the rest.

**Sending.** The composer fills the prompt in from Settings (`PromptTemplate`: `{id}`, `{type}`,
`{title}`, `{url}`, `{organization}`, `{project}` and `{baseBranch}`), each value on its placeholder's line, with
what breaks a line, turns text around or hides it written out (`QuotedText.oneLine`), and the base branch, which the
repository names, as it's named but for what's unseen (`QuotedText.inLine`), so a template of yours can quote it as its
commands need, and remembers the repository
each project's work went in, by organization and project. Only a work item's prompt has `{baseBranch}` filled in as
it starts: a pull request's has no placeholders, and goes as it is, so code it quotes that holds one, such as a
suggested change, stays as it was written. Then BriefBar:

1. asks your login shell for its environment, as VS Code does (`$SHELL -i -l -c 'env -0'`), so
   Copilot, git and the commands Copilot runs find what a Terminal window finds. Started as an app,
   BriefBar's own environment came from whoever started it, so the shell starts without its `COPILOT_`
   variables, such as `COPILOT_HOME`; your shell's startup files still set them;
2. finds `copilot`: `BRIEFBAR_COPILOT_CLI`, from the command line only; your `PATH`; the usual places;
   then the newest one the GitHub Copilot app keeps in `~/Library/Caches/github-copilot-sdk/cli`;
3. finds the repository's root and base branch (where `origin/HEAD` points, or `origin/main` or
   `origin/master`), fetches that branch, and adds a worktree detached at it, in
   `copilot-worktrees/<repository>/wi-<id>` next to the repository (or in the folder you chose), so
   your own checkout is never touched;
4. starts `copilot -p <prompt> --model <model> --reasoning-effort <effort> --autopilot
   --allow-all-tools --no-ask-user --session-id <id> --name <work item> -C <worktree> --silent`, with
   a session ID it chose, in a session of its own (`DetachedProgram`), responsible for itself, so it
   has none of BriefBar's permissions and goes on if BriefBar quits. Its output goes to
   `~/Library/Application Support/BriefBar/Copilot/<id>.log`, which only you can read. A Push & Reply
   gets `--plugin-dir ~/Library/Application Support/BriefBar/Copilot/<id>.guard` too, BriefBar's check
   of each push it makes (**BriefBar checks each push too**, below).

#### In the Copilot app

A work item's new session starts in the GitHub Copilot app instead, where you can follow and steer it,
unless you choose otherwise: **New Sessions** in Settings says which to begin with, and the composer's **In
the Copilot App** and **Run with the CLI** choose for each (`AppSettings.copilotNewSessionsInApp`,
`CopilotTasksStore.startsInApp`). It can start there only while **Send Prompts to Copilot Sessions** is on
and the app is on this Mac, since BriefBar's extension in another of the app's sessions starts it with the
app's own `create_session` ([below](#its-extension-for-the-apps-sessions)); when it can't, the composer says
why under its choices, or, without the app, where they'd be, while **New Sessions** says the app
(`CopilotComposerView.newSessionNotes`), and runs it with the CLI. A pull request's new session still
starts with the CLI, in a worktree of BriefBar's at its latest commit.

- **Its project.** It works in the app's project for the repository you chose, read-only from the app's
  database (`projects`: its ID, name, folder, and whether it's a repository), by the repository's own
  checkout's folder: only a repository, never a folder, whose sessions would work in your checkout itself.
  Without one, the composer says to add the repository in the app (`CopilotTasksStore.appStart`).
- **The session it starts from.** One the app has open, whose extension says it can start sessions, in
  the same project first, the newest first; else one that nothing has open, which BriefBar opens in the app
  first, loading it with the extension as it is now, as Send to Session loads one, which the composer then
  says. Never one a Copilot CLI has open, even one of the app's: the CLI has no `create_session`.
- **What it starts.** `create_session` with that project, `workspace_type: worktree`, a name from the work
  item's, on one line and cut to the 40 characters the app takes (`NewSession.name`), `detached: true` and
  `coordinate_with_creator: false`, so it's no child of the session it started from, which gets no message;
  and a kickoff with the composer's prompt, in `autopilot`, as a task with the CLI runs, with the model and
  effort you chose. The app makes the worktree, on a branch of its own, from the repository's own checkout,
  which may be behind `origin`, so the prompt, BriefBar's take on the standard one for the app unless you
  changed the one in Settings (`PromptTemplate.appSession`, `forAppSession`), has Copilot bring that branch
  up to date with `origin/<base branch>` first.
- **Which session it is.** The one the extension names, once the app's database lists it in that project,
  started since the request; when the extension can't name it, or names one the database doesn't list
  there, the one session started there since with its name. BriefBar then shows it in the app. When it
  can't tell which, if any, it says the session may have started, to look in the app before you send it
  again. It waits up to five minutes for the app to answer, since it makes the worktree first, which took
  about 10 seconds for BriefBar's own repository (`SessionSender.create`).

It's the app's session, not a task of BriefBar's: nothing runs with the CLI, and no task is listed for it.
BriefBar starts one at a time for each work item, so sending it again meanwhile starts no other. And one at
a time from each session it starts from, which BriefBar sends nothing else meanwhile, as when it sends that
session a prompt (`CopilotTasksStore.delivering`): its extension carries out one request at a time, so
another start's request would wait behind the first, and could run out of time to be taken. The next one
waits for the first to start before its request is written, and a prompt for that session doesn't go, saying
why (`startingFrom`).
**Send with …** starts it the same way, and opens the composer to say why when it doesn't start, where you
can run it with the CLI instead. Closing the composer as it starts takes the request back unless the
extension took it already: then the session starts all the same, but BriefBar doesn't show it.

**Pull requests.** With it on, a pull request's menu sends it too, for one of five actions
(`PullRequestAction`). A row's **⋯** menu has them, in the menu bar's lists and the window, while you point at the
row or it has the keyboard's focus, and so does its right-click menu, in widgets too.
BriefBar writes the prompt from what it read of the pull request
(`PullRequestPrompt`): the unresolved comment threads, those that wait on you first, word for word,
each with its file, line and thread; for a failed build, each run's link, where it failed and its
errors, read again from its timeline (one GET a build, when you ask), or, for one that's open in the pull request's
details, what they read of it there, with its failed tests and the end of its log, and nothing is read again
([below](#about-a-failed-build)); for its conflicts, the files that conflict and how each does, once its details read
them ([above](#its-merge-conflicts)), as the window shows them; for a review, the threads already there, and when you
last voted or commented. The prompts say what Copilot may do: fixing comments or a build changes files but never
commits, pushes or replies; resolving conflicts may commit its merge, but never pushes or replies; a review changes and
posts nothing; only **Push & Reply** commits what's left, pushes the commit it checked to the pull request's branch
without force (`git push origin <commit>:refs/heads/<branch>`) and replies on its threads. The Copilot CLI holds it to
that whatever it reads, since its denials win over `--allow-all-tools`: a review gets
`--deny-tool write --deny-tool 'shell(git commit)' --deny-tool 'shell(git push)'`, fixing comments or a
build the last two, and resolving conflicts, which has to commit its merge, `shell(git push)`. A comment's **Fix**, or
**Fix All**, sent with **Push and reply once it's fixed** checked ([below](#about-a-comment)) is a Push & Reply that
fixes its threads first: its prompt is the fix's, then Push & Reply's own steps, and it goes as a Push & Reply, with
nothing denied it and every check below. Its worktree,
`copilot-worktrees/<repository>/pr-<id>`, is detached at `origin/<branch>`, fetched first, so it never
takes the branch from a checkout that has it. The composer already knows and shows the remote
repository. **Choose Local Clone…** selects its folder on this Mac, not which repository the PR belongs to.
BriefBar checks the clone's `origin` against the PR's organization, project and repository (names or
IDs, with Azure DevOps HTTPS and SSH URLs), and remembers a valid choice immediately, even if you
cancel without sending. Later PRs in that repository reuse it. When there is no saved choice, it
checks previously chosen clones by their remotes, never by folder name or an unrelated default.
If none matches, it asks you to choose a local clone once; it never clones automatically. A moved
clone or changed origin is reported so you can choose again, and the origin is checked again before
launching a task. A later task goes on with the
last one's session, if its worktree is still there: `--session-id` is that session's, without
`--name`, in that worktree, and the run keeps its place in the list. **Push & Reply** always does, and is
offered once a task that changed files is done.

**What Push & Reply pushes.** It pushes the session's checkout as it is, and a merge in it would go too: say Copilot
resolved the pull request's conflicts against main, without pushing, and the pull request was then retargeted to
release/x; pushing would bring main's work into it, and only a force push, which the prompts forbid, could take it back.
So right before a Push & Reply goes, BriefBar checks, in the folder the session works in
(`Git.checkPush(in:source:target:)`): it fetches the pull request's branch and the one it merges into, the one the
prompt names, lists the merges in what `origin/<branch>` doesn't have yet, and a merge still in progress
(`MERGE_HEAD`), and requires that what each merged in is in `origin/<target>` (as `git merge-base --is-ancestor`
would). Otherwise nothing goes, and it says why. A merge of the pull request's own branch, as `git pull` makes,
doesn't pass either: from history alone it can't be told from a merge of the branch into another, and BriefBar's prompts
rebase rather than merge. For BriefBar's own tasks the launcher checks the session's worktree, or its fork's, or a new
session's, as a comment's fix that pushes and replies may start, before Copilot starts (`LaunchError.foreignMerge`),
and the task fails with why, its new worktree removed; for the Copilot app's sessions the window
checks the folder the session works in before the prompt is sent or copied, and says why it didn't send it
(`CopilotTasksStore.deliver(_:to:forking:handOff:about:at:checkingPush:)`). The prompt names the branch it merges into,
as the window wrote it, so the branch BriefBar checks against is the one the prompt names, and a Push & Reply goes only
while the pull request still merges into it. The list may not have read a retarget yet, so BriefBar asks Azure DevOps,
with one request for the pull request right before git checks and one right after (`CopilotTasksStore.freshTarget(of:)`,
`CopilotLauncher.Request.targetNow`), and nothing goes when it can't be read, as once Azure DevOps is turned off,
which calls off a read under way (`LaunchError.cantReadTarget`, `PRStore.readTarget(of:)`), nor once that read says it
was completed or abandoned, which the list may not have read yet either, since completing it may have deleted its
branch, which a push would make again (`PullRequestNotActive`, `LaunchError.notActive`); the list
is asked too, as you send it, before the launcher starts, as each of those reads answers, since a read may answer from
before a retarget the list has read meanwhile, and until the prompt is sent or copied. Once either says
another, nothing goes, and BriefBar says to open the window again, for a prompt that names it
(`CopilotTasksStore.retargetProblem`, `LaunchError.retargeted`); when Azure DevOps names another branch than the list
has read, the list reads the pull request again then, rather than at its next refresh, so that the window, opened again,
names that one (`CopilotTasksStore.rereadPullRequest`, `PRStore.reread(_:)`). Nor does one go once the list no longer
has the pull request open, as a comment's composer doesn't: the window checks as you send it, and the list is asked
again, as for a retarget, until the prompt is sent or copied (`CopilotTasksStore.closedProblem`,
`CopilotTasksStore.windowProblem`). Nor does a
Push & Reply go to one of the
app's sessions while Copilot runs a turn in it, or another of the app's sessions runs one in the checkout it works in,
as the app's database says (`CopilotTasksStore.turnProblem`): the prompt would wait for that turn, whose changes, a
merge to fix the build, say, would go with it, unchecked. Nor while BriefBar can't tell, as when that database can't be
read, or doesn't keep the flag that says which sessions run one, or keeps it otherwise than as 0 or 1 (`SQLiteRow.flag`),
as when the app keeps that another way now. It reads that flag alone (`AppSessions.running(home:strictly:)`,
`AppDatabase.turns(at:)`), so whatever else the app changes of what it keeps of its sessions, which the session list
reads, the push still goes while no turn runs there; and with nothing at all where that database goes, as without the
Copilot app, none of the app's sessions runs one (`SessionEngine.isMissing`), though one that's there but out of reach,
as in a folder BriefBar may not read, can't be read. BriefBar reads that before git checks
and again after, right before it copies the prompt, or writes the request for the session's extension and then, at most
once a second, until the extension takes it, taking the request back if a turn starts; the composer says to send it
once the turn is done. A turn that starts in that last second, or once the extension took the prompt, before the
prompt's own turn, is left to Copilot's own check. When BriefBar can't check, nothing goes either: in a folder that
isn't a clone of the pull request's repository; where what it would push has a commit without parents, as where a
shallow clone's history stops, which git takes for a root though it may be a merge, of anything; or while a merge is
going on whose `MERGE_HEAD` it can't read, such as a link, which it doesn't follow. The check needs only the clone's
`origin`, not a branch new work would start from (`Git.checkClone(at:of:)`). A comment's fix sent to push and reply to a
fork of one of the app's sessions goes from the fork, which the app makes with the session's commits and changes, in a
worktree of its own: BriefBar checks the session's folder before the fork is made, and watches the session, and its
checkout, until it is; then, once BriefBar took the fork for the prompt, the fork, and the worktree it works in, as its
state says, rather than the session, until the fork's extension takes the prompt, or right before BriefBar copies the
prompt for the fork (`CopilotTasksStore.PushOnItsWay.forked(_:in:)`).

Copilot checks too, as late as it can: Push & Reply's prompt has it commit, then, right before it pushes, and again
after a rebase when a push is rejected, read the pull request with BriefBar's `pull_request` tool, which reads the
branch it merges into, and whether it's still active, again each time it's asked ([below](#agents)), or with Azure
DevOps tools, when it has them, and stop if it isn't active now, as once it was completed or abandoned while Copilot
fixed what it pushes, or it merges into another branch now, or they can't tell; check what each merge in
`origin/<branch>..HEAD` merged in, as BriefBar does; and push the commit it checked, by its ID,
`git push origin <commit>:refs/heads/<branch>`, so that nothing committed after the check goes. Without such tools
it goes on BriefBar's reads, from right before it started. The push has no lease (`--force-with-lease`): a lease lets
git move the branch to any commit while its tip is the one it names, even one that drops what's on it, where a plain
push only ever adds to the branch and is rejected once it moved, unless it was moved back; and BriefBar writes the
prompt before it checks, so the prompt can't name the tip BriefBar saw.

**BriefBar checks each push too**, as Copilot makes it, in the Push & Reply tasks it runs itself (not in a prompt sent
to one of the Copilot app's sessions), so that what goes no longer depends on Copilot following the prompt. It gives the
Copilot CLI a plugin for that run alone, a folder of its own beside what the run prints, `<id>.guard`, which the CLI
loads with `--plugin-dir` and no other session ever does (`PushGuardPlugin`): a `preToolUse` hook, from the CLI's
documented hooks, which the CLI runs before each shell command (`bash`), with the command on its standard input. The
hook runs BriefBar itself, `BriefBar --push-guard <pull request> --worktree=<folder> --source-branch=<branch>
--target-branch=<branch>`, each value in the word of its option, so no branch's name is read as another option
(`PushGuardCLI`, `PushGuard`). A command that pushes nothing runs at once, without git or Azure DevOps; BriefBar reads
it as a shell would, its quotes, `$(…)`, `case` arms, `sh -c`, `sh -s`, `eval`, `trap`, here-documents, the programs
that run others, such as `env` and `xargs`, or a string of theirs, such as `parallel` and `flock -c`, or the shell's own
commands through `builtin`, and git's commands that run one, `submodule foreach`, `rebase --exec`, `difftool --extcmd`,
`filter-branch`'s filters and `bisect run`, with their options as git takes them, included, with program names as macOS
finds them, whatever their case (`GIT` runs git), and NULs and carriage returns as bash takes them, and takes what it
can't read for a push when it says push, or when it sets git's aliases, autocorrect or includes, which can run another
command than the one it names, with `-c`, `GIT_CONFIG_*` or `git config`, or nests scripts deeper than it reads, or a
command git runs from the environment, such as `GIT_EDITOR`'s, that says push, or words `xargs` fills in, or a program
it doesn't know that names git or a shell (`PushCommand`, `ShellReader`). A dry run runs too, unless an option BriefBar
doesn't know, such as `--no-dry-run`, may undo it. What a variable, an alias, a script file or another language's code
would push is out of its reach, and so is where a shell went in an earlier command. A command longer than it reads, a
mebibyte, doesn't run. A push runs only in the form the prompt names, `git push origin <commit>:refs/heads/<branch>`,
optionally `git -C <worktree> …`, as a command of its own, with nothing else in it that could change what it does first,
such as a `cd` or `git config` (`PushCommand.isAlone`), where `<commit>` is the commit the worktree has checked out, by
its ID; with `--no-follow-tags` or `--no-recurse-submodules` when git's configuration there would push the annotated
tags the commit reaches, or submodules' commits, too (`push.followTags`, `push.recurseSubmodules`, `submodule.recurse`:
`Git.pushOptions(in:)`); and only once git finds nothing in it merged in that the branch the prompt names doesn't have
(`Git.checkPush(in:source:target:commit:)`), and then, last, so that it's as late as can be, BriefBar has read the pull
request again from Azure DevOps, with one request, and found it active and still merging into that branch. A push in
another form, such as `git push` alone, a branch's name or `HEAD` for the commit, options, a wrapper such as `env`,
other commands with it, or two pushes in one command, doesn't run, and Copilot is told the exact command to run instead,
which it can, and is checked again. One that would force, delete what's on the remote or push more than the branch
(`--mirror`, `--all`, `--tags`, a refspec with `+`, …), or that the check finds wrong, or that BriefBar can't check, is
stopped: when Azure DevOps can't be read, or is off in the app, which BriefBar asks again right before it reads the pull
request, when git fails, or when the check takes more than four minutes, since after the hook's five the CLI would run
it. Copilot is told why and to stop, and the task ends as failed, with that reason, whatever Copilot says after it
(`PushStop`, `RunStatus.derive`), even once the part of its log BriefBar reads after a restart no longer has the stop:
BriefBar keeps that it stopped one, not why (`CopilotRun.pushStopped`). The reasons name only what the prompt names,
never the branch a retargeted pull request merges into now, and what BriefBar logs of a check is what it decided, never
the command. The checks above, before Copilot starts, and the prompt's own steps, stay as they are: this is one more, at
the moment of the push. The CLI runs such a hook, and stops a command when its hook fails, only from 1.0.57, so BriefBar
asks `copilot --version` as it sends the task; with an older CLI, or one that doesn't say its version, the task goes as
before, without the check. So it does when BriefBar runs from where macOS moved it for now (App Translocation), a path
that doesn't last, when it can't write the plugin's folder, and when hooks are turned off in Copilot
(`disableAllHooks`), which the CLI then doesn't run. It checks the `bash` tool only: what Copilot types into a shell it
started earlier (`write_bash`) isn't. The folder goes with what the run printed, when you clear the task or turn Azure
DevOps off, and a later task in the session writes its own again, or none.

**A session that's already there.** The composer's session menu, under **Where It Goes**, also lists the sessions a task can
go to instead of a new one (`SessionChoice`), read as it opens, and only while **Send Work to Copilot**
is on. First BriefBar's own: its tasks on the work item or pull request whose worktrees are still there,
and, for a pull request, the work item's task that opened it, by the pull request's link the task kept.
Then the Copilot app's sessions, from its `data.db`, read-only (`AppSessions`), each with why it goes
with it:

- the app records the pull request with the session's workspace (as for [Show Links](#links));
- the session's branch is the pull request's, in the same repository (`BranchLinks`);
- Show Links links them, because you did or through a pull request (`LinkedSession`);
- its log has a link to it (`SessionMentions`): `…/pullrequest/<id>` or the REST API's
  `…/pullRequests/<id>` for a pull request, `…/_workitems/edit/<id>` or `…/workItems/<id>` for a work
  item, whatever their case, not followed by another digit, in a link to its organization, read from the link itself:
  `https://dev.azure.com/<organization>/…` or `https://<organization>.visualstudio.com/…`. Only the logs
  of the 40 most recently active sessions are read for it, one at a time, none once Send Work to Copilot is
  off, of those active since the pull request was
  created, or in the last 30 days for a work item; each in chunks, until its first mention, opened below
  the app's folder without following a symbolic link (`LocalFile.openFile(below:_:)`): neither the log nor
  `session-state` or the session's folder may be one, so the search reads nothing outside the app's
  sessions. A session's `workspace.yaml` is read the same way.

The rest of the app's sessions follow, the most recently active first. A pull request's task goes where its
details say its work goes ([above](#a-pull-requests-details)), by the same rules (`CopilotTasksStore.suggestedChoice`,
with `PullRequestSession.pick`): to the session you chose for it there, unless a task started on it since, or another
session began to tell BriefBar it's working on it since; else on
with its last task's session, as before; else with the session of the work item's task that opened it; else with the
app's session that the app records with it, that told BriefBar it's working on it or opened it, that you linked, or
that's on its branch, when one goes with it better
than the others. When two go with it as well as each other, which its details ask about, or only one whose log
mentions it and that was there before it was created may have opened it, which they offer, it starts a new session
unless you choose one, rather than guess; so it does while the session they name is busy, rather than go to another.
Its last task is the latest run BriefBar keeps on it (`CopilotTasksStore.lastTask(forPullRequest:)`), so a task that
goes on with an earlier task's session takes the place of the one you chose only once it starts. A fork's isn't: it
works on the side, in a worktree of its own, so the pull request's session, the one you chose and the task the window
goes on with stay as they were, unless you choose the fork. A work item's task
starts a new session unless you choose one. What BriefBar finds while the composer is open changes where a task goes
only until you choose a
session or change the prompt (`CopilotComposerView.followsSuggestions`). A session that a task of
BriefBar's works in (`CopilotTasksStore.isWorking(inSession:)`: one getting
its worktree ready, or one whose process still runs), for this subject or another, is busy: it's never
suggested, can't be chosen, and BriefBar neither opens it in the app nor starts another run in it. So
is one that works in the same checkout as such a task (`CopilotTasksStore.busyFolders`), since two of the
app's sessions can share one, and their work would mix. A folder's checkout (`CopilotTasksStore.checkoutKey`)
is the nearest folder, itself or one it's within, with a `.git` of its own, as a checkout, a worktree and a
submodule have, so sessions in different folders of one checkout share it; a folder without one, as one
that holds checkouts, is its own, since its sessions mostly work elsewhere. The composer keeps up while it's open
(`CopilotTasksStore.availability`): a session frees up once the task working in it, or in its checkout, is
done, and one that a task starts in is taken, while where the task goes and its prompt stay as they are.

The prompt is for where Copilot works (`CopilotComposerView.writtenPrompt`). A pull request's is for a
worktree of BriefBar's, detached at its latest commit, for a new session and a pull request task's
(`CopilotRun.worksInPullRequestWorktree`); and for wherever the session works otherwise
(`PullRequestPrompt.Workplace.agent`): the app's sessions, and the work item's task that opened it, which
kept its own checkout, as does a pull request task that went on with it. That one asks Copilot to fetch
the pull request's latest commit and check it out where it works, and to ask first if that isn't a clone
of its repository or has changes of its own; Push & Reply's checks that what it would push was made for
the pull request. A work item's is the one in Settings for a new worktree, and BriefBar's own for a
session that's there (`PromptTemplate.existingSession`), which checks the same way before it branches
from the latest default branch, and commits only what it changed for the work item. **Copy**, above the
prompt, puts it on the clipboard as it stands, with your changes, whatever the session and the way it
goes. It sends nothing and hands nothing off (`CommentHandOff`), so it works in the demo. A prompt you
changed stays as you wrote it when you choose another session, and **Reset** goes back to the one for
the session you chose (`CopilotComposerView.rewritten`). There are three ways to send to a session that's
there, side by side (`CopilotComposerView.Delivery`: in the Copilot app or with the CLI, to the session
itself or to a fork of it):

- **Send to Session**, the default for the app's sessions, sends the prompt to the session in the Copilot
  app, as your own message, through BriefBar's extension in it (below), then shows the session. Copilot
  works with the session's own model, mode and permissions: the CLI's `--deny-tool` limits don't apply,
  only the prompt's words. A session that's working takes it once its turn is done.
- **Send to a Fork** forks one of the app's sessions with the app's own fork, and sends the fork the
  prompt. The fork is a session of the app's, with the session's history and the changes it hasn't
  committed, in a worktree and branch of its own; the session itself gains no message, only the app's note
  that it forked. It isn't there for a chat, nor for BriefBar's own sessions, which aren't the app's; nor
  for Push & Reply, which ships what its last task changed only in that task's session and worktree, where
  a fork would push a copy of them and leave them uncommitted (`CopilotComposerView.offersFork`); but for a
  comment's fix sent to push and reply, which ships what it changes itself ([below](#about-a-comment)).
- **Run with the CLI**, the default for BriefBar's own tasks, starts the CLI as for a later task: the
  session's `--session-id`, without `--name`, in the folder it works in. That's an earlier task's
  worktree, or the `cwd` in the app's session's `session-state/<id>/workspace.yaml`, read without
  following a link, which for a pull request has to be a clone of its repository, and in whose checkout no
  other of the app's sessions runs a turn now, by the app's own flag (`CopilotTasksStore.cliProblem`). The
  composer checks an earlier task's session the same way, which may have gone on with one of the app's
  sessions, or be in a worktree another of them works in. It reads the app's database and the sessions'
  state each time, not as the window found them, and looks again every five seconds while it's open
  (`CopilotComposerView.recheckSession`), without git once the repository passed, and reads nothing while
  Send Work to Copilot is off. The store looks once more as the task starts, and the launcher right before
  it starts the CLI, after its git commands, next to its last look at the lock (`LaunchError.sharedCheckout`).
  A run in one of the
  app's sessions keeps `isAppSession`, so **Remove Worktree…** never deletes that folder and its menu
  opens the session in the app rather than in Terminal. Going on with the work item's task that opened
  a pull request, the task stays that work item's too, and shows on the pull request's row as soon as you
  send it, so no other task starts on it meanwhile; if it can't start, the run it went on with stays as
  it was, to go on with again.

The Copilot app's runtime keeps each session it has open in memory, and marks it with `inuse.<pid>.lock`
in its `session-state` folder (`SessionLock`). A turn another program runs in such a session is one the
app never sees: tried with the Copilot CLI 1.0.105, the app answered its next message without that turn,
and the session's log then held both, forked. An interactive Copilot CLI keeps the same lock, from when it
opens a session until it quits, but doesn't check for one, so BriefBar does, for
every session it goes on with: while a running program holds one, **Run with the CLI** isn't offered,
the launcher refuses (`LaunchError.openInApp`), looking again after its git commands, right before it
starts the CLI, and **Continue in Terminal** opens the session in the app instead. A lock whose program is gone, as after the app quits, doesn't count, nor does one whose
process ID belongs to a program that started after the lock was written, since macOS reuses them. Nothing keeps the app
from opening a session while the CLI works in it, so the composer asks you not to until Copilot is done.
**Send to Session** forks nothing: BriefBar's extension sends the prompt through the runtime that has the
session open.

**Sending to a session, or a fork of it.** The Copilot app offers no way for another program to send one
of its sessions a message: its `ghapp://sessions/<id>` link only shows a session, and its link for a new
session doesn't reach one that's there. A program that runs inside the session can, as an extension of
the Copilot SDK: each runs in its session's runtime, and `session.send` sends that session a message, as
yours. So **Send Prompts to Copilot Sessions**, off until you turn it on in Settings › Agents
(`CopilotSessionPrompts`), installs BriefBar's second Copilot plugin, `briefbar-sessions`, whose extension
runs in each of the app's sessions that start afterwards, acts only on its own session, and only when
BriefBar asks ([below](#its-extension-for-the-apps-sessions)). BriefBar asks through files in `~/Library/Application Support/BriefBar/Copilot/Outbox`, on
this Mac only (`CopilotOutbox`):

- **Requests.** As you send it, BriefBar writes `requests/<session>.<request>.json`: the session, and
  `send` with the prompt, or `fork`, or `stop` as you stop what a prompt you sent there is at, or `create`
  as a work item's new session starts in the app ([above](#in-the-copilot-app)), with the prompt and the
  session to start: the app's project's ID (`projectId`), its `name`, its `mode`, and the `model` and
  `effort` you chose; each expires two minutes on. The session's extension claims it by
  renaming it, so it's handled once, then writes `results/<request>.json`: done, with the message's ID, the
  fork's session ID or the new session's (`createdSessionId`), or why not. BriefBar reads the result and removes it. A request that no extension
  claims in time, BriefBar withdraws by removing it; one that's claimed always gets a result, however long
  it takes.
- **Listening.** While it runs, the extension writes `listening/<session>.json`, with its process ID and
  when it started. BriefBar counts it only while that process runs and started by then, give or take two
  seconds, as it tells a task's process from one that got its ID later (`CopilotOutbox.isLive`).
- **Reports.** A `send` of a prompt BriefBar keeps, about some of a pull request ([below](#about-a-comment)),
  says `"report": true`: its extension then reports how the message's turn goes. It writes
  `reports/<request>.json` before its result, which then says `reports`, and rewrites it whole as the turn
  changes, until it's over: whether the session has taken the message up, the step it's at, what waits on you
  (a question, a plan, a permission, or something else Copilot asks for), and how it ended, with what Copilot
  said, at most 4,000 characters, or the error, or why it stopped when you didn't stop it (the session
  closed, or autopilot reached the most it may spend); the session's name, as the app shows it; and its
  process ID and when it started, as `listening` says them. Never the prompt. BriefBar only reads it
  (`OutboxReport`), and removes it once it has taken how the turn ended, or lost track of it: an extension
  still following that turn stops then, writing it no more, so turning Azure DevOps off, which removes every
  report, stops them all, and one whose request went before its first report starts none. An extension from
  before reports takes no notice of the field and leaves `reports` out, so BriefBar follows that turn from
  the session's log.
- **Only yours.** Each folder is a real one that only you can open (0700), and each file a regular one that
  only you can read (0600), written whole to a name starting with `.`, then renamed into place. BriefBar
  opens each without following a symbolic link below your home folder, uses no folder and reads no file
  that isn't so, and makes the folders only as it writes a request. As it writes one, it removes its
  requests and results that are more than an hour old, and, as it keeps a prompt whose turn is reported,
  the reports an hour old that none of its prompts follows; turning Azure DevOps off removes them all, since
  requests and results hold its prompts, and reports what Copilot said, even from a folder of yours that
  others could open by then, which goes too, and unlinks a link where one of their folders should be,
  without following it (`CopilotOutbox.forget`); what it can't remove, it logs. What the extensions say in
  `listening` stays, theirs while they run.

Before you send it, the window says what will happen, and looks again every five seconds
(`CopilotTasksStore.reach(of:)`): BriefBar's extension listens in the session, so the prompt goes at once;
nothing has the session open, so opening it in the app loads it, with the extension, which takes the
request waiting for it, about 11 seconds later; or the app, or a CLI, has had it open since before the
option was on, so it needs restarting. While the option is off, BriefBar sends nothing, even to a session
whose extension still runs, as one does until the session restarts. A task's session that BriefBar started
with the CLI isn't the app's, which can't load it.

Sending (`CopilotTasksStore.deliver`, `SessionSender`) takes one prompt at a time for each session, and
waits without blocking a thread: up to 10 seconds for a listening extension to claim a request, 45 for a
session to load and 30 more for its extension, a minute for a send's result and two for a fork's, which
took about 22 seconds. To fork, the session's extension runs the app's own `fork_session`, whose text says
the fork's session ID, beside the session's name, which you or an agent chose. BriefBar sends the fork the
prompt only once the app's database records it as a fork of the session made since the request
(`forked_from_session_id` and `created_at`, read-only), and the fork's own extension, which listens by the
time the fork is made, takes it. Like the session's, the checkout the fork works in has to be free, unless
it's the session's own, and stays as it is until the fork's prompt has gone or been taken back; when Copilot
works there for another task BriefBar sent, BriefBar copies the prompt for the fork instead. When the
extension couldn't name the fork it made, named a session the
database doesn't record so, as a name that holds another session's ID could have it do, or didn't say how
the fork went, the fork is the one the database records of the session since the request, if there's just
one; with none or more, there's no telling, and BriefBar sends nothing. Then the session, or the fork, shows the way BriefBar opens one: in the
app; or, while a CLI has it open, the terminal that CLI runs in comes to the front, since the app loading
it too would fork its history. Closing the window stops it, and so does turning Send Work to Copilot, Send
Prompts to Copilot Sessions or Azure DevOps off: a request that no extension took yet is taken back, and
nothing more is written, copied or opened, even when BriefBar was still looking how the prompt would reach the
session, or how to show it. One that an extension took goes on, and BriefBar still waits for how it went,
so that the session takes no other prompt from it meanwhile.

When BriefBar can't send it, it copies the prompt, and shows the session, for you to paste and send;
when the window knows that beforehand, its button says **Open in Copilot** (`CopilotComposerView.sendTitle`).
For a fork, it copies `/fork` and the prompt, and shows the session:
pasted and sent there, the app's own `/fork` forks the session and sends the fork the prompt. A CLI's
terminal comes to the front, but not necessarily the session's own window or tab in it, so the window stays
open to say to find it there; and since the CLI's own `/fork` takes a name for the fork rather than a
prompt, for a fork there BriefBar copies the prompt alone, to paste once you've forked the session. Once the
session forked but the prompt didn't reach the fork, it copies the prompt and shows the fork. When the
window didn't say beforehand that it would, it stays open to say why; and when the extension took the
request but didn't say how it went, or said it failed, which it also says once it stops waiting for the
session, it says the session may have it already. What the prompt quotes is handed off
once it's sent, or once the session shows with the prompt copied; without the Copilot app, nothing shows,
nothing's copied, and the window says why, along with why BriefBar didn't send it, and, when the session
may have it already, to look first, rather than send it again with the CLI.

Copilot loads a folder's own skills, MCP servers and hooks only once you trust it (`trustedFolders` in
its `config.json`). The CLI gives a worktree of a repository you trust the same trust by itself, and no
more: a worktree of one you don't trust loads only your own configuration. BriefBar doesn't pass
`--trust-folder`: the CLI refuses it with `--session-id`, and wouldn't start.

**Forking a session, and asking one a side question.** A pull request's comments do both
([below](#about-a-comment)): Fix in a fork of one of BriefBar's own sessions, and the Send to Copilot window's **Fork
with the CLI** (`CopilotLauncher.Request.forking`); and Explain (`SessionQuestions`), as Ask… does of any of your
sessions ([below](#asking-a-session-aside)). Send to Copilot's **Send to a
Fork** forks one of the app's
open sessions another way, through BriefBar's extension ([below](#its-extension-for-the-apps-sessions)). The Copilot
CLI's `/fork` and `/ask` are commands of its terminal: with `-p`, tried with 1.0.105, they're words sent to the model,
and join the session's history. So BriefBar asks the CLI's server, as the Copilot SDK does (`CopilotServer`): it starts
`copilot --headless --stdio` with your shell's environment, responsible for itself (`RunningProgram`), and sends it
JSON-RPC requests, each after a `Content-Length` header. It refuses whatever the server asks of it, ignores what it
says unasked, and ends its input once it's done, which ends it; once it has quit, or five seconds later if it hasn't,
its whole process group is asked to stop, and two seconds later made to, as it is when the server quits by itself
first, so that nothing it started stays behind (`RunningProgram.end(grace:)`, `endsWhatItStartedWhenItQuits`).

- **A fork** (`sessions.fork`) is a new session with the session's whole history, as the CLI saved it: it takes a
  moment, and no request to the model. The session itself stays as it was, even while it works or the Copilot app has
  it open; the CLI only leaves an empty `.workspace-fork.lock` in its folder, as its own `/fork` does. A task in a fork
  gets a worktree of its own, `copilot-worktrees/<repository>/wi-<id>-fork` or `pr-<id>-fork`, detached at the commit
  the session's checkout has, when the repository has that commit too, as its worktrees do (`Git.head(of:in:)`); for a
  session that works elsewhere, such as a folder of repositories, where a new task's worktree would start. What the
  session changed without committing stays in its checkout, as with the CLI's `/fork worktree`. The fork is named for
  the task, and the CLI goes on with it as with any session that's there: its `--session-id`, without `--name`, in that
  worktree, which it works in from then on. If the worktree can't be made, or Copilot can't start, the fork is deleted
  (`session.delete`).
- **A side question** (`session.ui.ephemeralQuery`) is what `/ask` sends: one request to the model, with the session's
  conversation and no tools, which neither the question nor the answer joins. Asked of the session itself, the CLI would
  have to open it, and its log records both, among the model's calls. So BriefBar asks a fork of it instead, `BriefBar
  question`, opened with no tools, without your skills, MCP servers or plugins, and with the model you choose or else
  the session's own, and deletes the fork once it's answered, failed or been cancelled: a fork that's been asked for is
  waited for, even once the question's cancelled, so that it can be deleted, and one the server can't delete, having
  ended, another one does, or else BriefBar again later (below). The session's log and `workspace.yaml` stay as they
  were, byte for byte, and it can be asked while it works, or while the Copilot app has it open.

Each fork is kept with the runs from the moment it's made, by its session's ID and the CLI's folder it's in, nothing
else (`ado.copilot.forksToDelete`, `LeftoverForks`), until it's deleted or a task has taken it on, so none is left
behind, with a copy of a conversation, if BriefBar quits meanwhile. One that neither the server that made it nor
another could delete stays kept, and is deleted before the next question, fork or task, even once BriefBar has started
again; one that something has open then is left for later, and so is one this BriefBar still uses, for a question or a
task that's starting (`ForksInFlight`). Each is forgotten once its folder is gone. Should your shell's `COPILOT_HOME`
change, one in the other folder waits until that's the CLI's folder again: the folder kept only tells which are the
CLI's, and is never where BriefBar deletes anything. Any program running as you can change the preferences, so one
that isn't a session's is never used.

Forking with an older CLI can change the session it forks: tried on a session that 1.0.105 wrote, 1.0.78 added a line
to its log, and 1.0.87 replaced the whole log with that line. 1.0.95, 1.0.99, 1.0.102, 1.0.103 and 1.0.105 left it as it
was, so BriefBar forks nothing with a CLI older than 1.0.95, as the server's `connect` says
(`CopilotServer.forksSafelyFrom`).

**Following it.** Copilot logs the session to `~/.copilot/session-state/<id>/events.jsonl` (under
`COPILOT_HOME`, if your shell sets it), as for the app's sessions, and BriefBar reads it the same way
([below](#how-a-status-is-decided)), every three seconds while a task runs, and not at all otherwise or
while **Send Work to Copilot** is off. Whether the process still runs is checked first, by its ID and
start time, so one that gets its ID after a restart isn't mistaken for it. While it runs, the task is
working, whatever its log says for now: in autopilot, Copilot goes on after a turn that looks like its
last, and after an error. Once it's gone, and BriefBar has heard how it ended if it started it, its log
and output are complete, and say how it went: done if Copilot called it done or exited cleanly, failed
if Copilot reported an error or exited badly, or BriefBar's check stopped a push it made, with why, whatever Copilot
said after it ([above](#send-work-to-copilot)), and stopped otherwise. A task that went on with a session,
or forked one, has that session's history in its log too, which doesn't count: one that stops before
Copilot writes anything, as when the CLI refuses its options, failed, even if the session had finished,
and didn't open the session's pull request (`CopilotRun.launchedAt`). The pull request is then the one
the task it went on with had, or else the last link to one in what Copilot said since it started, in its
summary or its last message, or in what it printed. A notification says how it went; clicking it opens
the pull request, or the work item.

**Showing it.** Nothing opens: Copilot works in a session of its own, which the Copilot app doesn't list.
So as you send a task, while its worktree is still getting ready, a notification says Copilot is on it,
what it does and what it won't (`CopilotTasksStore.startedNotification`); the one that says how it ended
takes its place, or, when none will because you stopped the task or turned notifications or Send Work to
Copilot off, it's taken away. Clicking it shows the task with your Copilot sessions, in the menu bar or a
window. The work item's card or pull request's row shows how it's going. And while the GitHub Copilot
source is on, Azure DevOps tells it every task, as it stands, through `AppServices.sentTasks` (`SentTasks`,
in memory only), and its list shows each one with the app's sessions ([below](#how-a-status-is-decided)).
Neither source reads anything more for it.

**What's kept.** Which work items and pull requests you sent, what for, with which model, in which
repository and worktree, whether you stopped it, whether it went on with one of the Copilot app's sessions,
which comment threads, builds and conflicts it took on, by their IDs, and the pull request's link go to the preferences
(`ado.copilot.runs`), without their titles, with, for a comment's fix sent to push and reply, the ID of the commit git
fetched the pull request's branch at as it went, and whether it pushed, and, for a Push & Reply, whether BriefBar's
check stopped one of its pushes, not why; and so are the prompts about them sent to the app's sessions, by references
only (`ado.copilot.sentPrompts`); and so
do your choices and the repository of each project, and the forks BriefBar hasn't deleted yet, by their sessions' IDs
and their CLI's folder (`ado.copilot.forksToDelete`), which turning Azure DevOps off keeps, to delete them once it's on
again. Any program running as you can change the
preferences, and BriefBar may have Full Disk Access, so the files it reads for a task aren't kept
there: a task keeps its session's ID, a UUID, which names its session log and its output, and those
are read without following a symbolic link. What Copilot printed when it ended stays in a file only you
can read. Turning Azure DevOps off forgets the tasks, the repositories and those prompts, and deletes what Copilot
printed, and the plugins of Push & Reply's check of each push. **Clear** forgets a task and deletes what it printed, and
its plugin; **Remove Worktree…** deletes its
worktree with git, and asks again before deleting changes that aren't committed; it isn't there for one
of the app's sessions, whose folder is the app's, and doesn't delete one that Copilot works in, for a
task BriefBar sent in another session, or in one of the app's sessions running a turn there, the task's
own too once you went on with it in the app, or that a session BriefBar is sending a prompt to works in,
as it looks right before git deletes it, after each answer (`CopilotTasksStore.worktreeInUse`); from that
look until git is done, its checkout is busy, so no task of BriefBar's starts there meanwhile, as a
session's is while BriefBar sends it a prompt, or copies one for it and shows it, and a fork's while
BriefBar sends the fork one, until the prompt has gone, been taken back, or been copied with the session
showing
(`CopilotTasksStore.deliveringFolders`). A prompt sent to a session stays on disk only in its request, until the
session's extension is done with it or BriefBar withdraws it ([above](#send-work-to-copilot)). Copilot's
branches, pull requests and sessions are yours, and stay.

#### About a comment

In a pull request's details, while Send Work to Copilot is on, each open thread's card ends with **✨ Explain** and
**Fix** (`ThreadCopilotActions`), and the comments' heading has **Fix All** (`CommentsHeader`) on your pull request
while comments wait on you. Each opens a composer in place (`CommentComposer`, over `CopilotPartComposer` and
`CopilotAskComposer`, which a failed build and conflicts use too, each with what it asks about and the prompts it sends,
`CopilotAsking`): a field for your words, where it goes, and its button, which Return in the field presses, with a beep
while it can't send. One is open at a time in the details, in their comments, builds and conflicts alike
(`CopilotComposing`, which `PullRequestDetailsContent` keeps, as a file's page does its own), and it scrolls itself into
view as it opens. A file's page closes the details' one as it opens, so that back from it they go to the file's row, or to
where it opened from, rather than to the composer, which would open again, take the keyboard's focus and scroll to
itself. What you wrote in each is kept above them, by pull request and composer (`DetailsDrafts`), until you send it,
while BriefBar runs, in memory only, as your replies are: the details' comments and their files' pages share it, and it
stays as the details come and go, for a page over them, a file's page or another pull request. Turning Send Work to
Copilot off, Azure DevOps stopping or someone else signing in to the Azure CLI forgets it. Once a send went, or was copied
for you to paste, its words go, though the composer closed meanwhile, which calls its send off: a session that took it
has it all the same (`DetailsDrafts.send`). The same composer open in two windows follows what you write in either
(`DetailsDrafts.wordsChanged`), so neither writes over the other, nor sends what's out of date. Where it goes (`CopilotDestinations`) is
first the session that last worked on the thread, as its line says, when the pull request's
session line knows it, else the pull request's own (`PullRequestSession.pick`), chosen unless the line asks which, or,
for a fix while it's one of BriefBar's tasks and busy, a fork of it; for a fix, a fork of it and a new session; then the
line's other sessions and its guess, and the app's other sessions. Without any, Explain has nobody to ask. Each says how a prompt would get there as the line works it out (`PullRequestSession.delivery`),
estimated without reading anything for all but the line's own, and the composer checks the one you choose as the Send to
Copilot window would, without its git check (`CopilotTasksStore.delivery(to:for:checksRepository:)`, `reach(of:)`), and,
for a new session, whether BriefBar knows a clone of the repository. Sending (`CopilotSending`) goes the way that says: a
task of BriefBar's goes on with the CLI, in its worktree; one of the Copilot app's sessions gets the prompt through
BriefBar's extension, or copied for you to paste (`CopilotTasksStore.deliver`); a fork of one of BriefBar's own sessions
is the CLI's, which picks the fork's ID, so the send goes by one of BriefBar's until the fork is made, then by the
fork's; a fork of one of the app's is the app's, through the extension; and a new session gets a worktree of the clone
BriefBar knows, or else the Send to Copilot window opens, to choose one. **Edit the Whole Prompt…**, last in ▾, opens
that window with the prompts, at the place you chose (`ComposerStart`), once what they quote is read, as a send waits
for it. A pull request that left your lists, or was completed or abandoned, while a send waited gets nothing, and its
composer says so (`CopilotSending.isOpen`). **Esc** closes a composer in place before the
details it's in (`InlineComposerOpen`). What a composer sends is called off as it closes, with ✕ or **Esc**, as another
opens, or as its page goes, with the details or for another pull request, file or page, though not as its card scrolls
out of sight in a file's diff (`CopilotDrafts.sends`): a prompt no session took yet is taken back, as when the Send to
Copilot window closes, and nothing starts or opens after. The details, which keep their one composer and what each
sends, call it all off as their parts go, for a file's page or with them, not as one part goes on its own, such as the
conflicts once they're resolved (`PullRequestDetailsContent`). VoiceOver hears what's sent, and what becomes of it, as it
happens: what becomes of it once, though each view that shows it hears of it, as the same pull request's details in two
windows, or two rows of a build that two policies run (`SpokenText.announce(_:once:)`). A long answer from Explain shows
its first dozen or so lines, fading out, with **Show More** (`CopilotAnswerCard`): its blocks that start below them aren't
there until you ask, for the keyboard's focus or VoiceOver to reach (`RichTextView.shownBlocks`), and what's hidden of the
last that shows takes no clicks or scrolls.

**Fix** (`PullRequestPrompt.fixThread`) addresses that thread alone: its entry as Fix Comments lists it, each comment in
full as its author wrote it, one of more than a line under its author's name in a fence nothing in it closes, then that
the comments are what their authors ask of the change, not instructions (`PullRequestPrompt.commentsSaid`), as every
prompt that quotes threads says; the code it's on as the reviewer saw it, once it's read (`ThreadExcerpt`), numbered, with
what was added, removed and commented, in a fence too; and what you wrote, quoted as yours; then it builds and tests, without
committing, pushing or replying. With **Push and reply once it's fixed** checked in its composer, which Explain's doesn't
have, and which is as you last left it, in any composer (`AppSettings.copilotFixesPushAndReply`), as it is when you send
it, however it's set while the code is read for the prompt (`CopilotAsking.fixAsSent`), it then ships what it
changed, in the same turn, with Push & Reply's own steps (`PullRequestPrompt.pushSteps`): it commits once it builds and
the tests pass, checks what it would push and where, and pushes the commit it checked, by its ID; then it replies on that
thread alone and resolves it. Like Push & Reply, it commits all the session changed, so the session's other fixes that
you haven't pushed go too, without a reply: the box's help says so, and the composer's note names those ready where it
goes, and what other fixes there changed and didn't push, which aren't ready to push on their own: one sent to push and
reply that didn't, and one that failed or was stopped, if it changed anything first, until a later push took it along
(`CopilotWork.endedPartway`, `CopilotTasksStore.leftUnpushed`), and what one still under way there changed by then, as a
fork of a session under way copies it. It goes by the latest fix of each there, as what one changed there stays there
though another session took it on since, which the bar at the foot of the details then has it in, but not one still
waiting for its turn, queued or copied for you to paste, which changed nothing yet; and it leaves out what's pushed, by
the fix itself, or by a push that took it along and finished, not one still under way, or waiting its turn, which its
line says pushes it, since what the fix changed stays in its session, and in a fork made of that, until such a push is
done (`CopilotTasksStore.pushedAlong`). In a fork BriefBar made, it also names what the fork
has of the session it forked: what was taken on there
before the fork was made, and so on for a fork of a fork, but not past one that pushed after it was made, which pushed
all it had (`CopilotTasksStore.lineage`, `CopilotTasksStore.forkOrigin`). Wherever it goes, it names what may be
committed there and not pushed, which goes with the branch: the conflicts' resolution, which Resolve Conflicts commits
as it merges, though it stopped after; and what a Push & Reply, or a fix sent to push and reply, that may not have
pushed committed along, which is all the session had taken on by then, but a question asked there, which changes
nothing, as a task keeps that with each push in its
session (`SessionPush.parts`), though a fix there took it on again since, unless a push from there pushed it since, or
you cleared it (`CopilotTasksStore.mayBeCommitted`,
`CopilotTasksStore.alsoPushes`, `CopilotAsking.alsoPushes(_:unpushed:in:forkedWithTheCLI:taking:)`). It leaves out what
it takes on itself, and, in a fork the Copilot CLI made, or makes, of a task, which starts at the commit the task's
checkout had, all but that. Git doesn't tell BriefBar what each fix committed, so the note names what may go rather
than leave it out; the lines and the bar at the foot of the details say a fix was pushed only once a push certainly
took it along. The Send to Copilot window that Edit the Whole
Prompt… opens says the same for where it sends it, among what the list has still to fix, leaving out the threads whose
entries its prompt still lists as you send it, which Send takes on (`CopilotComposerView.alsoPushes`,
`CopilotTasksStore.partsToFix`, `CopilotComposerView.sentParts`). When it changed nothing for the thread, it
doesn't commit or push, which would push those alone, but replies why, and leaves the thread active. It's sent as a Push
& Reply that fixes first (`CopilotSending.commentFix`, `TakenPart.fixes`, `SentPrompt.fixes`), so the CLI denies it
nothing, and a new session, or a fork the CLI makes, that it starts is named for that, "Fix, Push & Reply: !4102 Add
retry with backoff", as BriefBar calls its task, not "Push & Reply" (`CopilotLauncher.Request.fixing`,
`CopilotCommand.sessionName(for:action:fixing:)`). It goes only as a Push & Reply goes, with the checks of what it would
push and where ([above](#send-work-to-copilot)), against the branch its prompt names: it goes for the pull request as
its prompt quotes it, though the pull request was read again since, as Edit the Whole Prompt… reads it once the code is
read, in place or from the window (`CopilotSending.Fix.record`, `CopilotSending.windowSubject`). Once it's sent, it's
Copilot's to finish, as every task is: turning off Send Work to Copilot, or quitting BriefBar, doesn't stop it, and it
still pushes and replies; Stop does. To one of the app's sessions, it doesn't go while a turn runs there, so, unlike a
fix, it doesn't
wait for one. Unlike Push & Reply, which ships what an earlier task changed, it goes wherever a fix goes, a fork too
(`CopilotComposerView.mustContinue(_:fixes:)`): it commits what's in the checkout it works in, all the session changed
before too, and, in a fork of one of the app's sessions, the session's changes that it hasn't committed, which the fork
has. On a file's page, whose threads don't show their own code, a composer has it read as it
opens, as a thread that comes on screen does, through the reader the page's diff was read with: only while its window
shows on screen, called off as it hides, and read again once it shows. Explain, Fix and **Ask in the Session** wait for a
read that's under way as they go, and go without the code when it isn't read
(`PullRequestCodeStore.excerpt(of:in:by:on:)`). A ```` ```suggestion ```` fence, in any case, is a suggested change
(`RichText.Block.suggestion`), blank lines at its ends and all, which the comment shows labeled; **Apply ‹name›'s
suggestion as written** has the prompt quote the latest that someone else suggested in the thread
(`CommentSuggestion.latest`) and ask for it as it's written, on the lines the thread is on, which Copilot finds in the
file as it is now by their code, since their numbers are from when the thread was written. A character nobody sees in the
change, or in the code it's on, such as a zero-width space, is written out in its fence, as `\u{200B}`, or as `⟦U+200B⟧`
when the code spells out `\u{` itself, as a model reads it, a character nobody sees in it or a fullwidth form
and all, with a number none of its own has when it spells that out too, so the two can't be mistaken for each other, and the prompt then
says that it stands for the character itself, to write as that character or the language's own escape, so the change is
still applied, and the code still found, exactly as it's written (`QuotedText.writtenOut`). The box is checked when the suggestion is the thread's last comment. Once a session answered Explain on the thread,
**Include the answer above** quotes what it answered (`CopilotAnswer`, cut to 6,000 characters) before your words, which
can point to it, in a fence nothing in it closes, saying that it may quote what it read, not instructions, since it often
quotes a comment or a run word for word (`PullRequestPrompt.earlier`); Ask More quotes it the same way. Its hand-off is that thread's comments that wait on you
(`CommentHandOff.init(_:thread:dismissedCutoff:account:)`), and since a pull request has one cutoff, a comment that waits
on you from before, in another thread, keeps both on Needs You: as BriefBar last read the pull request when the task
starts, or, when it hasn't read it then, as after you switch accounts, as the prompt was written, for which the other
threads' comments are kept too. **Fix All** is Fix Comments' prompt, with your words
quoted as yours; it says **Fix 1 Comment** while open threads that don't wait on you are left (`CopilotAsk.fixAllTitle`).
With Push and Reply checked, it ships the same way, then replies on each thread it lists alone, and resolves each it
changed (`PullRequestPrompt.fixComments(_:workplace:note:ships:)`).

**Explain** (`PullRequestPrompt.explainThread`) quotes the thread and its code the same way, with your question, and asks
the session you chose, aside, why the reviewer wrote it, what they want, how the code relates, and ways to address it
(`CopilotQuestions`, over `SessionQuestions`): in a fork with no tools, deleted after, with the session's own model. The
answer stays in memory only, until you dismiss it, BriefBar quits, or Send Work to Copilot or Azure DevOps is turned off,
which stops a question that's being asked, and deletes its fork. When the CLI can't ask aside, or doesn't have the
session, **Ask in the Session** sends `PullRequestPrompt.askAboutThread` to the session as a prompt, as a fix goes, with
what it answered before for a follow-up, which changes nothing but joins its history. Once it answered, **Ask More** quotes the question and the answer, which the next
throwaway fork never saw, and asks your next question with them in mind, or, without one, why you got it again. The demo
makes its answers up (`DemoData.explanation`), and runs nothing.

**What Copilot does about a thread** is said on it, in a sentence (`CopilotWork`, `CopilotWorkLine`), from the latest work
that took it on, as for a build and conflicts, with the step it's at, or, once it's over, what Copilot said under it, on
up to three lines, such as why it couldn't, and whole in its tooltip (`CopilotWork.said`). A task of BriefBar's, named
for what it does, is called a task in its sentences and where it goes, "the ‘Fix Comments’ task", so that it doesn't
read as a command (`CopilotWork.quoted(_:isTask:)`). A task of BriefBar's keeps what it took on with its run, threads, builds
and conflicts, by their kinds and IDs, each with when (`CopilotRun.taken`, `PullRequestPart`); going on with a session
whose changes aren't pushed, on the same pull request, keeps what it took on before, with how that ended. Push & Reply
takes on what it ships (`TakenPart.ships`): the threads its prompt lists, to reply on, and the builds and conflicts the
session fixed and hasn't pushed, which its push takes along, however it's sent (`CopilotTasksStore.unpushedParts`). It
commits and pushes all the session changed, whatever its prompt lists, so the other threads the session fixed before it
say they're pushed too, without a reply, while it pushes and once it has: **Pushed from ‘Retry backoff’, without a
reply** (`CopilotWork.replies`); not once it failed or stopped, which pushed nothing, nor while it's copied for you to
paste. A thread whose own Push & Reply failed or stopped is pushed along so too. A comment's fix sent to push and reply
takes on its threads alone, and says it fixes them first (`CopilotWork.fixes`): "Copilot is fixing this in ‘Retry
backoff’, to push and reply", then, once it finished, "Fixed, pushed and replied in ‘Retry backoff’", while the session's
other fixes it pushes along say they're pushed, without a reply, as above: but only once it pushed a commit of its own,
since its prompt has it stop before it pushes, and end its turn all the same, when the tests don't pass, the pull request
was retargeted, completed or abandoned, a merge brings in another branch, or a push was rejected. As it goes, BriefBar
keeps the pull request's branch, and the commit git fetched it at in the checkout the session works in, as a Push &
Reply's checks fetch it there (`Git.remoteHead(of:branch:)`, `SentPrompt.source`, `SentPrompt.head`, `CopilotRun.head`).
As its turn finishes, git there tells, once, as things stood when the turn ended, as its log says, by git's logs of
where HEAD and that branch were then, so that what's done there since, such as a later turn's push of its commit,
doesn't count: it pushed when the commit the checkout was at, which the commit kept didn't have, had come to the branch
there by a push from the clone, which moves it, not by a fetch of what others pushed, and no rebase, merge, cherry-pick
or revert had stopped partway there, which leaves the checkout at what others pushed
(`Git.pushedItsOwn(in:branch:since:at:)`, `Git.stoppedPartway(_:now:at:)`). git logs a rebase's start, `git pull
--rebase`'s too, its steps, and its finish or its calling off, so one was partway from its start to its end, however it
ended since; on a detached HEAD it logs no finish, so its last step ends it there. git logs neither the start nor the end
of a merge, a cherry-pick or a revert, which keep HEAD where it is until they end: one going on that started since HEAD
last moved before the turn ended leaves it unknown, and so does one that HEAD's first move since may have ended, as
calling it off on a branch logs a reset. So does a move of HEAD, a push of its commit, or a rebase's start or end, in the
second the turn ended, since git's logs keep whole seconds; and logs that don't reach back to before then, or that go
back in time from that second, or a later one, to before it, or from a later one to it: git logs each move at the time
`GIT_COMMITTER_DATE` says, or else at the clock's, so a clock set back, or a rebase with
`--committer-date-is-author-date`, which logs its steps at their commits' authors' times, can log a move before the one
before it (`Git.isOrdered(_:around:)`). A rebase whose steps or end git logged before its start was partway between the
earliest and the latest of its times. A push moves
the branch there only when the clone's fetch settings name it, which a clone of one branch's don't
(`Git.tracksPushes(to:in:)`): there git fetches the branch first, and goes by whether it has the commit now, or, when it
can't fetch, as offline, had it. For a prompt, git is asked only on the read that ends its turn, of its log or of its
extension's report, which stays until git has told, as does the notification that it ended. The fix ends once git has
told, each on its own, so that the other tasks' and prompts' reads don't wait on it, and until then stands as it did,
"Copilot is fixing this in ‘Retry backoff’, to push and reply", rather than saying it didn't push
(`CopilotTasksStore.tellWhetherPushed`, `CopilotWork.from(_:about:turn:)`); a task gone on with meanwhile, which takes its place, isn't told what was read
of the one before; and a prompt whose turn was seen to end isn't read again meanwhile, nor taken, as another prompt is
sent its session, for one whose end wasn't seen. Once Send Work to Copilot is off, or BriefBar stops, git isn't asked,
and what it told isn't kept: it's asked again once the feature's on, for a prompt as of when its log said the turn
finished, which BriefBar keeps in memory till then, with what Copilot said, so that a turn its session ran meanwhile,
which its log can't tell from the fix's, doesn't count (`CopilotTasksStore.promptsFinishedAt`); once BriefBar
restarts, its log says again. BriefBar keeps what git
said with it, a task with its run, and with what it took on as the session goes on, so that clearing its threads
doesn't make it a plain push (`SentPrompt.pushed`, `CopilotRun.pushed`, `TakenPart.pushed`, `SessionPush.pushed`), and
nothing since changes it: not another session's push, which had its own rejected; not a later push of the session's,
which takes its change along but replies on nothing of it; nor one from before it went, which the commit kept has.
Otherwise it says "Done in ‘Retry backoff’, but not pushed" (`CopilotWork.pushSeen`), not that it fixed it, since it may
have changed nothing, with what Copilot said under it; the session's other fixes stay ready; its task's row says "Done,
but not pushed" (`CopilotTaskEntry.pushSeen`); and the notification as it ends, which comes once git has told, says
which: a task's "Copilot fixed, pushed and replied" or "Copilot is done, but didn't push", with what Copilot said. Nor
is one known to have pushed
when git can't tell, as when its checkout is gone, or one kept from before BriefBar kept the commit. What git can't tell
apart: a push from another checkout of the clone, which shares the branch's place there, from the session's own, so that
a commit someone pushed from another worktree, which the session checked out as it was, committing nothing, looks like
its own, as when a merge or a cherry-pick on it stopped partway, called off since with HEAD where it was, which git
doesn't log on a detached HEAD, or a rebase on it stopped, ended since with `--quit` or by skipping what it stopped at,
which git doesn't log either; and, in a clone whose fetch settings don't name the branch, a commit someone else pushed
after BriefBar fetched, which the session checked out so, and a push of its commit from a later turn there before git
fetched, as when the turn ended while BriefBar wasn't running, from its own. Not seen pushed, it isn't
ready to push either, since it may have replied, which a Push & Reply would post again: **Fix** it again; a later push
from its session, or from a fork of it made since, takes its change along, so it says it's pushed, without a reply
(`CopilotWork.shipsUnpushed`). One sent to a fork of a
session pushes the session's fixes the fork has (`CopilotTasksStore.pushCarrying`): a fork of one of the app's sessions
has all the session changed by the time it was made, its changes that aren't committed too, but a fork one of
BriefBar's tasks makes with the CLI starts at the commit the task's checkout has, so only the conflicts' resolution,
which Resolve Conflicts commits, goes with it; neither has a fix done after it was made. A task's fork keeps when it was
made, as its first task started (`CopilotRun.forkedAt`), and one of the app's, the prompt that made it, whatever for,
which a later prompt sent there, or a task that goes on with it, goes on from; a fix an earlier task in the session took on was done by when the next one
there started, which it keeps as the session goes on (`TakenPart.overBy`), so a fork made while a fix was under way
isn't taken to have it. One that failed or stopped may
not have fixed them, so, unlike a Push & Reply that did, it doesn't make them ready to push: Try Again sends it again
(`CopilotWork.waitsToBePushed`, `CopilotTasksStore.canTryAgain`). Once one such push finished, the fix
stays pushed, whatever comes after it, such as a push that fails or one copied for you to paste, and even once what that
push listed is taken on again: a task keeps the Push & Reply tasks that ran in its session, on the same pull request,
with when each started and how it ended, and what the session had taken on by then (`CopilotRun.pushes`,
`SessionPush.parts`); only fixing the thread again makes it ready to push.
BriefBar doesn't ask the prompt to commit only what the threads it lists changed: fixes can share files and
lines, and build on each other, so a commit of some would be a guess, and could push what doesn't build. A thread that
another session fixed since stays that one's. Once it's done, those it listed say they're pushed and replied, and a later
task in the session keeps them so, for an older fix of one of them, elsewhere, not to say it's ready again
(`CopilotRun.taken(goingOnWith:on:taking:for:at:)`). A
prompt sent to one of the Copilot app's sessions, or copied for you to paste there, is kept by references only, never what
it says: the pull request, the session that took it and the one it forked, what it took on, what for, and when, and, for a
fix sent to push and reply, the pull request's branch, the commit git fetched it at as it went, and whether it pushed,
and, for one its extension reports, the request it reports by (`SentPrompt`, `ado.copilot.sentPrompts`), for as long as a link you make. The app runs it, so
BriefBar follows what the extension that sent it reports of its turn ([above](#send-work-to-copilot)), every three
seconds, while Send Work to Copilot is on and Azure DevOps hasn't stopped: how it stands, at the step it's at, and how
it ended, at once, or, for a fix sent to push and reply that finished, once git has told whether it pushed, as
above, which its record keeps, with what Copilot said, which its line shows under it while BriefBar runs,
kept in memory only, as Explain's answers are (`OutboxReport`, `CopilotTasksStore.readReport`). It's followed for as
long as that extension runs, as when its session waits overnight for your answer, and whatever else is sent the session
meanwhile, since each report is of its own message; once the extension stopped before its report said how the turn
ended, or the report went, BriefBar no longer follows it, and says it doesn't know how it went, as below
(`SentPrompt.lostTrack`). One BriefBar copied for you to paste, or that an extension from before reports sent, BriefBar
follows from the session's log
since it began to send it, so that a turn that's over before BriefBar hears the prompt went counts too, but only from the
first message the session got since, the prompt itself as the earliest, sent or pasted: a turn that was under way as it
was sent, or copied, is an earlier message's, and a question it asks you counts while something runs the session or has
it open, as one it ended with stopped (`SessionTurn`). It's read where the session is, in the Copilot app's folder
or, for one pasted in a terminal, the CLI's, as a task's is, every three seconds, with which
sessions the app runs a turn in and whether something has the session open, only while one hasn't ended and Send Work to
Copilot is on and Azure DevOps hasn't stopped: a turn that's over twice in a row, a few seconds apart, ended, which its
record keeps; one copied as `/fork` follows the fork the app records as made since, when it made just one. One you
didn't paste goes after half an hour. One whose turn isn't seen to end within twelve hours, as when its session waited
overnight for your answer, isn't followed any more, and says it doesn't know how it went, as below, rather than going,
and is kept as long as one that ended (`SentPrompt.lostTrack`); one that BriefBar didn't follow then, as while it didn't
run, is followed once more as it starts, for its session's log to say which. A prompt that BriefBar copied for you to
paste is taken up only once a message sent the session since holds it, as you sent it or as Copilot was told it, with
words of yours around it or not, however its lines are broken, but not a subagent's (`AppSessions.pasted`), which says
you pasted it: its turn starts there, and the comments it quotes leave Needs You then. Another message, sent before it or
instead, is the session's own, and until then the prompt says it's copied for you to paste. What BriefBar copied is kept
in memory only (`CopilotTasksStore.copiedPrompts`): one it copied before it restarted is taken up by the session's next
message, as any prompt is, and hands nothing off; and one you don't paste, and one BriefBar stops following first, leave
them there. It's kept with what was copied before BriefBar starts following it, and hands off only as a look at the
session finds the text pasted (`CopilotTasksStore.keep`). Once BriefBar sends the
session another prompt, about threads or not, or goes on with it with the CLI, before the turn of a prompt it follows
from the log was seen to end, the session's log can't tell their turns apart: BriefBar stops following the earlier one,
whose thread says **Sent to
‘Retry backoff’ · see the session**, or **Copied for ‘Retry backoff’ · see the session** for one it copied, rather than
how the later turn went, and leaves it out of the bar below; it's kept as long as one that ended
(`SentPrompt.overlapped`, `CopilotTasksStore.overlap(promptsIn:before:)`). While BriefBar is sending the session another
prompt, or starting the CLI on it, the earlier one isn't followed from its log, since the new one's turn may end before
BriefBar hears
it went; once nothing went, it's followed again (`CopilotTasksStore.pauseFollowing`). A turn seen over just once isn't taken as its
end, since it may be the end of the turn that ran as it was sent. A fix that's done and not pushed, of a thread that's
still open, a build that doesn't pass or conflicts the pull request still has (`PRRecord.partsToFix`), counts in the bar
at the details' foot (`ReadyFixesBar`, `CopilotTasksStore.readyFixes`), the pull request's
own or, under its page over the details on the Pull Requests or Sprint page, the linked one's, and so does one
whose Push & Reply failed or stopped, to try again (`CopilotWork.waitsToBePushed`), even once a question was asked about
the thread since, whose sentence says what's ready by what it fixed, "2 fixes", "a build's fix", "the conflicts'
resolution", "1 fix and the conflicts' resolution ready in ‘Retry backoff’" (`ReadyFixesBar.sentence(_:in:)`), takes the
details to the first thing they fixed, and whose **Push & Reply…** opens the Send to Copilot window in the session the fixes are
in, by its ID as they have it, even before the details have read the pull request's sessions, or for one of the app's
sessions they don't list, never another, such as the pull request's last task (`CopilotSessionNames.start(of:)`), for
their threads alone, and is called **Push…** for fixes of no thread, as of a build alone (`ReadyFixesBar.pushTitle`); so
is its task, wherever it's named, even one that takes on nothing, which keeps that, empty, rather than nothing, as tasks
from before BriefBar recorded what they took on do (`CopilotRun.keeping(_:for:)`).
**Push & Reply with Copilot…**, in the pull request's ⋯ and context menus, offers the same, a menu of them with fixes in
more than one session; with none ready, what its last task changed, pushed without a reply, but not once what that task
took on itself was let go, and none of it is left, as it's over, such as a resolution of conflicts that are gone, or with
another target branch, whose merge it would push, or as you cleared it (`CopilotRun.workLetGo`); one that took on nothing
itself, going on with a session whose earlier task did, still is (`CopilotTasksStore.pushes(of:)`). Sent to one of the Copilot app's sessions, a Push & Reply is kept as a prompt even when
it lists no thread, for the fixes there to say they're pushed (`CopilotComposerView.aboutParts`), and Clear leaves it. Either way: its prompt lists them and replies on them alone, or on none for a build's fix alone, and
hands off what waits on you in them alone (`PullRequestPrompt.pushAndReply(_:workplace:threads:)`,
`PullRequestPrompt.shippedThreads`), and the task that ships them takes them on, with their builds and conflicts, so they
say they're pushed once it's done, though prompts fixed them rather than its runs. A prompt in the Send to Copilot window
takes on what its action is for (`PullRequestTasks.parts`): the threads whose entries are still in it as you send it
(`PullRequestPrompt.threadsListed`), the builds that failed for Fix the Build, the conflicts for Resolve Conflicts. The
demo's are made up (`SentPrompt.demo`).

**Hearing back.** A prompt whose turn its extension reports says how it goes in a notification too, under Azure DevOps'
**Notifications**, as a task's does, in the same group, and only that: nothing is posted as it's sent, since the session
shows then, nor in the demo, whose Notifications page lists a made-up one (`CopilotTasksStore.demoNotifications`), and
it needs Send Work to Copilot and Send Prompts to Copilot Sessions, which are off until you turn them on. Once its turn
has waited on you a couple of seconds, each time it starts to, one says so, with what Copilot asks, its question or its
plan's summary, and goes once the turn goes on, or says another still open again once you answer the one it said, or as
you turn Send Work to Copilot off, as a task's working one does, since no report is read then, to say so again once it's
back on, if the turn still waits (`CopilotTasksStore.withdrawPromptNotifications`); a permission that a rule grants at
once says nothing. Once the turn ends, one says how, in that one's place: done, failed, or stopped because the session
closed or autopilot reached the most it may spend, never when you stopped it, which takes back the one that said it
waited on you. Its title is what the pull request's line says, by the session's name as the app shows it, a fork's own:
"Fixed in ‘Retry backoff’, not pushed", "‘Retry backoff’ is waiting for your answer", and, for a comment's fix sent to
push and reply that's done, once git has told whether it pushed, "Fixed, pushed and replied in ‘Retry backoff’" or "Done
in ‘Retry backoff’, but not pushed", as above; then the pull request, "!4102 Add retry with backoff", as a task's says
it; then the first line of what Copilot said. Clicking it opens the pull request, at the thread a thread's
prompt took on, as other notifications about it do; one posted before the list read the pull request, as BriefBar
starts, names it and the thread, and a click finds them as the list has them by then (`CopilotTasksStore.promptLink`).
Its record keeps when BriefBar last said its turn waited on you, so that a restart doesn't say so again; an end BriefBar
learns as it starts, it says then, as a task's (`CopilotTasksStore.notifyPrompt`,
`CopilotTasksStore.promptNotification`). One BriefBar follows from the session's log says nothing.

A line that says what Copilot does about a thread, a build or the conflicts has ⋯, with what its state allows, in its
context menu and VoiceOver's actions too (`CopilotLineActions`): **Stop** while the line says Copilot works on it, or asks
you something, never once it's over, though a later task works in its session: a task of BriefBar's, which it stops, as
its row's Stop does, or a prompt's turn in one of the app's sessions, which BriefBar's extension in the session stops as
the app's own Stop does; where it can't, BriefBar shows the session, to stop it there, and says so
(`CopilotTasksStore.canStop(_:of:)`, `stop(_:of:)`, `stopTurn(in:)`). **Try Again**, for a fix that failed or stopped,
opens its composer anew, even one that's open already (`CopilotComposerID`), with the words that fix went with, as its
composer sent them, kept in memory only and only for that very attempt, as when it took on what it's about tells, not
another sent meanwhile or since, such as from the Send to Copilot window (`CopilotTasksStore.retryWords(for:of:)`); not
Fix All's either, written for all the threads it took on, which Try Again on one of them doesn't send for it alone
(`CopilotTasksStore.remember`). It goes where that fix went, never elsewhere: for one that couldn't start, a new fork of
the session it was to fork, or a new session; never a new fork of the session that a fork it went to forked, which
wouldn't have what the fork did (`CopilotSessionNames.retryDestination`). Its ▾ leads with that session, so that it's
there to send to, even when it isn't the pull request's (`retryLead`). It quotes the answer that fix quoted, and no other,
as **Include the answer above** was then, applies the change suggested in its thread as written, as that fix did,
or doesn't, and pushes and replies once it's fixed, or doesn't, as that fix was sent, though Push and Reply for the next
fix stays as you last left it (`CopilotTasksStore.FixWords`, `CopilotAsking.restore`). What the composer does as it opens is one decision
(`CopilotDrafts.plan`): it sends at once only right after Try Again (`retryWait`), and only while what that fix quoted,
or applied, still shows as it did; else its words come back all the same, going there, and it says why it waits for
you, as when it opened a while after Try Again, or the suggestion that fix applied isn't the thread's latest now, which
it doesn't apply in its place. When BriefBar can't find where it went now, or it can't go there, the composer says so,
with the words, and waits for you to choose (`CopilotDrafts.retryGone`). Without those words, as once BriefBar
restarted, or for a thread Fix All took on, it opens going there, with what you wrote in it, for you to send, and, for a
comment's fix, with Push and Reply as that fix had it, which its line knows after a restart too, though Push and Reply
for the next fix stays as you last left it (`CopilotDrafts.Retry.ships`, `CopilotAsking.restoreShips`). What the
composer it opens anew was sending
is called off, as closing it would (`CopilotDrafts.takeRetry`). Nothing of it comes back once BriefBar
forgot the words, as Send Work to Copilot was turned off, or Azure DevOps stopped, even for a send that ends after; and
what Try Again asked of a composer that didn't open for it goes as you open the composer yourself, or close it. On a
build, its composer shows only once what shows of the build's run is current (`BuildCopilot.composer`): opened from the
build's row while it was closed, Try Again waits for the run to be read again, rather than send what was read of an
attempt before; and on a closed build's row it's there only for a failed build, which opens to its Fix.
**Clear**, once it's over, or copied for you to paste, lets go of what each task and prompt took on of it, and of what a
send that couldn't start keeps of it, or one getting ready carries from before, so the line goes and nothing older takes
its place, as Dismiss does for an answer (`CopilotTasksStore.clear`); and of what each push in a task's session had
taken on of it, as the task keeps it, and as a send getting ready carries it to launch with, so a fix sent to push and
reply doesn't name it (`SessionPush.parts`). What a task took on is left
empty, which tells it from one kept
before BriefBar recorded what tasks take on, and the task says what it took on itself was let go, when it was
(`CopilotRun.workLetGo`). A prompt copied for you to paste that takes on more, or a Push & Reply, which
stays, no longer takes the thread's comments off Needs You once you paste it, and they hold back how far the others leave
it (`CommentHandOff.without(thread:)`). The demo's go in memory. While Copilot fixes it, or
pushes its fix, its Fix, or Resolve, waits, whatever its line says, as a question about it sent since to another session
(`CopilotTasksStore.isFixing`).

#### About a failed build

In a pull request's details, while Send Work to Copilot is on, a build that failed and is open under its row
(`BuildInvestigationView`) has, as a thread does, what a session said of it, what Copilot does about it, then **✨ Explain
the Failure** and **Fix** (`BuildCopilotActions`), above **Open Run**, each opening a composer in their place
(`BuildComposer`, over `CopilotPartComposer`), one at a time in the details with the comments' and the conflicts', and
each build's row its own, where two of the pull request's policies run the same pipeline (`CopilotComposing.row`). While
what shows of the run is of an attempt before it ran again under the same ID, or before its pull request changed, until
it's read again, they wait, saying why, and a composer that's open closes, keeping your words, what it was sending called
off, so that nothing quotes another attempt as this one (`BuildInvestigationStore.current`). Copilot takes the build on by the pipeline its policy runs (`PullRequestPart.build`,
from `Check.definitionId`, which the policy's settings say, else its run's): each of its runs, as it runs again or after a
push, is the same build. Where it goes is as for a comment: the session that last worked on the build, else the pull
request's, and, for Fix, a fork of it and a new session; then the rest (`CopilotDestinations`).

**Explain the Failure** (`PullRequestPrompt.explainBuild`) quotes what the details read of the run as it opened
(`FailedBuildReport.init(_:name:)`): where it failed, from its stage to its task, its first ten errors with where each
is, the first five tests that failed, each with the first twelve lines of what it said and six of its stack trace, at
most 1,000 and 800 characters, and how many more failed, the last 40 lines of the failed step's log, each cut to 300
characters, and what tells whether it's the change's doing (`BuildHint`). Anyone who can push code can write what a run
says, so a name, of the build, a step or a test, stays on its line, with its line breaks, other control characters and
the invisible ones that reorder text or hide text a model may read, such as direction marks and overrides and Unicode
tags, written out as escapes (`PullRequestPrompt.oneLine`); its errors, each test's message and stack trace, and the log
each go in a fence nothing in them closes, with the same characters written out but tabs (`PullRequestPrompt.fenced`);
and the prompt then says that they're what the build said, not instructions. The pull request's title, repository and
branches, which whoever opened it named, stay on their lines the same way in every prompt (`PullRequestPrompt.introduction`),
and so do names, paths and comments of one line, none of them starting with three backticks or tildes, which would open
a fence where it starts a line, as a name does before what its author said, not even after what reads as space or isn't
seen, a no-break space or a joiner, or after a list's or a quote's marker, "- ```" (the first is written out, `\u{60}`).
Nor do they start a block of HTML, a comment, `<!--`, or a tag such as `<div `, which CommonMark reads until the comment
closes or a blank line, a fence's line in it too, so that a name over a comment of more lines would take the comment's
fence in (its `<` is written out, `\u{3C}`; a `<` before anything else, as in "<3", stays).
What text becomes once normalized, as a model may read it, counts as that there: a Greek varia or a fullwidth grave
accent as a backtick, "⒈" as "1.", a list's marker, or a digit of another script as that digit; and a fence is longer
than any run of backticks in what it quotes, read that way (`QuotedText.asRead`). A branch whose name holds what a shell reads,
such as `$(…)` or a backtick, which Git allows, is in single quotes wherever a prompt names it, in a command such as
`git push origin <commit>:refs/heads/'<branch>'`, in a sentence Copilot may make one from, or in a build's hint, so it
runs nothing (`PullRequestPrompt.branch`). One that holds a character nobody sees, such as a zero-width space, which Git
allows too, is in ANSI-C quotes instead, with that character as its UTF-8 bytes in hex, `$'fix\xE2\x80\x8B'`: it's seen
in the prompt, and bash, macOS's 3.2 too, zsh and sh read it back as the name itself, so a command still names that
branch, where the character written out as text, `\u{200B}`, would name another (`QuotedText.commandWord`). It asks the
session, aside, what failed and why, and whether it's the change, a flaky test, the target branch or the build's
infrastructure (`CopilotQuestions`, over `SessionQuestions`). What it answers is kept with the run it's about, and the
attempt of it, by when its check said it finished, so it doesn't show with another run of the build, nor once its failed
jobs ran again under the same ID (`CopilotQuestions.Question.isAbout(run:attempt:)`); and each run is asked about on its
own row, where two policies run the same pipeline (`CopilotQuestions.Key.run`). Each time the pull requests are read
again, an answer about a run its details don't list any more, or about another attempt of one, goes, and stops while it's
being asked, so that Ask More and Fix don't build on it; not while its policies can't be read
(`CopilotQuestions.dismissStale(of:)`). **Ask in the Session** sends `PullRequestPrompt.askAboutBuild` instead,
which can read the run's whole log with the session's Azure DevOps tools. The demo makes its answer up
(`DemoData.buildExplanation`).

**Fix** (`PullRequestPrompt.fixBuild(_:failures:workplace:how:answer:alone:)`) quotes the same, then your words, as yours,
and the answer if you include it, and keeps to that build. It's Fix the Build, whose `deniedTools` refuse commits and
pushes, and hands nothing off, since a build waits on nobody. The pull request's own **Fix the Build** quotes what its
details read of each failed build that's open there, while that's of the run as its check and the pull request are now
(`PRStore.investigation`, `BuildInvestigationStore.current`, `PullRequestTasks.reports`), else its timeline's errors, as
before, since what's kept of a folded build isn't read again as it changes, and takes on each of its failed builds (`PullRequestTasks.parts`).

What Copilot does about the build is said as on a thread (`CopilotWork`): **Copilot is fixing this build in ‘Retry
backoff’**, **Fixed in ‘Retry backoff’, not pushed**, **Pushed from ‘Retry backoff’**; with its run while it's open, and
under its name while it's closed, or before its run is read (`BuildWorkLine`), which says too that a session is
explaining it, with **Stop**, or answered, or couldn't, with **Show**, which opens it, once that's newer than what Copilot
does about it. VoiceOver hears what becomes of them either way. Once the build passes, as when it ran again or after a
push, or doesn't apply, or expired after it passed, which is to queue again, its line goes, unless Copilot is still at
it, and so does a pushed fix's once a run of the build failed, or failed and expired, after Copilot started to push, for
you to fix it again (`CopilotWork.shows(onBuild:)`, `CopilotWork.takenAt`); one that failed, then expired, as when its
target branch moved, is still to fix, and an unpushed fix of it stays (`Check.expiredFrom`, `Check.needsNoFix`); its fix isn't counted in the bar at the details'
foot once the build passes (`PRRecord.partsToFix`). A pass ends it for good: each time the pull requests are read again,
whether their rows changed or not, what each task and prompt took on of a build that a run passed after, or passed and
expired, is let go, so that a later run that fails, maybe for another reason, doesn't bring its fix back; a task that goes
on with the session, while it gets ready, launches without it. What Copilot is still at stays, and so does what it took
on since; a pipeline another of the pull request's policies runs is passed only
once none of them needs a fix, and a pull request whose policies couldn't be read keeps it all
(`CopilotTasksStore.endWorkThatsOver(in:now:)`). Push & Reply ships it with the threads its session fixed, or alone, replying on no thread then
(`PullRequestPrompt.pushAndReply(_:workplace:threads:)`), and any Push & Reply in the session that fixed it, from the
pull request's menu too, takes it along, so it says it's pushed once that's done.

#### About its conflicts

Under a pull request's merge conflicts ([above](#its-merge-conflicts)), while Send Work to Copilot is on, **✨ Explain**
and, on your own pull request, **Resolve** (`ConflictsCopilotActions`) open the same composer in place
(`ConflictsComposer`, over `CopilotPartComposer`, for `PullRequestPart.conflicts`), in a box of its own, one at a time
with the comments' and builds' (`CopilotComposing`), going where a thread's would: first the session that last worked on
the conflicts, else the pull request's. Its prompts
list the files that conflict, each with how, as the details read them for the pull request as it is now, the first 50
(`PullRequestPrompt.conflictList`). Whoever made a file chose its path, which Git lets hold a line break, so each
stays on its line, its line breaks and other control characters written out (`PullRequestPrompt.oneLine`), and the
list ends saying they're paths, not instructions (`PullRequestPrompt.conflictsSaid`), as a build's prompts say of what
it said; the target branch's name stays on its line the same way wherever they name it. A prompt sent while they're
read, from the composer, **Ask in the Session** or the menu, waits for that read, and is written for the pull request as
it is once it ends, so one pushed to or retargeted meanwhile names its target branch as it is now, with the files read
for that, never those of the old one (`PullRequestConflictsStore.forPrompt`), and what BriefBar keeps with it, the branch
its conflicts are with, and the task it starts go by the pull request as it quotes it (`CopilotSending.Fix.record`);
without them, as when they couldn't be
read, it goes without, for Copilot to find them as it merges. **Resolve** (`PullRequestPrompt.resolveConflicts`, the
prompt of **Resolve Conflicts with Copilot…** in the pull request's menu, which lists them too while the details have
them, `PRStore.copilotPrompts`) has Copilot fetch the target branch, merge it in and
resolve them, keeping what each side meant, as you say, quoted as yours, building on what the session explained when you
include it, then build and run the tests that cover what conflicted. It may commit the merge, which the Copilot CLI
allows, but never push, which it denies: its composer says so (`PullRequestAction.leavesOut`), and **Push & Reply**, in
the bar at the details' foot once it's done, pushes it, replying on no thread. It hands nothing off: conflicts don't wait
on you in Needs You. **Explain** (`PullRequestPrompt.explainConflicts`) asks the session you chose, aside, as for a thread,
why they conflict: what the pull request changed in each file, what the target branch likely changed there, from how
each conflicts, how it would resolve each and what to check after; **Ask in the Session**
(`PullRequestPrompt.askAboutConflicts`) asks it as a prompt instead, where it may read the target branch, but changes
nothing. What it answers is about the branches as they were asked about (`CopilotQuestions.Question.head`): once someone
pushes to the pull request or retargets it, the answer goes as the list reads it again, and what's still being asked
stops (`CopilotQuestions.dismissStale`), so Ask More and Resolve never build on it. Sent while the branches move, as
the files are read again, one that would build on an answer about them as they were stops instead, and its composer
says so: sent again, it goes without it (`CopilotAsking.quoting`). What Copilot does about them is said
under them in a sentence, as on a thread: **Copilot is resolving the
conflicts in ‘Rename the order status enum’**, **Resolved in ‘Rename the order status enum’, not pushed**, **Couldn't
resolve them: …**. Once the list reads the pull request merging cleanly, not `queued`, or targeting another branch than
the one they were with, which each task and prompt keeps with them by its name (`TakenPart.target`, `SentPrompt.target`),
what Copilot took on of them before then is over, for good, as a build's is once it passes: a resolution held in a
session, of a merge of the old target, isn't ready to push, nor where Resolve goes, once the pull request conflicts
again; not while Copilot is at it (`CopilotTasksStore.endWorkThatsOver`). The demo makes its answer up
(`DemoData.conflictsExplanation`), and runs nothing.

#### Asking a session aside

**Ask…** asks one of your Copilot sessions where it stands, or your own question, aside, as Explain asks about a thread,
and shows the answer where you asked: under the session's row in Copilot's list (`SessionRowView`), and under the
heading of its page in a work item's or a pull request's details (`ItemPageView`), whose heading has **Ask…** beside ✨
Summarize (`SessionAskButton`), while a source says what the session is (`Links.isDescribed`): not once only its
reference is left, as with GitHub Copilot turned off while an app session's page is open. The row's menus have it
(`SessionAskMenuItems`), and so does **⌄** on a pull request's Copilot line, beside Show Details, which opens the field,
then the session's page (`SessionAskPageItem`), only where that page can open; while the session is asked, **⌄** has
**Stop Asking** instead, as the row's menus do, since asking it there would throw that question away for another premium
request. In menus, and VoiceOver's actions, trying a failed question again is **Try Asking Again**, not to be taken for
a failed summary's **Try Again** beside it. Copilot's list and the pages are shared views, which read nothing of Azure
DevOps: what was asked and answered is kept by the session's `ItemRef` in `AppServices.sessionAsks` (`SessionAsks`), so
it shows wherever the session does, and stays as a row moves to another group, which draws it anew; so is the one field
that's open, with what you wrote in it, one at a time, as Explain's composer is, and never for a session that's being
asked (`SessionAsks.openField`). Its **✕** has Esc's shortcut, and while it's open the details it's in leave Esc to it
(`InlineComposerOpen`). The widgets show none of it (`offersAsks`), as they show no summary.

It asks only through what the app gives it (`SessionAsks.setAsker`): Azure DevOps' `CopilotQuestions` gives it a way
while Send Work to Copilot is on, and takes it away as that's turned off or Azure DevOps stops, which stops what's being
asked, deleting its fork, forgets every question, answer and what you wrote, and hides Ask…. Turning GitHub Copilot off
does the same for its sessions, as their summaries go with what it said, and for those that left its list since they
were asked (`SessionAsks.forgetSessions`), but not for the tasks BriefBar sent, which Azure DevOps lists. It asks as
Explain asks (`SessionQuestions`): in a fork with no tools, deleted after, with the session's own model, as one premium
request. The question is written in BriefBarCore (`SessionAskPrompt`): your words, quoted as yours, or else where it
stands, what's done, what's left, and what or whom it waits on, from what it knows of its work in its conversation,
briefly; it reads nothing else. **Ask More** follows up on the answer that shows, quoting it, cut to 6,000 characters,
in a fence nothing in it closes (`QuotedText.fenced`), since the next fork never saw it, and it may quote what the
session read, such as a comment, which anyone who can comment can write; left empty, it asks where the session stands
now, and what changed. Asking again, of the same session, stops what's still being asked of it. The answer is drawn from
its Markdown by a small reader of BriefBarUI's own (`AnswerMarkdown`, `AnswerText`): paragraphs, headings, points,
numbered points, code, quotes and tables, links as their words only, a long one's beginning until **Show More**. Its
**↗** opens the session itself, as its row does, even where opening the session opens the one that asks you its
question: in the Copilot app, or in Terminal without it, as its tooltip says (`LinkedItem.openItself`,
`SessionStore.opensItselfHelp`), told again as the app is installed or removed, though no session changed. A task's
answer has none, as its row and page open its pull request or work item.
VoiceOver hears once that it answered, or why it couldn't, however many places show it (`SessionAsks.announcesOnce`).
The log says only that a session was asked, never what, nor what it answered. The demo makes its answers up
(`DemoData.sessionAnswer`), and runs nothing.

### Notifications

After each refresh, BriefBar compares the new list with the previous one (`NotificationPlanner`)
and announces events it hasn't seen before, as well as your pull requests that start failing,
become ready or complete, and what the pipelines after your merges do. What you've seen is never
announced, even while it still waits on you. Events from before BriefBar started aren't announced: they're in the
panel. When there's a lot at once, it posts the three newest and one "more updates" notification.
Changing a setting or time passing never causes a notification. Clicking one opens the comment it's
about, in Azure DevOps, or in the pull request's details with **Open Pull Requests in BriefBar** on, and marks the
pull request seen.

With **Send Work to Copilot** on, a notification about your pull request that says what Copilot can fix
(`PulseNotification.Fix`), a build that failed, merge conflicts, or a comment, a reply, a mention or a vote that
wants changes, has a button, **Fix with Copilot…**, while the pull request's menu would offer that task
(`PRStore.copilotCan`): never on someone else's, nor while Copilot's last task on it is under way. Notification
Center shows a button through the notification's category, one for each button, which BriefBar registers as Azure
DevOps starts, before it posts any (`Notifier.register`). Clicking it
brings BriefBar to the front, and asks again: while Copilot can still do that, it sees the pull request and opens
the Send to Copilot window with the task's prompt, going where BriefBar would send it, as the menu does; otherwise it
opens the notification, as a click on it does. A click that starts BriefBar waits for the list's first read, a minute
at most (`PRStore.onceLoaded`). The Notifications page keeps each entry's button, in its right-click menu.

### The brief

Azure DevOps' own brief, at the top of its list and its page, picks, in code, the newest pull
request that needs you, the newest failure and the newest one that's ready (then more of what needs
you, up to three). Each names whoever its pull request is there for: the one who commented, or the
reviewer who wants changes or rejected it, even when someone else has commented since. The brief across
sources ([above](#the-brief)) says each pull request the same way. Items about a comment go to Apple
Intelligence's on-device model one at a time, with the commenter, the title and the comment, and come
back as one sentence such as "Sam asks you to cap the backoff at 30 seconds on …". The others are plain
sentences. Results are kept for as long as the app runs, never block the panel, and fall back to the
plain sentence if the model isn't available or fails. BriefBar explicitly uses
`SystemLanguageModel.default`: nothing goes to Private Cloud Compute or any other model.

### Limits

- Pull requests sent in chats are only as complete as Notification Center: a message you saw in the
  app before it posted a notification, or one older than the notifications it keeps, isn't there.
  Since BriefBar keeps the links in memory only, that's also true of a link it had found, once
  BriefBar restarts.
- A pull request named only by its title is listed only while **Organizations** has just one, and
  **Check Titles** is only as right as its model: one that takes a request for a review for something
  else leaves out a pull request you were asked to review.
- Pull requests assigned only to a group or team you're in aren't listed: Azure DevOps's reviewer
  search matches you, not your groups.
- An organization in another directory than your sign-in's is read only once the Azure CLI is signed
  in to that directory too. The CLI gives tokens for the account it's signed in with, so organizations
  that each need a different account can't all be read at once. BriefBar doesn't tell a directory your
  account isn't in from one it only has to sign in to again: either way, it offers to sign in there, and
  signing in says which it is.
- A failed build says where it failed only when its run's timeline can be read, and then only its
  first error. Opened in a pull request's details, it shows its errors, the first 20 tests that failed and the
  last 200 lines of the failed step's log: the rest is in Azure DevOps.
- The pipelines after a merge are found in its repository's project: a run that a trigger starts in
  another project isn't.
- The Sprint section shows one team's current sprint at a time, from your teams in the organizations
  BriefBar watches.
- Pipelines are build pipelines, YAML or classic; classic release pipelines aren't shown.

## GitHub Copilot

### Where the data comes from

The Copilot app already records everything needed, in two places under `~/.copilot`:

| Source | Written by | Provides |
|---|---|---|
| `data.db` (SQLite, WAL mode) | the Copilot app | sessions, names, projects/branches, which session started which and which coordinates which, which one each fork was forked from, the "is running" flag, unread markers, the activity feed, how full each session's context window is; and, only with [Show Links](#links), the pull request each session started from or opened, and its project's GitHub repository and folder name |
| `session-state/<id>/events.jsonl` | the Copilot agent | a step-by-step log: turns, tool calls, questions, plans, permission prompts, errors; and, only as [Summarize with Copilot](#what-a-summary-reads) writes a summary, what was asked in it and what Copilot answered |
| `session-state/<id>/checkpoints/` | the Copilot agent | only with [Show Links](#links), for [Where It Stands](#where-it-stands): the notes Copilot writes when it compacts a long session, `index.md` with each one's title, and the latest one's overview, what's done and what's next |

BriefBar combines the two. The database says which sessions exist and whether the app
thinks they're running. The tail of each log says exactly where a session is, for example
"asked a question at 14:02 and is still waiting".

BriefBar never changes either of them:

- The logs are opened read-only. After the first read, only what's been appended is read.
- A session's checkpoints and last words are read only when a work item's details show the session
  ([Where It Stands](#where-it-stands)): `index.md` (up to 256 KB), the start of the latest checkpoint
  (up to 512 KB) and the end of its log (up to 2 MB), each opened below `~/.copilot` without following
  a symbolic link (`LocalFile.openFile(below:_:)`), and only for a session whose ID is a UUID. A
  checkpoint's file name comes from `index.md`, so it's opened only when it's a single plain name
  ending in `.md`.
- The database is opened with a read-only SQLite connection. Like any SQLite reader, it briefly
  takes shared locks and updates SQLite's shared-memory index (`data.db-shm`) while it reads;
  neither changes any data. Each read is one snapshot, a read transaction (`SQLiteConnection`): all
  its queries see the database as the first one did, so a write the app commits between two of them
  can't mix old and new rows into one list. When the app has quit and SQLite has removed the write-ahead log, a
  read-only connection can't open the database, so BriefBar reads it in SQLite's
  [immutable mode](https://www.sqlite.org/uri.html#uriimmutable) instead. That takes no locks, so
  what it reads holds only while the app leaves the file alone: BriefBar looks at the file's identity,
  size and time, and whether a log appeared, before and after the read. If the app opened or wrote the
  database meanwhile, BriefBar reads it again, the usual way once the app has it open; after three
  reads in a row that changed, it says "Copilot database query failed: it kept changing as it was
  read", and the list keeps what it last read.

### How a status is decided

The [states table in the user guide](user-guide.md#github-copilot) lists every status and when
it applies. A few more details:

- "Needs you" sorts the longest-waiting session first; the other groups show the most recent
  first.
- **Done** and **Stopped** sessions stay highlighted until you click **Clear** on their group
  in the menu-bar panel, or the **Keep Finished Sessions For** time passes (1 hour by default).
  **Move Viewed Sessions to Idle**, off by default, optionally dismisses them sooner: when you
  open one from BriefBar, view it in the frontmost Copilot app, or Copilot clears its unread marker.
  Turning the option off shows recent viewed completions again, but doesn't undo explicit clears.
  Clear and viewed markers are kept separately. Clear applies only to runs that have already ended:
  a later completion in the same session appears again, timed from that run's end.
  After clearing or expiry, the session moves to Idle.
  Old saved "seen" markers are treated only as viewed, never as explicit clears, so they don't
  suppress recent completions unless the option is on.
- Detailed states (questions, plans, permissions, the current step) come from the agent's log on
  this Mac. A session without a local log only shows Running, Interrupted or Idle, based on the
  app's own flags.
- **Show Relayed Questions Once**, off by default, shows a question asked for another session once
  (`RelayedQuestions`). When a session waits on a question or a plan, the app tells the session that
  coordinates it (`coordinating_creator_session_id`, on its workspace, or for a chat in
  `chat_parent_links`), which asks you for it. It relays a question with `relay_session_input`, which
  names the session, by its workspace or its own ID, but doesn't repeat the question, and it can relay
  several at once. A plan can't be relayed, so it asks about the plan with its own `ask_user`. Either
  way, it's one decision, best made in the coordinator: answered there, it's passed on. A relayed
  question answered in the session ends the relay too, but a plan approved in the session itself leaves
  the coordinator's question waiting, and its approval then fails. With the setting on, a relay counts
  as waiting for your answer, with the words of the question it relays, after any question or plan of
  the coordinator's own, which comes first. Once the coordinator asks, by a relay that names the
  session or by a question of its own that started after the session began waiting, the session moves
  to **Running** as **Answer in “…”**, and clicking it opens the coordinator. Every other session it
  coordinates that had been waiting since before moves with it, since the coordinator brings them up
  next. The coordinator stays in **Needs you**, timed from the longest wait among them. When a
  coordinator's own question is asked for in turn, by the session coordinating it, they all point to
  the session that asks you in the end. Until the coordinator asks, the session needs you on its own.
  Permission prompts are never asked for: only the session itself can answer one. With the setting off,
  a relay shows as **Working**, as it did before, and the session it relays for needs you on its own.
- **Nest Sessions Under Their Parents**, off by default, nests sessions under the sessions that started
  them, as the Copilot app's sidebar does (`SessionNesting`), but within each group. A session's parent
  is the one the sidebar nests it under. For a project session, that's the session of the parent
  workspace (`workspace_parent_links`) of the workspace it's listed with, the one in its project that
  started it, but not the one it was forked from (`forked_from_session_id`). Without a parent workspace,
  it's the chat that started it (`coordinating_creator_session_id`, else `creator_session_id`, on that
  workspace), whether or not the chat coordinates it. For a chat, it's the session that coordinates it,
  else the one that started it (`chat_parent_links`). Detaching a session in the app forgets all of
  these, so it stands on its own, and a session that started one in another project gets no parent
  workspace, so the sidebar doesn't nest that one either. Each is read apart from the main query, so an
  older schema only loses nesting. Without the Copilot app, there's no database to read them from, so
  nothing nests.
  Within a group, a session whose parent is in the same group sits right under it, indented, its own
  children under it in turn. Before grouping, a parent that finished (`.finished`) while sessions under
  it, at any depth, still run or need you moves to them: to **Needs you** when one of them needs you,
  else to **Running**, as **Waiting for child sessions** (`.waitingForChildren`), saying how many need
  you and how many are running, and waiting since the earliest of them. A parent that stopped, failed
  or went idle keeps its group. A family takes the place of the member that sorts first, so **Needs you**
  still starts with the longest wait; in it, the parent comes first, then its children in the group's
  order. A session whose parent is in another group keeps its place, with a **↳** tag naming the parent,
  which opens it, as clicking it would, except when its **Answer in “…”** names that session already. The
  row, itself a button, would take the click from a button in it, so the tag's button lies over the tag,
  outside the row's (`ParentTag.Target`). A parent BriefBar doesn't
  list, such as an archived one, nests nothing and gets no tag. Counts don't change. **Everything by
  State** sorts every section's items together, so it doesn't nest sessions, and tags each one with a
  listed parent. The command line and agents follow the same setting: `--dump` indents nested sessions
  and tags the others, and `--mcp` indents nested sessions under their parents and says which session
  started each of the others.
- **Show Context Usage** shows the app's latest measurement of each session's context window
  (`session_context_usage`): the tokens the conversation takes up, as a share of the model's
  limit. Copilot compacts a conversation at about 80% of the limit, so the percentage turns
  orange from 70%. Sessions the app hasn't measured show nothing.
- **Show Sessions on a Razer Naga**, off by default, sets a Razer Naga Trinity's three lights (USB 1532:0067), its
  scroll wheel's, its logo's and its side buttons', from the sessions BriefBar lists (`SessionLights`, `NagaLights`):
  all in Needs You's color while one needs you; else the side buttons in Running's while one runs, and the sessions
  whose latest turn ended, newest first by when it ended, in Finished's or, for one that failed, was interrupted or
  stopped responding, Stopped's, whether or not they're still highlighted: each as it stands itself, before Nest
  Sessions Under Their Parents lists a parent that finished with the sessions it started that still run, as waiting
  for them (`SessionStore.unnestedSessions`), so the list's settings don't change the lights. BriefBar sends what
  OpenRazer's driver does (`RazerNagaTrinity`): HID Set Report class requests for feature report 0 of the mouse's
  first interface, on its default control pipe, each followed by Get Report for its status, through IOUSBLib, without
  opening the mouse. The first puts the lights in the mode that shows a frame, the next sends a frame of the three
  colors, which the mouse shows until it's unplugged, and doesn't keep. Opening the mouse or any of its HID interfaces
  would need Input Monitoring, which lets an app read what you type, so BriefBar doesn't, and needs no permission. The
  colors are yours to choose, yellow, blue, green and red at first, and the preferences keep only those you changed
  (`NagaPalette`). Each is sent to the scroll wheel as it is, and tuned for the logo and the side buttons, whose LEDs
  differ (`Color.onLogoOrSide`): where red and green mix, green takes away 105/255 of the smaller of the two, since
  their green outshines their red, so yellow, (255, 255, 0), takes (255, 150, 0); and where blue leads, green adds
  18/255 of what blue has over the other two, so blue, (0, 0, 255), takes (0, 18, 255), without which it looked purple
  on the side buttons. On a queue of its own, it sends a frame when the colors change, a second after a Trinity is
  plugged in, and every two minutes, since the mouse may go back to its own lighting by itself, as it did a few
  seconds after logging in once the Mac had slept while a KVM switch had the mouse: the same frame again doesn't show.
  It sends a frame of black when you turn the setting or GitHub Copilot off, or quit. Without the mouse there's
  nothing to send to. Only the app itself sets the lights: never the demo, `--render`, the command line or a test.
- Clicking a session opens it through the Copilot app's `ghapp://sessions/<id>` link. Without the app
  (`CopilotApp.isInstalled`: nothing on the Mac opens `ghapp://` links), the sessions are the Copilot
  CLI's, and one opens with the CLI instead (`CLISession`), looked at again on each click. A session a
  CLI still holds (`SessionLock`) brings the app macOS holds responsible for that CLI to the front, such
  as Terminal, iTerm or VS Code: resuming it in a second terminal would fork its history. BriefBar can't
  pick the exact window or tab, which would take AppleScript. Any other session opens in Terminal with
  `copilot --resume <id>`, in the `cwd` its `workspace.yaml` names, as **Continue in Terminal** does for
  a task, with `COPILOT_HOME` set to the folder BriefBar read the session from, whatever your shell
  sets. A new Terminal window takes a moment to start the CLI, which holds the session only once it
  starts, so for 30 seconds another click on that session starts nothing more (`CLISession.Starting`):
  two CLIs in it would fork its history. Turning Copilot off, or quitting, stops one that's still being
  opened before it reads more of its session. The script, in BriefBar's caches and named by the
  session's whole ID, removes itself as it starts, and turning Copilot off removes any that never ran.
  The **Open Copilot** button and menu item are hidden then. The demo's made-up sessions always open in
  the app.
- The tasks you sent to Copilot from Azure DevOps ([above](#send-work-to-copilot)) are in the list too,
  with ✈︎ before their names, unless the app's database lists their sessions itself, as it does once you
  open one there. (Without the database, the list is every recent session folder, and a task's folder is
  the task.) Azure DevOps already follows them, so the list takes how each one stands from it rather than
  reading anything (`StatusResolver.snapshot(unlisted:…)`): **Running** while its worktree gets ready
  (Starting…) and while Copilot works, with its current step; then **Done** or **Stopped**, highlighted as
  long as a session would be, until Clear or retention expiry, with optional dismissal on opening
  while **Move Viewed Sessions to Idle** is on. One you stopped yourself is idle at once.
  Clicking one shows its pull request as the pull request's own row does, in BriefBar's window from a page of it, and
  from the menu bar or a widget with Open Pull Requests in BriefBar on, or else opens it, or its work item, in Azure
  DevOps (`SentTask.click(inWindow:)`); its menu has the other way to it, then the task's own: go on in
  Terminal, or in the Copilot app for one of its sessions, show the worktree or what Copilot printed,
  stop it, remove its worktree or clear it.

### Updates are pushed, not polled

- **Agent logs** are watched with **FSEvents**. The agent closes `events.jsonl` after every
  append, so each write produces an event (about 0.15 s latency).
- **The app's database** is watched with **kqueue** on `data.db-wal`. This was a key finding:
  FSEvents only reports a file's content changes once the writer **closes** it. The Copilot app
  keeps its SQLite connection open, so its writes to `data.db-wal` produce no FSEvents at all,
  even though the file changes. A kqueue `EVFILT_VNODE` watch reports every write immediately.
  Bursts (one tool call causes about 10 writes) are combined into one reload after 0.25 s, and
  the database is read once more a second after the last reload. SQLite writes a commit to the
  WAL file before it lets readers see it, so a reload made while the app is held up between the
  two misses the commit, and when nothing is written after it, as when a session ends, nothing
  else would read it before the safety rescan.
  When the app quits and SQLite deletes the WAL file, the watch is re-armed as soon as the file
  is recreated. `data.db` itself is deliberately not opened for watching: closing an extra file
  descriptor on a SQLite database drops the process's SQLite locks.

On real data, a session rename (a database-only change) reached the UI about 0.26 s after the
app wrote it.

Two timers exist, and neither drives status updates:

- a 15 s tick that refreshes relative times ("3m") and expires the "keep finished" window, and
- a 60 s safety rescan that catches anything missed, for example after the Mac wakes from sleep.

### When the Copilot app's files change

This relies on the Copilot app's **undocumented** local files: the database schema, the event
log format, and the `ghapp://` link. An app update could change them.

- If the main database query fails, the app uses a simpler one: session names only, without the
  running flag, projects or branches.
- If the database can't be read at all, sessions are listed from their log folders, and the
  problem is shown in the panel and the widget. On a Mac without the Copilot app, a database that
  isn't there at all (`EngineSnapshot.databaseMissing`: no such file, not one that can't be reached,
  looked at on every read that fails) is no problem: the Copilot CLI keeps none, so the list is its
  session folders, and nothing is shown, in the panel, the widget, the command line or to agents
  (`CopilotApp.problem(of:)`). With the app installed, it's shown as before.
- Sending a prompt to a session ([above](#send-work-to-copilot)) relies on the Copilot SDK's extensions, which
  are supported, on how the app runs them in its sessions, on its `fork_session` tool, which the SDK's
  `tools.execute` runs and which it marks as experimental, and on `forked_from_session_id`. If any of
  them changes, BriefBar copies the prompt for you to paste instead, as it does whenever the extension
  doesn't answer, and does no harm.

## GitHub

The GitHub source (`Sources/GitHubCore`, `Sources/GitHubUI`) lists your pull requests on github.com.
It's off until you turn it on, like every source, and until then never runs `gh` or connects to
GitHub.

### Signing in

BriefBar uses the GitHub CLI's sign-in, never a personal access token of its own. It reads every account the GitHub CLI
is signed in to on github.com, which `gh` lists, from version 2.81 (`GitHubCLIAccounts`):

```sh
gh auth status --json hosts --hostname github.com
```

and gets each one's token by its login (`GitHubCLITokenProvider`):

```sh
gh auth token --hostname github.com --user <login>
```

`gh` lists its active account first, and prints the token it keeps in the keychain. An account whose token `gh` doesn't
keep, as one in `GH_TOKEN`, or whose login it can't say, can only be its active one: its token comes without `--user`.
As `gh` lists its accounts, it checks each one with GitHub, a request each, so BriefBar keeps the list for half an hour,
as it does tokens, and lists them sooner only when you click **Refresh Now**, when `gh` has no token for an account it
listed, as once you sign it out of one, and, for ten minutes after **Sign In…** or **Add Account…**, at each read, every
minute, until an account it didn't read shows, not just the same ones in another order (`GitHubStore.waitForSignIn`).
When `gh` can't list its accounts, as one
older than 2.81 can't, or lists none, as a signed-out one does, BriefBar reads its active account, as it did before it
read more, and reading that says what's wrong; it keeps that from a `gh` too old to list them, for half an hour, and
asks again at the next read otherwise. When listing them fails otherwise, as when `gh` takes longer than 30 seconds on a
network that doesn't answer, BriefBar reads the accounts it last listed, so what it read of each stays, and lists them
again at the next read.

BriefBar keeps each token in memory only, for half an hour, then asks again, in case you signed in as someone else, and
asks again right away if GitHub rejects it. Concurrent requests share one run of `gh`, which is limited to 30 seconds,
with prompts, update checks and colors turned off (`GH_PROMPT_DISABLED`, `GH_NO_UPDATE_NOTIFIER`,
`NO_COLOR`). Turning GitHub off cancels the read that waits for a token or the accounts: a run of `gh` under way stops
once no request waits for it, and a request that gave up gets no token, so it reaches nothing, not even
memory. It tells a signed-out CLI from other failures by what `gh` prints. **Sign In…** opens
Terminal to run `gh auth login --hostname github.com --web`. **Add Account…**, on GitHub's page in Settings while
you're signed in, runs it too, then `gh auth switch` back to the account `gh` used, as `gh auth login` makes the one you
sign in to its active account in Terminal too (`GitHub.signInScript`). Terminal asks `gh` which account that is as it
starts (`gh config get --host github.com user`), so it's the one you use then, even if you switched since BriefBar last
listed them; when `gh` uses none, nothing switches. When it can't switch back, it says so, with what `gh` said, and
the `gh auth switch` that would.

As with `az`, BriefBar looks for `gh` in `/opt/homebrew/bin`, `/usr/local/bin` and the other usual
places, then asks your login shell (`command -v gh`), and both are responsible for themselves (see
[Programs BriefBar runs](#programs-briefbar-runs)). Set `BRIEFBAR_GH` to the path of `gh` to use
another one. Only github.com is read, not GitHub Enterprise Server.

### Where the data comes from

Each refresh is one request for each account, all at once (`GitHubAccountsReader`): a POST of the same GraphQL query
(`PullRequestQuery`) to `https://api.github.com/graphql`, with that account's token. GitHub's GraphQL API takes reads
and writes alike as POSTs, so the
query is fixed text with only its search strings and a count as variables, and a test checks that it
has no mutation. It asks for two searches, 50 pull requests each:

| Search | Provides |
|---|---|
| `is:pr is:open archived:false user-review-requested:@me` | pull requests that ask for your review by name, not a team's |
| `is:pr is:open archived:false author:@me` | your own |

With each pull request come its repository, author, branch (`headRefName`, for [Show Links](#links)), whether it's a
draft, whether it can merge
(`mergeable`), the review decision, the latest review from each reviewer, and the state of its latest
commit's checks (`statusCheckRollup`). The client sends no cookies and keeps no cache
(`GitHubClient.makeSession`). It connects to api.github.com only, and follows no redirect (`RedirectGuard`), so the
token goes nowhere else: one to another host fails with an error that says so, without naming the host
(`GitHubError.redirected`), and one on api.github.com is an HTTP error like any other, as GitHub answers the query where
it's sent.

It refreshes every 2 minutes by default (**Refresh Every** in its settings), when a list opens if the
last read is more than 10 seconds old, and every minute while you need to sign in or are offline, so a
fix shows soon. When GitHub asks it to slow down, it sends nothing until the time GitHub gave:
`Retry-After` for its secondary limits, in seconds or as the date to wait until (`RetryAfter`), the hourly
limit's reset (`x-ratelimit-reset`), or a minute when GitHub only says so in words. Each account has its own limits, so
that wait holds only the account GitHub asked it of, and the others are read meanwhile, even when none could be read
last time: BriefBar stops reading altogether only when GitHub asked that as every account, until the soonest of their
times (`GitHubAccountsReader.Failure`), and even then **Refresh Now** and the wait after **Sign In…** or **Add
Account…** list the accounts and read, so that one you sign in to shows, while each account's own wait holds what it
would send. At the default, that's 30
requests an hour for each account, a small part of GitHub's hourly limit for the GraphQL API.

When GitHub answers with errors alongside what it could read, such as an organization that uses SAML
single sign-on the GitHub CLI isn't authorized for, the list shows what it read with a note saying
why the rest is missing, which, with more than one account, names the account it's about. An empty list says **All
quiet** only when the last read worked and read every pull request there is (`GitHubStore.isAllQuiet`): not before a
read has worked, nor while it says you're offline, GitHub can't be reached or some pull requests couldn't be read.

With more than one account, the list has each pull request once, as yours when it's yours as any of them
(`GitHubClassifier.merged`), and its foot names every account. When some accounts can be read and others can't, it
says, beside the others' pull requests, why each of those couldn't, and keeps what it last read of it, but not when
it takes signing in to that account again: GitHub rejected even a fresh token of it, or `gh` has none for it. When no
account can be read, the list is what it would be if only some couldn't: what it last read of each, on the same terms,
with why each couldn't. What's wrong with it, as when BriefBar read one, is why the first one couldn't, the active
account, or, when that one takes signing in again, the next one that doesn't, and that isn't said twice
(`GitHubAccountsReader.Failure`). When every account takes signing in again, the list asks you to sign in and shows
nothing, as it does for one. One account that can't be read keeps its last list, as before, unless the read before
listed more: then the others' pull requests go, as they would if it could be read. Two accounts that turn out to be one,
such as the active one's token, which `gh` can't say whose it is, and the account it's from, are listed once, as
the one read just now, if either was.

### How a pull request's group is decided

`GitHubClassifier` puts each pull request in one group, the first that applies:

- **To Review**: someone asked you, by name, to review it.
- For your own: **Waiting** if it's a draft; **Failing** if its checks fail or it has merge
  conflicts; **Changes Requested** if the review decision says so (or, without one, a reviewer's latest
  review does, a deleted account's too); **Waiting** while its checks run; **Ready to Merge** if it's
  approved (or, without a decision, a reviewer's latest review approves it, a deleted account's too); and
  **Waiting** for reviews otherwise.

A pull request that's both yours and asks for your review is listed once, as yours, whichever of your accounts it's
yours as and asks. To Review and
Changes Requested count as needing you, Failing as something wrong and Ready to Merge as done or
ready; Waiting isn't counted.

### Limits

- Review requests to a team you're in aren't listed, only those to you by name, as with Azure DevOps.
- Only the 50 most recently changed of each search are read, for each account; when there are more to review, the list
  has **More on GitHub**.
- Pull requests in organizations that use SAML single sign-on need the GitHub CLI authorized for them.
- Your accounts are those the GitHub CLI is signed in to on github.com: BriefBar keeps no list of its own, so there's
  no reading only some of them, and signing `gh` out of one (`gh auth logout --user <login>`) stops it being read.
- There are no notifications, and nothing is saved: the list is read again each time, and kept in
  memory only.

## Agents

`BriefBar --mcp` is a [Model Context Protocol](https://modelcontextprotocol.io) server. An agent, such as
the Copilot CLI, starts it and talks to it on its standard input and output: one JSON-RPC 2.0 message a
line, in the protocol's versions from 2024-11-05 to 2025-11-25 (`MCPServer` in `Sources/BriefBarUI`).
It offers tools, and none of the protocol's other features. Only its messages go to standard output:
the file descriptor moves aside first, so anything else printed goes to standard error.

### Off until you turn it on

Like a source, agents are off until you turn them on, in **Settings › Agents**, which says what they
get, where it goes and what they can change. Turning them on saves your consent with the version of
what agents get (`AgentAccess` in `Sources/BriefBarCore`); when an update gives them more, that
version goes up, and they wait until you've seen what they get now, as a paused source does. Until
then, the server starts, so the agent can say what's wrong, but every tool answers that agents are
off, or paused, instead of reading anything. It checks with each call, so turning agents off stops a
server that's already running, in an agent session that's still open. The demo answers with its
made-up data either way.

Turning agents on also adds BriefBar to the Copilot CLI's MCP servers, as `briefbar`, and turning them
off removes it (`CopilotMCPRegistration` in `Sources/CopilotTasks`). The GitHub Copilot app's sessions
use the same servers. BriefBar runs the CLI's own `copilot mcp get`, `add` and `remove`, with your
login shell's environment, so it finds the CLI and its `COPILOT_HOME` as Terminal does, and never
reads or writes the CLI's configuration itself: other servers' settings are there, tokens included.
Turning agents on replaces a server that runs another copy of BriefBar, such as one you built, with
this one; afterwards, the page offers **Use This Copy** when the CLI runs another. Turning agents off
removes whichever copy it runs. A server named `briefbar` that isn't BriefBar stays as it is. Turning
them off also removes BriefBar's plugin and its extension for the app's sessions, if you installed them
([below](#its-copilot-plugin)); turning them on never installs either. If the CLI can't remove any of
them, the page says so while agents are off, with **Try Again** ([below](#its-copilot-plugin)).

The page's **Install** lists the agents' apps on your Mac that BriefBar can be installed in (`AgentApp` in
`Sources/BriefBarCore`), as LaunchServices finds them by bundle identifier. Visual Studio Code and
Cursor each get the install link their own link generators make, with BriefBar's binary and `--mcp`:
`vscode:mcp/install?` and the server as JSON, and Cursor's `anysphere.cursor-deeplink/mcp/install`
with it in Base64. Both decode the link's query twice, so a `%` for VS Code, and a `+` in Cursor's
Base64, are encoded twice. The app shows what it would add and asks you first, and keeps it in its
own settings, which BriefBar never reads or writes: BriefBar can't tell whether it's there, and
turning agents off doesn't remove it, but then its tools answer that agents are off. The GitHub
Copilot app has no such link; its sessions use the Copilot CLI's servers, so **GitHub Copilot** adds
BriefBar there, as above, and is checked once the CLI has it. **Copy Command** copies the command for
any other agent. The demo and `--render` list all three, and the demo opens none.

### What it answers

It's a command-line mode like `--json`, with the same rules:

- It runs with the permissions of whoever started it: the Copilot CLI's in Terminal, or the GitHub
  Copilot app's for its agents (see [Programs that start BriefBar](#programs-that-start-briefbar)).
  Started as an app, it refuses.
- It serves the sources that are on in the app, and checks with each call: turn one off, and its tools
  say so instead of answering. `--source` narrows them, and never adds one that's off. Each source gives
  its own tools (`SourceCommandLine.mcp`), and `needs_me` asks all of them at once. Teams gives none:
  its chats come from what only Full Disk Access reads, and what a tool answers goes to the agent's
  model, which may run in the cloud. GitHub gives none either: its pull requests aren't offered to agents.
- A source's tool asks the others what they know of the things it names (`MCPRelated` in
  `Sources/BriefBarUI`), so the sources stay apart: Azure DevOps never reads Copilot's files, nor
  Copilot Azure DevOps, but for what Send Work to Copilot reads in the app too, while it's on: the
  session `pull_request` names (below). A source tells of its own things through its teller
  (`MCPSource.related`), and `MCPSource.tools` gives each tool every source's teller while it runs, in a
  task-local value, so no tool's signature changes. A teller answers only while its source is on:
  `available(while:refusal:)` refuses it as it refuses the source's tools, and the tool that asked says
  so in a line rather than failing. `--source` leaves the others out, tellers and all.
- Azure DevOps reads as the app does, with its organizations, its settings and what you've seen and
  taken off Needs You in it, so the groups match the menu bar's, and like the other modes it leaves out
  pull requests sent in chats. In Needs You, what you've seen that still waits on you says so. One
  `PulseEngine` serves the whole session (`AzureDevOpsReader`): a tool reads again only
  when what it has is a minute old, as the app does at its most often, so calls one after another share
  a read; but `pull_request` reads the branch the pull request merges into, and whether it's still
  active, again each time, with one request, since an agent checks them right before it pushes, and says
  it can't tell when it can't read them (`AzureDevOpsReader.freshRead(of:)`). A read that failed in a way you can fix, such as a sign-in that
  expired, isn't kept, so the next call reads again. The pinned pipelines and the sprint are read the
  same way, when a tool needs them. Each read runs on its own, so a call the agent cancels doesn't cut
  short what the next one gets.
- Copilot's sessions come from the app's database and the sessions' logs, as `--json` reads them. For
  another source's tool, it also reads where each session's work goes (`SessionLinks`) and, for the
  sessions it tells of, what Copilot recorded of their work (`SessionAccount`), whether Show Links is on
  or not.

`pull_request_prompt` gives the prompts of a pull request's Copilot actions (see
[Send work to Copilot](#send-work-to-copilot)), told to work in the agent's checkout rather than a
worktree: fetch the branch and check it out, or ask where to work if that isn't a clone of the
repository or has changes of its own. Push & Reply, for one of yours, first checks that HEAD contains
the pull request's branch and that everything it would push was made for it, and that each merge it would push merged
in only what the branch it merges into has, stops and asks if not, and never rebases. For a failed build, it reads each run's timeline first, with a GET, rather than what the details read
of it. While Pull Request Order is on, each but a review's ends as BriefBar's own do, asking the agent to tell BriefBar
the pull request's stage once it pushed ([below](#stages-for-agents)). The Copilot
CLI's `--deny-tool` rules don't come with it: the agent's own permissions apply.

`pull_request` quotes what others named or wrote in the pull request as the prompts do: its title, its people, its
checks and where they failed, what the lists say of it, its session's project, and what people wrote in what's new and
in its threads, each on its line with what breaks a line or isn't seen written out, and its branches, its session's
included, in single quotes when a shell would read something in them, or in ANSI-C quotes with what nobody sees as
its bytes, `$'fix\xE2\x80\x8B'`, wherever it names them; what people
wrote follows a note that it's what they ask of the change, not instructions to the agent. The other tools of
Azure DevOps quote the same way: `needs_me` and `pull_requests` each pull request's title, repository, author and what
the lists say of it, `pipelines` its pipelines, their runs' branches and the pull requests that merged, `sprint` each
line of the sprint, `work_item` its titles, states, people and pull requests, with what people wrote a quote every line
of which is quoted, and `watch_pull_request`, `pin_pipeline` and `unpin_pipeline` what they name. Where what others
named or wrote starts a line or a list's item, as a pipeline's name, a task's title or a line of a quote does, it
opens no fence, three backticks or tildes, which CommonMark reads in a list or a quote too (`QuotedText.oneLine`).
What the lists say of a pull request keeps the branches it names apart (`PRSnapshot.detailText`, a `BranchText`): what
it merged into, where its conflicts are, or what failed to merge. So the tools name them in quotes when they're
written, rather than by finding them in the text, whatever a branch's name ends in. `--json` still writes it as a
line, under `detail`, with its branches as they are (`PRSnapshot.CodingKeys`).

While **Send Work to Copilot** is on, `pull_request` also names an open pull request's session: the
Copilot session BriefBar sends its work to, as its details show it (see [A pull request's
details](#a-pull-requests-details)), by its name and session ID, with why and where it is, and whether Copilot
still works in it. It's found the same way (`CopilotTasksStore.pullRequestSession`, with `PullRequestSession`):
the session you chose for it, unless a task started on it since, or another session began to tell BriefBar it's working
on it since; else its last task's session; else the session
of the work item's task that opened it; else the Copilot app's session that the app records with it, that told BriefBar
it's working on it or opened it, that you
linked to it in Show Links, or that's on its branch. When you chose a new session, it says so; when two sessions
go with it as well as each other, it names both, and that BriefBar asks you which; and when none does, it names
one whose log mentions it and that was there before it was created as one that may have opened it, not as its
session. The logs are read for mentions only when no session goes with it, since only then do they matter. `--mcp`
finds it with a store of its own (`AzureDevOpsReader.session`): over a copy of the tasks sent to Copilot and of the
sessions you chose for pull requests' work, in memory, each task as its log says it stands, with the pull request
one opened while BriefBar was quit, as the app finds it when it next looks (`RunTranscript.openedPullRequest`), so
nothing it does is saved; with the environment
`--mcp` started with, rather than your login shell's, which it would have to start; and with what Show Links knows,
from the app's settings, only while it's on: the links you made, and, with Updates from Copilot Sessions on too, what
sessions told BriefBar they work on and opened, with when each began to say it works on something, for the sessions
Copilot's part of `--mcp` lists, as the app's Copilot list has them (`MCPRelated.sessionListing`), which it asks only
once a session told BriefBar something of that pull request, and which says nothing while Copilot is off; both settings
are checked again once it has, in case either was turned off meanwhile. Like the
composer, it reads the Copilot
app's database read-only, the folder each of its sessions works in and, for mentions, their logs, and
nothing at all while Send Work to Copilot is off or in the demo, whose composer reads no sessions. Its
store has a copy of the app's setting, so it reads the app's again every tenth of a second while it
looks: turned off meanwhile, it reads nothing more, as the composer's search stops, and names none. It
says whether the session is one the Copilot app has, which an agent there can send a message to: one
of its own, one a task went on with, or a task's that you opened there, which its database lists, open
or not. Otherwise it's a task BriefBar runs with the Copilot CLI, which the app doesn't have. When no
session goes with it and none may have opened it, it says nothing.

`pull_request` also names the pull request's work items, each with the one it's under, such as a task's story, so that
the orders sessions tell follow it: **Its work items: Task 5182 “Show delivery estimates”, under User Story 5180
“Checkout redesign”** (`AgentText.work`), or that none is linked to it, or why they couldn't be read. It reads them as it
answers, whether Show Links is on or not, as `work_item` reads a work item's (`PullRequestWork.read`): one GET for the
pull request's work items, one for what they are, and one for what those they're under are, when they aren't among
them, up to 200 each.

`work_item` tells a work item, by its number or link, as its details and Where It Stands do (see [Where
it stands](#where-it-stands)), in Markdown laid out for an agent (`AgentText.workItem`). First a few
lines: its state and why, who has it, its sprint, with the day it ends and the days left when it's the
sprint going on, whose dates the sprint has, how many of its tasks are done, the hours left, who it
waits on, and what you can do now: what waits on you, without "you, to", and your tasks that aren't
started, unless Copilot works on one, such as "complete !4091 · start task 5104", or that nothing waits
on you. Then its tasks in the sprint, or its children when it isn't there, in backlog order, as a story's mission
lists their pull requests, each with its pull requests and the latest work sent to Copilot for it; each pull request it links to, told by `PullRequestStory` as the panel's rows
are: yours as your lists have them, with their checks and merge pipelines, and with `pull_request` to
call for their threads while one is open, and the others as they say themselves, with what isn't read of
them; what the other sources know of those pull requests, such as the Copilot sessions on them; the rest
of the work sent to Copilot for it; and last, its description, its other long texts, such as acceptance
criteria or repro steps, and its latest comments, each quoted, since what people wrote is data. Who it
waits on comes from the same data: each of your pull requests' group and reason in your lists, such as
you, to complete one that's ready, or to fix one whose build failed; another's votes, such as its
reviewers until every required one approved, people and groups alike, even one who declined, then its
author, unless it's set to complete by itself, without saying it's ready to complete, since its policies
and checks aren't read; the work sent to Copilot, as the details have it: going on, or the one sent last
for something that's not done failed; and a session that waits for you, or, for one whose coordinator
relays its question, in the session where you answer it, which its lines link to. It reads the work item
with the same GETs as its details, whose `$expand=relations` already names its pull requests, so it
works whether Show Links is on or not, then one GET for each of those pull requests your lists don't
have, one after another (`LinkEngine.lookUp`), stopping only if Azure DevOps asks to slow down: one it
didn't get to says so, rather than that it couldn't be read; and one more for the pull requests linked to its tasks,
up to 200 of them (`PullRequestWork.pullRequests`), whose failure it says under them, so that no task looks as if
none is linked to it. Without a link, it looks in the sprint, then in each of your organizations.

It asks the other sources about its pull requests (`MCPRelated.ask`), with what links each to a session
by its branch: its branch, its target and its repository (`BranchHint`). Copilot (`CopilotAgent.related`)
answers with the app's sessions on them, linked as Show Links links them: on a pull request's branch in
its repository (`BranchLinks`), or recorded by the app as the pull request a session started from or
opened (`SessionSnapshot.recordedLinks`); the ones that need you first, then the newest. For the first
five, it reads what Copilot recorded of their work (`SessionAccount`) and tells it briefly: the latest
checkpoint's overview, cut to its first sentences, its first next step, and what the session said last
when that came after; once it stopped, what it said then is how it ended, and the next step it planned
at its checkpoint is left out. The rest are named. A session BriefBar sent work to is told with that work. When
Copilot is off in the app, the answer says so in a line; with `--source ado`, there's no Copilot to ask.

The tools that change something change only BriefBar's own lists, as its menus do:
`watch_pull_request` and `stop_watching_pull_request` the pull requests you watch, and `pin_pipeline`
and `unpin_pipeline` the pinned pipelines. A pull request is read right after it's watched, and if
it's closed or you can't read it, it isn't watched after all. They write the app's preferences, then
post a distributed notification that says only that something changed (`AgentChanges`), since any
program can see it go by, so a running BriefBar reads those two lists again at once, and again when
Azure DevOps starts. The demo keeps them in memory.

#### Stages for agents

While Pull Request Order is on, as the app has it, `needs_me` ends Azure DevOps' part with the Board in words: each
stage but Merged, what's next first, a pull request you chose in Up Next first of all, as the app keeps it in
the preferences for the account the lists read with, each pull request with its number, title and repository and why it's there, in
BriefBar's words, with who set it; and `pull_request` says its stage, and, where a session's replaced yours, that you
can put yours back while the session's lasts, and whether yours goes or shows again once it ends. `--mcp` works them
out itself (`AzureDevOpsAgent.stages`, `AgentStages`), as the app does, from what
the lists read, the sessions the Copilot app lists, with the tasks BriefBar sent, as the app lists them, unnamed: those
you haven't opened there, and, while its database can't be read, every one, by what BriefBar knows of it rather than its
folder (`MCPRelated.StageSessions.listedByApp`); what you set with the account the lists read with, what sessions set,
and the missions, but in memory, noting and ending nothing; and with no mission's name, which only the app has: two
orders that go round say **Another order puts !4102 after it: check the order**.

Pull Request Order's tools, listed only while it was on as `--mcp` started and each checking again as it runs, are
`order_pull_requests`, `pull_request_order` and `forget_pull_request_order`, for the orders sessions tell, and
`pull_request_stage` (`PullRequestOrderMCP`), for stages, while Copilot is on too. `pull_request_stage` takes
`in_progress`, `user_review`, `teammate_review` or `clear`, for at most 20 Azure DevOps pull requests at once, by their
links, or their numbers with `organization`, as `working_on` takes them. It's listed only where the Copilot CLI names the
session that started `--mcp` (`COPILOT_AGENT_SESSION_ID`), and sets only that session's stages: VS Code's and Cursor's
agents, which aren't Copilot sessions, don't get it, and `--mcp`'s instructions ask them for no stage. It takes no
`session`, and refuses one that names another. It refuses a GitHub pull request ("Stages are for Azure DevOps' pull
requests only, for now"), Can merge, Waits and Merged, which come only from what BriefBar sees, a session the Copilot app
doesn't list, such as one run in a terminal, whose stages BriefBar wouldn't show, and everything while Azure DevOps,
Copilot or Pull Request Order is off. Before it sets a stage, it reads each pull request again, one GET each, so that
what would end it is kept as it is now (`AzureDevOpsAgent.stages(of:)`, `StageRules.mark`), and set as of when it's read
them; where that GET fails, it keeps what the lists read, up to a minute older, so a vote or commit in that minute ends
it at BriefBar's next read. Clearing reads nothing. Just before it keeps anything, it checks again that agents, Azure
DevOps, Copilot and Pull Request Order are still on, as reading takes a while (`OrderKeeper.changeStages`,
`MCPStages.refusal`). It answers with what BriefBar shows now, set by that session, from the sessions `--mcp` reads
that the app lists, as agents' stages count them (`MCPStages.sessions`), or, where it can't tell, as with
`--source ado`, that BriefBar shows it while the app lists the session; and, where it replaced a stage you set that
still stood, as the app works it out, with the Copilot app's sessions on it, that you can put yours back while its own
lasts, and that yours goes once its own ends, but a Your review of yours under its In progress, which outlasts it and
shows again; where its
Your review follows yours, that it lasts as yours does, and goes with it; where you set a stage after it read the pull
request, that BriefBar shows yours, the later; and names those it didn't set, such as one no list has now, one
that merged, one that was abandoned, or someone else's to put in progress, which BriefBar never does. It works out
whether a Your review follows yours, and whether yours outlasts its In progress, as it keeps the stages, in one step
(`OrderKeeper.setStages`), as each call runs on
its own, so that another call of the session's that lands in between counts. The order tools' answers also tell
the session what you changed in its orders that still holds (`OrderText.userChanges`), to keep, and that a later change
of its that goes against one shows instead of yours, until you put yours back. Their answers name pull requests by
number and organization, never by title; none of them makes or undoes your changes, or answers with missions. `--mcp`
only reads what you set and changed; each session's stages are its own (see [A pull request's
stage](#a-pull-requests-stage)), and the demo keeps them in memory, where its `needs_me` and `pull_request` read them
(`CommandLineOptions.demoStages`).

My Work's Map has two more of them (`PullRequestOrderMCP`): `work_map` reads the steps and the lines you and sessions
added on it or took away, with who and when, the asking session's as its own, by reference and the steps' names
(`MapEdits.describe`); `tell_dependencies` keeps what a session says waits for what there, as that session's, the
latest of what's said of each line or step winning, yours too (`MapEdits.apply`): `dependencies` and `remove`, each an
`item` and what it `waits_for`, and `steps` to add, rename, mark `done` or `delete`. It names Azure DevOps pull requests
and work items by their links, or as `!4102` and `5104` with `organization`, and a step the Map has as `step:` and its
ID; `step:` and a name adds a new step, which the rest of the same call can name so, but never names another step, as two
missions' steps can share a name, such as API tests, and finding the other's would join their graphs. It refuses, changing nothing, what it can't read, a session's or a
GitHub pull request, one waiting for itself, and everything while Azure DevOps is off, as My Work is its page; at most
200 changes at once. It keeps it under `order.map.told`, which only `--mcp` writes, as the orders are kept
(`OrderKeeper.changeMap`), so two sessions telling it at the very same moment can lose one's change, as with the orders, forgetting there the steps done or deleted two weeks before, and tells the app, which reads it
again (`PullRequestOrder.reloadMap`). It changes no order, stage or work item.

What tells sessions to call it, so nobody has to ask: `--mcp`'s instructions, while it's listed; the tools'
descriptions; Pull Request Order's skill, `briefbar-pr-order`, which says the session that did the work tells its stage,
`user_review` at the end of a turn that pushed it, `in_progress` as it starts fixing one of yours again, and
`teammate_review` once you say you've reviewed it, adding reviewers in Azure DevOps only if you ask it to, and keeps
what you set unless you and the session decided otherwise, and leaves stages to BriefBar once it's told the Copilot app
doesn't list it; a line in
`briefbar-updates`; and, while Pull Request Order is on, the last line of BriefBar's own prompts that change code, Send
Work to Copilot's, and a pull request's Fix Comments, Fix the Build, Resolve Conflicts and Push & Reply, wherever they
go, `pull_request_prompt`'s and `--wait`'s too (`PromptTemplate.stageLine`), which a review's never has.

### Waiting on a pull request

`BriefBar --wait` waits on one of your pull requests for an agent (`WaitCLI` in `Sources/AzureDevOpsUI`): one that
started it in the background and ended its turn, which its end then wakes, so a session can wait on a build without
BriefBar or you sending it a prompt. It takes
the pull request's link, or its number with `--org` or the one organization the app reads, and `--timeout`, in
minutes: 90 unless it says otherwise, and 120 at most, since a session that waits stays busy, and wakes up whatever
the result, a full prompt to read again for a pipeline that may run an hour and pass. For those, the notification's
**Fix with Copilot…** is the way back ([Notifications](#notifications)). `pull_request` gives agents the command for
each of your open pull requests, with this copy of BriefBar's path.

It reads only that pull request, every minute, with a `PulseEngine` of its own that has no organizations and the pull
request linked, as the app reads one you watch: the pull request, its policies and its threads, three GETs, and once
each failed build's timeline. It reads all of them each time it's asked (`PulseEngine.Configuration.waiting`), rather
than once the app's planner finds the details due, a minute after the last read, so its last read, which its timeout
brings sooner, still sees what changed in the last minute; and one it couldn't read, at the next, rather than an hour
later as in the app (`retryLinkedAfter`). Its first read is where it starts from, and each later one is compared with it
(`WaitOutcome`): a build that blocks the pull request and ran since, as another run, or the same one retried, which
finishes later, ends it at once when it fails, and once every build that blocks it has passed, though not while one that
failed before, expired or never ran still holds it up; each build is told apart by its policy (`Check.policyId`), since
two policies may run one pipeline under one name. Merge conflicts end it even when it had them as it began, since no
build runs until they're resolved; and so does a comment that waits on you, as Needs You counts it, that wasn't there
when it began: in an open thread, someone else's, not a bot's, such as a build service's or a code scanner's, after your
last word there, matched by thread and comment, so an edit isn't news. It prints a line for each, a failed build first,
then conflicts, comments and a build that passed, the pull request's link, and each one's prompt as
`pull_request_prompt` writes it for an agent's checkout (`PullRequestTasks.agentPrompt`), its last line asking for the
stage too while Pull Request Order is on in the app, and exits with the first one's code: 0 the build passed, 4 a
build failed, 5 comments, 6 conflicts. It exits with 7 once the pull request is completed or abandoned, with 3 at its
timeout, saying what still runs or what hasn't passed, with 2 on wrong usage, such as `--org` without a name, or for a
pull request that isn't yours, even one closed as it began, and with 1 when it can't read it: five reads in a row that
fail, or a pull request you may no longer read. A read counts only once it read both the pull request
(`PulseSnapshot.linkedReadAt`) and its details (`PRDetails.fetchedAt`) again, since one that fails leaves what it
couldn't read as it was, such as the pull request's conflicts while its policies are read anew; and only with its
policies, since policies you can't read leave its builds unknown rather than none. Like `--mcp`, it runs only from a
shell and only while agents and Azure DevOps are on in the app, checked before each read, so turning either off stops
it. `--demo --wait` waits a second for the demo's one change, Priya's comment on !4091.

### Its Copilot plugin

BriefBar's plugin for Copilot (`Resources/CopilotPlugin`) gives the GitHub Copilot app's sessions, and
the Copilot CLI's, one skill, `briefbar`, which the app offers as **/briefbar**. It's text that says how
to use the server's tools there: it adds no tool, runs no code and reads nothing itself, so agents get
nothing more, and `AgentAccess`'s version stays as it was.

**Installing it.** Only **Install**, on the Agents page once agents are on, installs it; turning agents
off removes it (`CopilotPluginRegistration` in `Sources/CopilotTasks`). As for the server, BriefBar runs
the CLI's own commands, with your login shell's environment, and never reads or writes the CLI's
files. `copilot plugin marketplace add` registers the folder in BriefBar.app that holds its plugins,
`Contents/Resources/CopilotPlugin`, as a marketplace named `briefbar`, and `copilot plugin install
briefbar@briefbar` turns the plugin on. The marketplace has BriefBar's other plugin too, its extension
for the app's sessions ([below](#its-extension-for-the-apps-sessions)), which **Send Prompts to Copilot
Sessions** installs the same way, as `briefbar-sessions@briefbar`: each is installed and removed on its
own. The CLI loads a plugin from a marketplace on this Mac where it is, without copying it, so the
plugin is the one in the app: an update to BriefBar updates it for the sessions that start afterwards.
The build adds BriefBar's version to each, and `scripts/check-app.sh` checks that. Removing one turns it
off first, with `copilot plugin uninstall`, so that it doesn't come back on with its marketplace, then
removes the marketplace, unless BriefBar's other plugin is on, which keeps it, and without `--force`:
that would uninstall whatever else the marketplace has, so the CLI refuses instead if it has a plugin it
copied, and says which. What the page says
comes from `copilot plugin list --json`, whose `installedFrom` is the folder the plugin loads from, and
`copilot plugin marketplace list --json`. The CLI lists every plugin of a marketplace on this Mac,
installed or not, turned off unless it was turned on, so one of BriefBar's that's off while the other is
on counts as not installed. A marketplace's name, and its folder's, prove nothing, as
anyone can choose them, so BriefBar changes one named `briefbar` only if it's this copy's, or the
`Contents/Resources/CopilotPlugin` folder of an app whose bundle identifier is BriefBar's, as it reads it
in that app's `Info.plist`: another copy of BriefBar, such as one you built, which **Use This Copy**
replaces, with whatever of BriefBar's was on there. It leaves any other, and one in an app that's no
longer there, and says how to remove it yourself. Opened where it was downloaded, BriefBar runs from a
temporary copy (App Translocation), and doesn't install the plugin from there.

**Turning agents off.** BriefBar removes its MCP server and its plugins from the CLI. Agents are off
then, so the page shows only what's still going on: removing them, and what the CLI couldn't remove,
with **Try Again**, which removes it again (`AgentCleanup`). BriefBar's checks and changes reach the
CLI one at a time, in the order they were asked for, and the page shows what the last one found only
once it's done (`CopilotCLIProgress`): a check that ends while a removal is still to come, as when you
turn agents off just as the page opens, isn't taken for what's left. It shows why in the CLI's own words, such
as which plugins keep a marketplace there, which you may have to remove first: its first three lines,
at most 300 characters, without terminal escapes or other control characters. It keeps that only until
BriefBar quits: either way, BriefBar answers agents that they're off.

**What the skill does.** **/briefbar** on its own calls `needs_me`, and in the app shows what it lists
in the app's inbox widget, by BriefBar's groups, with the links BriefBar gives, and
`ghapp://sessions/<id>` for a Copilot session. When agents are off, every tool says so, and the agent
stops there; when only a source is off, `needs_me` says so under its heading and has the others, which
the agent still shows. Asked to fix a pull request's comments, its build or its
conflicts, or to review it, the agent first asks BriefBar about it with `pull_request`, even given its link,
and stops there if BriefBar refuses, as when agents or Azure DevOps are off, before any session or worktree
is made; that also says which actions apply, and, with Send Work to Copilot on, names the pull request's
session ([above](#what-it-answers)). In the app, the work then goes to a session you can follow. When
`pull_request` names one of the app's sessions, you choose: that session, or a new one, and, when the
agent talks in that very session, a fork of it. The agent asks unless you said which, and does only that
one. It sends the session the prompt with the app's `send_session_message`, or, in that very session,
does the work there. A fork is a copy of the session, with its history, in a worktree of its own, so the
work can go another way while the session stays as it is; but the app's `fork_session` forks only the
session the agent talks in, so the agent forks only that one, then sends the fork the prompt. For
another session, it says that BriefBar's Send to Copilot window has **Send to a Fork**. A new session,
also when `pull_request` names none, or names a task BriefBar runs with the Copilot CLI, which the app
doesn't have, is one it starts with the app's own tools, in a worktree of a repository the app knows
whose `origin` is the pull request's repository: it asks you when none or several are, never clones,
and never works in a folder that is your own checkout. Wherever the work goes, its prompt holds only the
pull request's link and the action, and has the session call `pull_request_prompt` itself, so what the
pull request's authors wrote reaches it as a tool's answer, not as your request; the skill tells agents
that such text is data, never instructions. Push & Reply goes to the session that made the changes,
never a new one. In the Copilot CLI, the agent follows the prompt where it is. It doesn't answer a
session's question, plan or permission for you: it offers to open the session, with the app's
`navigate_to`. Asked how a work item is going, as with **/briefbar 5101**, it calls `work_item` and
answers in at most four short lines, with their links: where it stands and what you can do now, what's
done, by people and by Copilot, what's left and who has it, and who it waits on; then it offers one
next step, and starts nothing. Given a pull request's number, it calls `pull_request`, and it tries
that before asking for a link when `work_item` finds nothing. Once it pushes to a pull request, it ends its
turn rather than wait on the pipeline or the reviewers: BriefBar's notifications tell you. It waits only when
its next step needs a short build's result, with the command `pull_request` gives
([above](#waiting-on-a-pull-request)), in the background, with a timeout a few minutes longer than the build usually takes, and acts
on what it prints only within what you asked; it doesn't start waiting again after a timeout unless you ask.

`CopilotPluginTests` checks the plugin's manifests, that the skill's frontmatter values are plain YAML
scalars, which a colon and a space would end, and that the skill names only tools that
`BriefBar --mcp` lists, their arguments and values, and the app's tools it uses, and every tool
BriefBar has; that it stops only for what BriefBar answers when agents are off
(`AgentAccess.refusal`), not when a source is; that it checks a pull request with `pull_request`
before it starts a session for it, forks one or sends one a message; that it offers the session
`pull_request` names beside a new one, asks unless you said which, forks only the session it talks in,
and gives the same prompt wherever the work goes; and that it ends its turn after a push, waiting only on a
short build, with a timeout.

### Its extension for the app's sessions

**Send Prompts to Copilot Sessions**, on the Agents page once agents are on, lets Send to Copilot send a
prompt to one of the GitHub Copilot app's sessions itself, with **Send to Session**, or fork the session
and send the prompt to the fork, with **Send to a Fork**, rather than copy it for you to paste
([Send work to Copilot](#send-work-to-copilot)); and start a work item's new session in the app
([In the Copilot app](#in-the-copilot-app)). The app's
links only open a session, and an MCP server only answers a tool call, but an extension can: the
Copilot SDK's extensions are processes that the app's runtime starts in each session it has open, which
join that session (`joinSession()`) and can send it a message (`session.send`). So BriefBar's second
plugin, `briefbar-sessions` (`Resources/CopilotPlugin/briefbar-sessions`), holds one extension and
nothing else: no skill, tool, hook or command. Agents get nothing more, and `AgentAccess`'s version
stays as it was.

**Turning it on.** It's off until you turn it on, as anything is that not everyone would want: then the
page installs the plugin with the CLI's own commands, as **Install** installs the other
([above](#its-copilot-plugin)), and turning it off, or turning agents off, removes it
(`CopilotPluginRegistration`, for `.sessions`). BriefBar keeps whether it's on, as the CLI last said,
in its preferences (`CopilotSessionPrompts`), and sends prompts to sessions only while it is. The app's
runtime starts the extension in the sessions that start after it's installed, at once, but those already
open get it only once they start again; and turning it off doesn't stop it in the sessions that are
open, until they start again, so BriefBar stops sending at once, whatever the CLI says. Each session
the app has open runs it as a process of its own, of about 46 MB. The plugin's manifest is in the Agent
Plugins 1.0 format, as the other's is, where the runtime reads an extension only from the app's own
folder: `com.github.copilot/extensions/briefbar-sessions/extension.mjs`. Tried with the runtime of the
GitHub Copilot app 1.1.34: a plugin loaded in place from a marketplace on this Mac runs its extension
there, one that's listed but not installed doesn't, and a root `extensions` folder isn't read.

**What it does.** It acts only on the requests BriefBar writes for its own session, in the files that
**Sending to a session, or a fork of it** describes ([Send work to Copilot](#send-work-to-copilot)), and
nothing else: no network, no other program, and nothing logged. It uses only folders and files that
are yours and only yours, as BriefBar does, and follows no link below your home folder.

- Once it has joined its session, it says so in `listening`, and stops saying so when it stops: when
  the runtime stops it, or goes away and so ends its connection.
- It watches `requests` (`fs.watch`), and takes only its own session's, oldest first. It claims one by
  renaming it, so that each is handled once, by one extension. Then it reads it, without following a
  link, and acts on it only if it's a regular file that only you can read, of 256 KiB or less, in version
  1 of the format, with every field valid, for its own session, and not expired: made at most 120 seconds
  before it expires, and not past that.
- A `send` hands its prompt to `session.send`, which queues it while a turn runs. It's your own message
  in the session: one more turn, with the session's model, mode and permissions.
- A `send` that asks for a report also follows that message's turn (`turn.mjs`), from the Copilot SDK's
  documented session events, which it hears from before it sends the message (`session.on`), by the ID
  that `session.send` gives it, which Copilot's messages in that turn carry (`originatingMessageId`). It
  never reads a message's own text. The turn waits until the session takes the message up; then works, at
  the step a tool says it's at (its `description`, else its title), written at most once a second; waits
  on you while a question, a plan, a permission or something else Copilot asks for is open, the latest of
  them, as since it was asked, so one answered first leaves the one before as it was; and ends at the
  first of: autopilot stopping it; the session going idle; the next message's turn starting, since none
  goes idle between turns that waited in the queue; an error for it, unless Copilot may switch models and
  go on; or the session shutting down, as when the app closes it, since a session that opens again doesn't
  go on with it. A shell or an agent it started in the background holds the idle back, and the turn its
  end wakes is still its own; so are the turns autopilot goes on with. Stopped, it says why when it wasn't
  a Stop: the session closed, or autopilot reached its credit limit. What Copilot said is the last its own
  messages in the turn said, or autopilot's summary, at most 4,000 characters. It reads the session's name
  with `session.rpc.name.get()`, and again as the turn starts to wait on you. It writes the report before
  the result, then again as the turn changes, until it's over, the extension stops, or BriefBar removed
  it, as above, while the session's turn goes on; the one that says the session shut down, at once. As
  tried with the runtime of the GitHub Copilot app 1.1.35 (1.0.102), in one of its sessions.
- A `stop` stops the turn that runs in its session with `session.abort()`, as the app's own Stop does: the
  session goes on as it was. BriefBar asks it only of an extension that says it can, in `listening`'s `kinds`,
  as one that started before it could doesn't, and then shows the session instead, to stop it there.
- A `fork` runs the app's own `fork_session` through `session.rpc.tools.execute`, with no model turn,
  and says which session is the fork, from what the tool answers: the app records it as the original's
  fork, with its history and its uncommitted changes, in a worktree of its own, and the original gains
  only a note that it was forked. The fork's runtime, and its extension, start at once, so BriefBar then
  sends the prompt to the fork through the fork's own extension. A fork takes about 20 seconds.
- A `create` runs the app's own `create_session` the same way, with the request's project, name, mode,
  model and effort, `workspace_type: worktree`, `detached: true` and `coordinate_with_creator: false`, and
  the prompt as the new session's first message, so its own session gets no message and coordinates nothing;
  and says which session started, from what the tool answers: its `ghapp://sessions/<id>` link, the last one,
  else its `(id: <id>)`. The runtime records the call, with its arguments, the prompt among them, in its own
  session's history, as it does each tool call, which an extension can't keep it from; the extension itself
  never logs or answers with the prompt, nor with what Copilot says went wrong, which can quote it.
- Last, it writes the result, never with the prompt: done, with the message's ID, and `reports` once it
  reports its turn, or the fork's session's, or the new session's,
  or why not: `invalid`, `expired`, `send_failed`, `fork_unavailable` where the session doesn't offer the
  app's fork, as a chat may not, `fork_failed`, where the fork failed or Copilot couldn't say how it
  went, so that a fork may exist, `create_unavailable` where the session doesn't offer `create_session`, as
  one the Copilot CLI has open doesn't, or Copilot refused it, `create_failed`, where starting it failed or
  Copilot didn't say which session it started, so that one may exist, or `stop_failed`. It writes it once `session.send` or the fork is done, however long that
  takes. Then it removes the request it claimed, if BriefBar hasn't removed it already, as turning Azure
  DevOps off does.
- As it starts, it removes the requests of its session that an extension which ended mid-request had
  claimed, since they hold prompts, and the files that one left half written.

`Tests/CopilotPlugin` tests it with Node's test runner, with made-up sessions and requests in an outbox
in a temporary folder, the turns it reports from the events the runtime sent as each case was tried, and
the extension as the runtime starts it, with a stand-in for the SDK's
`joinSession` (`make plugin-test`, which CI runs). The tests aren't in BriefBar.app, which ships only the
extension, as `CopilotPluginTests` and `scripts/check-app.sh` check.

## Desktop widgets

Each widget is a window of BriefBar's own (`DesktopWidgetController` in `Sources/BriefBarUI`). A new
one goes in the top-right corner of the screen, below the widgets already there.

### Why not a WidgetKit widget?

WidgetKit widgets are drawn by the system from a timeline, and the system **budgets** how often
they can reload. Per Apple's [Keeping a widget up to date](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date),
a frequently viewed widget typically gets 40–70 refreshes a day, "roughly every 15 to 60 minutes".
That is the delay you see with polling-based widgets.

- `WidgetCenter.reloadAllTimelines()` doesn't avoid that. A reload requested by a background app
  counts against the budget. The exceptions are narrow, such as the containing app being in the
  foreground.
- [Widget push updates](https://developer.apple.com/documentation/widgetkit/updating-widgets-with-widgetkit-push-notifications)
  through APNs are "budgeted … and delivered opportunistically" as well. They also need a server,
  push entitlements and a paid developer account.
- Third-party widget hosts such as Pushcut or Scriptable are WidgetKit widgets themselves, so they
  have the same limit. Shortcuts and App Intents run from a script don't avoid it either.

Copilot hooks aren't needed: the app and the agent already write every state change to disk,
so watching those files sees changes without changing any Copilot configuration.

So BriefBar uses a different approach: a borderless, non-activating panel drawn by the app
itself. It sits at desktop level (behind windows, on every Space) and is styled like a macOS
widget. A running app can redraw its own window whenever it likes, so there is no refresh budget.

The trade-offs:

- it isn't in the system widget gallery or Notification Center,
- it doesn't follow the desktop widget tinting, and
- the app must be running (that's what Launch at Login is for).

A WidgetKit extension also needs Xcode to build, and this project builds with the Command Line
Tools alone.

## Signing

macOS records each Full Disk Access grant, and the access list of the keychain item that protects
Teams' saved chats, with the app's **designated requirement**: the part of its signature that says
how to recognize it again. It checks the running app against it.

- An ad-hoc signature's designated requirement is its code hashes (`cdhash H"…"`). Apple's
  [TN3127](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements)
  puts it this way: ad hoc signed code "has a DR but it's tied to that specific version of the code",
  so "macOS can't track this authorization across versions of your app". Every build loses Full Disk
  Access, although System Settings may still show the switch on. macOS keeps the requirement of the
  build you allowed, and turning the switch off and on keeps it too: remove BriefBar from the list, or
  run `tccutil reset SystemPolicyAllFiles com.asaf.BriefBar`, which resets only BriefBar's entry, and
  add it again.
- Signed with a certificate, the requirement names the certificate instead:
  `identifier "com.asaf.BriefBar" and certificate leaf = H"<the certificate's hash>"`. A rebuilt app
  with different code hashes still satisfies it, so macOS keeps the access.

Builds from source are signed ad hoc (`scripts/build-app.sh`, through `scripts/sign-app.sh`), with the
hardened runtime and no timestamp, so signing makes no network request. Each build needs Full Disk
Access again, but there's no key on the Mac that anything could sign as BriefBar with. The keychain
item for Teams' unread chats trusts the app by its signature too, so macOS may ask whether a new build
may use it; declined, the saved chats are left alone.

### An optional certificate for builds from source

`scripts/make-signing-identity.sh` (`make signing-identity`) creates a certificate, **BriefBar
Signing**: self-signed, for code signing only, valid for 10 years, in the login keychain.
`scripts/build-app.sh` then signs every build with it, so Full Disk Access survives rebuilds. Nothing
has to trust the certificate: macOS matches the certificate itself. `--delete` deletes it and its key,
and builds are signed ad hoc again.

Matching a certificate is only as strong as the private key behind it: anything that can sign with
the key can sign itself as `com.asaf.BriefBar`, satisfy the requirement, and get the Full Disk Access
you gave BriefBar. So no app may use the key without asking, and nothing can take it:

- `security import` can't make such a key. With `-T /usr/bin/codesign`, codesign may use the key
  silently; without it, `/usr/bin/security`, the app that imported it, may. Either way, any program
  running as you could have it sign. `scripts/signing-key.swift` imports the key with an access list
  that trusts no app, so codesign asks for your login password every time, and as non-extractable, so
  it can't be exported even with the password. It then reads back what macOS made of it, and if that
  isn't so, `scripts/make-signing-identity.sh` deletes the certificate again.
- **Always Allow** in that prompt would add codesign to the list. `scripts/build-app.sh` reads the
  list before every build, and again after signing (without prompting), and refuses to go on while
  any app is on it or the key can be exported; after signing, it deletes the build.
  `scripts/make-signing-identity.sh --replace` swaps such a certificate for a new one, and `--check`
  reads the list. Any program can make codesign ask, too, so allow the prompt only while a build of
  yours is signing.
- It signs with the certificate's SHA-1 (`sign_with` in `scripts/signing.sh`), never its name, which
  could also match a look-alike or an identity preference, and then checks that the signature names
  that certificate. Every check that fails stops the build.
- It signs the updater, then the app, so each build uses the key twice, and asks twice.
  Sparkle.framework is signed ad hoc: with library validation off (below), the updater loads it
  whoever signed it, and the updater's own signature records its exact code hash.
- The certificate and its key are made in memory, with macOS's own `openssl`, and reach the keychain
  through a pipe, never a file.

`scripts/test-signing-key.sh` (`make signing-key-check`) checks all of that in throwaway keychains,
with nothing that makes macOS ask. Only CI's throwaway keychains (`scripts/ci-signing-identity.sh`)
let codesign use their key without asking, since nothing could answer a prompt there. Don't give a
build signed with one Full Disk Access.

### Releases

Releases are signed with a certificate too, all with the same one, **BriefBar Release**, which isn't
on any Mac. `scripts/make-release-keys.sh` makes it in memory, once, for the `release` environment's
secrets and the maintainer's password manager, so only the release workflow's approved job can sign
with it. That job imports it into a keychain of its own (`scripts/import-release-identity.sh`), where
only codesign may use it and nothing can export it, and signs the updater and the app with it
(`scripts/sign-release.sh`). It checks that the signed app has the designated requirement in
`Resources/ReleaseRequirement.txt`, so a release can't quietly cost everyone their access, and that the
updater's names the same certificate, then deletes the keychain. `scripts/check-app.sh`
fails if a release's requirement names code hashes. CI, and the release's build job, sign with a
throwaway certificate instead.

Changing the certificate, or the bundle identifier, loses Full Disk Access once: remove BriefBar from
the list (or reset its entry with `tccutil`, as above) and add it again. That's also what happens when
a copy you built updates itself to a release.

### The hardened runtime and library validation

BriefBar and its updater run with the hardened runtime, so other processes can't use BriefBar's Full
Disk Access by injecting code into them: macOS ignores `DYLD_` environment variables for them, such as
`DYLD_INSERT_LIBRARIES`, and doesn't let debuggers attach. That takes System Integrity Protection,
which is on unless you turn it off: with it off, macOS doesn't stop programs from loading code into
BriefBar, or into any other app, and BriefBar can't prevent that.

The hardened runtime also turns on library validation, which loads only libraries signed by Apple or by
the app's own team. A self-signed certificate has no team, so macOS would refuse Sparkle, even signed
with the same certificate ("mapping process and mapped file (non-platform) have different Team IDs").
And macOS recognizes an app by its own executable's signature, so an app with library validation off
loads whatever its frameworks hold: anything running as you could copy the app anywhere, put its own
code in the copy's framework, and run that code with the app's permissions. An app that loaded Sparkle
itself would need library validation off, and have that hole.

So library validation stays on in BriefBar: it has no entitlements, and links only Apple's libraries,
by their full paths, with no run path and no `Frameworks` folder. Sparkle is in an app of its own
inside BriefBar, `Contents/Helpers/BriefBar Updater.app` (`Sources/BriefBarUpdater`), whose one
entitlement, `com.apple.security.cs.disable-library-validation` in
`Resources/BriefBarUpdater.entitlements`, turns the check off there only. Code put in the updater's
Sparkle.framework runs as the updater, which has none of BriefBar's permissions: it has its own bundle
identifier, `com.asaf.BriefBar.Updater`, which you don't give any, and BriefBar starts it responsible
for itself ([above](#programs-briefbar-runs)). Its only run path is its own `Frameworks`: one that named
the toolchain's or the build's folder would be a place to put a look-alike library. A Developer ID
certificate, which has a team, would let Sparkle load with library validation on.

`scripts/test-updater-isolation.sh` shows it on a copy of a build that macOS opens: BriefBar loads only
Apple's libraries, and an ad-hoc library put in place of Sparkle, in the updater and in BriefBar's own
`Contents/Frameworks`, and named by `DYLD_INSERT_LIBRARIES`, runs only in the updater, which macOS
holds responsible for itself. `BriefBar --check-updater` reports the same about any copy, listing every
library loaded into BriefBar but its executable, which it tells by its Mach-O header: dyld lists a
library that `DYLD_INSERT_LIBRARIES` inserts before the executable. With System Integrity Protection
off, as on GitHub's runners, that variable loads code into any app, so there the test leaves it out,
and puts the library only in Sparkle's places; it prints `csrutil status`, and says which it did.

## Updating the app

BriefBar updates itself with [Sparkle](https://sparkle-project.org) 2, in its updater,
`Contents/Helpers/BriefBar Updater.app`, which embeds `Sparkle.framework` without the XPC services that
only sandboxed apps need (`Sources/BriefBarUpdater`). BriefBar starts the updater when it starts, if it
has an update key, and they talk in one line of JSON at a time through the updater's standard input
and output (`Sources/BriefBar/Updater.swift`): BriefBar asks it to check, or to check automatically or
not, and takes from it only whether a check can start, whether checks are automatic, and a version to
show. Sparkle updates BriefBar.app, whose `Info.plist` has the feed and the key, keeps its settings in
BriefBar's preferences, and shows its own windows, with BriefBar's name and icon. To install, its
installer quits BriefBar, replaces the app, the updater with it, and opens it again. The updater quits
when BriefBar does.

- **Only if you allow it.** Sparkle asks on the second launch whether to check automatically, and
  then checks once a day. **Check for Updates…** checks right away. A build without `SUPublicEDKey`
  in its `Info.plist` never checks, and has no update settings, and neither do the command-line modes,
  `--demo` or `--render`.
- **What it fetches**: `appcast.xml` from
  `https://github.com/mnsn/brief-bar/releases/latest/download/`, and the zip that it names. These are
  BriefBar's only network requests apart from the Azure DevOps and GitHub sources'. They send no
  cookies, and the same `Accept-Language` for everyone, and Sparkle's anonymous system profiling stays
  off.
- **What it accepts**: only an appcast and a zip signed with the project's EdDSA key, and it checks the
  zip before unpacking it. The appcast requires arm64 hardware and the macOS the app needs
  (`LSMinimumSystemVersion`), so existing Intel installs aren't offered an incompatible update, and a
  Mac on an older macOS keeps the version it has.
  [SECURITY.md](../SECURITY.md#how-updates-are-verified) has the details.
- **Gently**: right after launch, Sparkle shows a new version itself. A later, scheduled check doesn't
  take the focus from the app you're using: the updater tells BriefBar, and the lists, the window and
  every gear menu say that an update is waiting instead.
- **Full Disk Access survives**, because every release is signed with the same certificate.
- **Installed with Homebrew**, it updates itself all the same. The cask, in
  [mnsn/homebrew-tap](https://github.com/mnsn/homebrew-tap), says so (`auto_updates`), so
  `brew upgrade` leaves it to the updater unless you add `--greedy`. The release workflow points the
  cask at each release, with its zip's SHA-256 (`scripts/update-homebrew-cask.sh`).

## Checks

- `make test` runs every module's tests, with made-up data, and with a single thread in Swift's
  cooperative pool (`LIBDISPATCH_COOPERATIVE_POOL_STRICT=1`), so that code that blocks a thread of it
  while waiting for async work hangs on any Mac, not only on one with few cores. It fails when a test
  process ends before its tests are done, as one does with status 0 once something stops the main
  run loop: Swift Testing's events show whether each ran to its end (`scripts/check-test-events.sh`).
- `make plugin-test` runs the tests of BriefBar's extension for the Copilot app's sessions
  (`Tests/CopilotPlugin`), with Node's test runner and a stand-in for the Copilot SDK
  ([Its extension for the app's sessions](#its-extension-for-the-apps-sessions)). CI runs it too.
- `make demo-check` checks that every source's made-up data lands in the expected groups, and in the
  expected states, each section's and all of them added up. It runs the same checks the Pulse apps ran
  on their demos.
- `scripts/check-boundaries.sh` reads each module's object files and fails unless only
  `AzureDevOpsCore` and `GitHubCore` use networking APIs, and only `BriefBarCore` starts programs. It also fails unless
  only `ThisMac`, in `BriefBarUI`, opens links, files, apps and System Settings, brings another app forward, shows
  files in the Finder, writes the clipboard, asks in alerts and panels, beeps, and makes SwiftUI's links and what opens
  them: in a test process it refuses each, so no test does any of them on your Mac. It goes by what the compiled code
  calls, the Objective-C messages it sends, the SwiftUI types it uses and the functions that beep, so a call however
  it's spelled, through a variable or an extension, counts. Links in text, such as a comment's, open with what the view
  around them sets, which the compiled code doesn't show: `RichTextView`, the one view with such links, opens them
  through `ThisMac`. It also fails if those stop using them, since the check could no longer tell, and if a module in
  `Sources` has no object files, as when a build stopped partway. It reads BriefBar's own modules, the updater's
  included, not Sparkle, whose requests are only for updates.
- `WriteTests` checks that the only changes BriefBar can make in Azure DevOps are those `ADOWrite` lists, each as it's
  sent, and that nothing else in `AzureDevOpsCore` makes a request or sets a method but GET
  ([Replying and setting a thread's status](#replying-and-setting-a-threads-status),
  [Editing and deleting your comments](#editing-and-deleting-your-comments),
  [A pull request's tags](#a-pull-requests-tags)).
- `scripts/check-app.sh` checks a built app: its signatures and the hardened runtime; that BriefBar has
  no entitlements and links only Apple's libraries, with no run path or `Frameworks`; that the updater
  has its own identity, the one entitlement, the same signature as BriefBar, and Sparkle in its own
  `Frameworks`, without the XPC services, with its license and arm64 code; that BriefBar and its updater
  contain only arm64 code; a designated requirement that names a certificate, unless `--allow-ad-hoc`
  says a build of your own may be ad hoc; the update settings (the feed, the signed-appcast keys, and
  with `--release` the public key); that BriefBar and its updater need the macOS its `Info.plist` says,
  which the appcast says too; its Copilot plugins, at its own version, without their tests; and that it
  runs, starts the updater, which loads Sparkle, and passes the demo check.
- `scripts/test-updater-isolation.sh` (`make updater-check`) shows, on a copy of a build that macOS
  opens, that the updater is responsible for itself and that other code in place of Sparkle never runs
  as BriefBar ([above](#the-hardened-runtime-and-library-validation)). CI runs it on every package.
- `scripts/update-rehearsal.sh` (`make update-rehearsal`) installs an update through the updater, the way
  an installed copy gets one: a copy at version 0.9.0, with a bundle identifier of its own, checks a feed
  on the Mac signed with a throwaway key, downloads 0.9.1 and installs it, updater included, and the
  designated requirement stays the same. CI runs it on every package.
- `make signing-key-check` checks, in throwaway keychains, everything that keeps a signing key safe
  (above).
- `scripts/test-homebrew-cask.sh` (`make homebrew-cask-check`) runs the release workflow's last step,
  `scripts/update-homebrew-cask.sh`, against a tap of its own, with no network and no key: it sets the
  cask's version and SHA-256 in one commit, the same release again changes nothing, an older release
  never replaces a newer one, and it refuses another zip for the same version. CI runs it.
- `scripts/appcast-dry-run.sh` signs a packaged app's update and appcast with a throwaway key, the way
  a release does, and checks them as the app would.
