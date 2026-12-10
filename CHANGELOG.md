# Changelog

Changes that matter to people running Stringer, newest first. Each heading is
the date the change landed on `main`.

## 2026-12-10

### New features

- **Groups page.** A new page, linked by the folder button in the top bar,
  lets you add, rename and delete groups. Before, groups could only be
  made by importing OPML or from a Google Reader app. Deleting a group
  keeps its feeds; they just no longer have a group. To put a feed in a
  group, edit the feed.

- **Read one group's stories.** Each group on the groups page has a link
  to a page of just that group's unread stories, with its own refresh and
  mark all as read buttons.

- **Feeds page grouped.** Once any feed is in a group, the feeds page
  lists feeds under their group's name, with each group's unread count
  and a link to its stories. Feeds without a group come last.

## 2026-12-09

### Security

- **Feeds could be put in another user's group.** On instances with more
  than one user, someone could move their own feed into another user's
  group and then see that group's name in their OPML export or Google
  Reader client. Only group names were exposed. Update to get the fix.
  See [GHSA-cv66-34qc-xxx9](https://github.com/stringer-rss/stringer/security/advisories/GHSA-cv66-34qc-xxx9).

## 2026-11-30

### New features

- **Search archived and starred stories.** The archive and starred pages
  have a search box that finds stories by title. Note that
  `rake cleanup_old_stories` deletes read, unstarred stories after 30 days,
  so they can't be found after that.

- **Time zone setting.** Story dates and feed fetch times were always shown
  in UTC. Each user can now pick their time zone on the account page. New
  accounts start with the browser's time zone; existing accounts stay on
  UTC until you change it.

- **Why a feed is failing.** When a feed can't be fetched, hovering its
  status dot on the feeds page now says why (for example, the feed wasn't
  found, or the server took too long to respond), and the feed's edit page
  shows the reason along with the full error. Feeds that answer with an
  error page (like a 404) are now reported as such, rather than as a
  parsing error. Failing feeds are always shown in red; the yellow status,
  which guessed from a feed's saved stories whether a failure was
  temporary, is gone.

- **Theme setting.** The account page has a new Appearance section where
  you can pick a light or dark theme, or keep following your device's
  setting (the default).

- **Story authors.** Stories now show who wrote them, when the feed says,
  and the Fever and Google Reader APIs pass the author on to apps. Only
  stories fetched from now on have an author; refreshing an older story
  from its feed adds one if the feed still has it.
- **Feed icons.** Stringer now fetches each site's icon and shows it next to
  the feed's name in the story list and on the feeds page, with a generic
  feed symbol for sites that don't have one. Icons are stored in the
  database and served by Stringer, so your browser never contacts the
  sites you follow. Each feed gets its icon after its next fetch. Fever
  and Google Reader API apps get the icons too. In Fever, feeds without one
  no longer send a blank placeholder, so apps that find icons themselves,
  like Read You, can.

### Fixes

- **Requests identify as Stringer.** Stringer now sends a `Stringer` user
  agent when fetching feeds and site icons. Some sites, such as Ars
  Technica, turned away the generic one it sent before. Sites whose icon
  lookup failed are retried after a day.

## 2026-11-29

### New features

- **Dark mode.** Stringer now follows your system's light or dark setting.

### Fixes

- **OPML import keeps existing groups.** Importing an OPML file with a group
  that already existed in Stringer, such as re-importing a backup, removed
  that group's feeds from it and left new feeds ungrouped. Feeds now go into
  the existing group. If an earlier import ungrouped your feeds, importing
  the file again puts them back.

## 2026-11-28

### Breaking changes

- **Heroku: `rake lazy_fetch` removed.** If your Heroku Scheduler runs
  `rake lazy_fetch`, change it to `rake fetch_feeds`. The old task only queued
  jobs, so feeds didn't update while the web dyno was asleep
  ([#647](https://github.com/stringer-rss/stringer/issues/647)). You can also
  remove the `APP_URL` setting.

### New features

- **Google Reader API.** Apps like Reeder and RSS Guard can now sync with
  Stringer using the Google Reader API, alongside Fever
  ([#512](https://github.com/stringer-rss/stringer/issues/512)). Set an app
  password on your account page, then add a "Google Reader API" account in
  the app with the server URL shown there (`https://your-server/greader`),
  your username and the app password. Apps can read stories, mark them read,
  unread or starred, add, remove and rename feeds, and manage folders, which
  are Stringer's groups.

### Changes

- **Bootstrap removed.** Stringer now ships its own small set of styles
  instead of Bootstrap, so pages may look slightly different. This also fixes
  the field labels on the login, setup and feed forms, which had been out of
  place since the Bootstrap 5 upgrade.
