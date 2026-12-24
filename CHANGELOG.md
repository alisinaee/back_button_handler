# Changelog

## 0.1.0

First release.

- `BackButtonHandler` gives Android back, the iOS edge swipe and the browser back button one behavior, with any router.
- `BackScope` runs your code instead of going back, and `BackScope.blocked` makes back do nothing.
- `AtRoot` chooses what back does on the first page: `exit`, `ignore` or `doubleBackToExit`.
- `BackButtonHandler.back` for your own back arrow.
- `BackButtonHandler.initialize` handles browser back, with `#` addresses or path addresses.
