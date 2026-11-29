# Changelog

## Unreleased

### Fixed

- Grades, timetable and the rest of the data failed to load when KRÉTA had
  invalidated the access token server side. Requests now retry once after
  refreshing, and a refresh that lands while another request is in flight no
  longer overwrites the fresh token with an expired one.
- Startup could fail with `IsarError: An async write transaction is already in
  progress` and show an error toast. Every Isar write now goes through one
  queue, so the cache writes (which have to stay synchronous to save their
  links) can no longer collide with the theme or settings writes.
- Themes synced from the server with no code no longer crash on a null cast.
- Opening a theme no longer applies it. The preview renders from the theme's
  own colours without touching the app's, so backing out leaves the current
  theme alone.
- The whole theme preview follows the previewed theme: cards, charts, grade
  colours, lesson rows, the quick view card and the nav bar, rather than a
  mix of the previewed and the active theme.
- The app icon picker works again. It never did on a debug build, and the
  alias names it used were wrong on any build whose application id has a
  suffix.
- Changing the app icon no longer closes the app, and the launcher is no
  longer briefly left without an entry.
- Notification taps could open nothing after changing the app icon, because
  the pending intent still pointed at the retired launcher alias.
- The app icon list scrolls on its own and keeps the buttons above the
  bottom safe area, instead of the page scrolling and cutting off the end.
- Hot restarting on the theme screen threw a type error instead of falling
  back to the theme list.
- The reauth prompt stayed on top of the login page, the sheet was the wrong
  height, and nothing indicated progress while the token was exchanged.

### Changed

- Screen titles next to the back button use one style throughout.
- The selected theme, app theme and title font are marked with the check
  used in the design rather than a Material checkbox.
- Removed the duplicate Creative Cloud entry from the app icon list.
