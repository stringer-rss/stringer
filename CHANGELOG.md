# Changelog

Changes that matter to people running Stringer, newest first. Each heading is
the date the change landed on `main`.

## 2026-11-28

### Breaking changes

- **Heroku: `rake lazy_fetch` removed.** If your Heroku Scheduler runs
  `rake lazy_fetch`, change it to `rake fetch_feeds`. The old task only queued
  jobs, so feeds didn't update while the web dyno was asleep
  ([#647](https://github.com/stringer-rss/stringer/issues/647)). You can also
  remove the `APP_URL` setting.

### Changes

- **Bootstrap removed.** Stringer now ships its own small set of styles
  instead of Bootstrap, so pages may look slightly different. This also fixes
  the field labels on the login, setup and feed forms, which had been out of
  place since the Bootstrap 5 upgrade.
