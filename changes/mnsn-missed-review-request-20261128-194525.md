- **Pull requests sent in chats by their title.** With **Pull Requests Sent in Chats** on, a pull request's title as
  Azure DevOps shows it, "Pull request 123: Retry with backoff", counts as a link to it, since a link pasted into Teams
  may leave only that in its notification. A title doesn't say which organization the pull request is in, so it's
  listed only while **Organizations** has just one. And as a title is easily mentioned in passing, **Check Titles**
  first asks a model whether the message asks you to review it, and leaves the pull request out only when it says no:
  **Apple Intelligence**, on your Mac, by default, which lists titles without asking where it can't run; a model
  through GitHub Copilot, which gets the message, one premium request for each, and for each again after BriefBar
  restarts; or **Off**, which lists every title. Links are listed without asking, as before. BriefBar keeps the
  messages that name a pull request by its title alone in memory only, and `--chats` lists the titles too.

## Descriptions

Azure DevOps: with Pull Requests Sent in Chats, pull requests' titles in notifications too, "Pull request 123: …", and
the messages that name a pull request only by its title, kept in memory only; and, with a Copilot model chosen for its
Check Titles, each of those messages sent to GitHub Copilot, one premium request each, in a session the Copilot CLI
keeps.

After this update: with Pull Requests Sent in Chats on, Azure DevOps reads pull requests' titles in notifications too,
keeps the messages that name one only by its title in memory, and sends them to GitHub Copilot only when you choose a
Copilot model for its Check Titles.
