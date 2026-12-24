# Changelog

## 0.2.0

**Added**

- Desktop back: the back button of the mouse, `⌘[` on macOS, and `Alt+Left` on Windows and Linux. Turn it off with `desktopBack: false`.
- A new demo and example: a notes app that shows which rule decided each back.
- Recipes for tabs, search, forms and blocked pages, and a way to test back in widget tests.

**Changed**

- Back on the first page no longer closes a desktop app. Use `onExit` for your own action.
- `onFirstBackAtRoot` is not called where back cannot leave the app: on iOS and desktop without `onExit`.

**Fixed**

- The go_router example rebuilt the page behind with the wrong path.

## 0.1.0

First release.

- `BackButtonHandler` gives Android back, the iOS edge swipe and the browser back button one behavior, with any router.
- `BackScope` runs your code instead of going back, and `BackScope.blocked` makes back do nothing.
- `AtRoot` chooses what back does on the first page: `exit`, `ignore` or `doubleBackToExit`.
- `BackButtonHandler.back` for your own back arrow.
- `BackButtonHandler.initialize` handles browser back, with `#` addresses or path addresses.
