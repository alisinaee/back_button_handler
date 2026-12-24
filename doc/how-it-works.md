# How it works

## One path for every back

Android tells Flutter about back with one message, `popRoute`. Every router and every `PopScope` already listens to it. The package turns the other kinds of back into the same message:

```text
Android back ──────────────────────┐
iOS edge swipe (when needed) ──────┤
Browser back ──────────────────────┼──> popRoute ──> router ──> BackScope / pop
Desktop mouse button and keys ─────┤                    │
BackButtonHandler.back() ──────────┘                    └─ nothing to do ──> atRoot
```

So there is no code for a certain router, and features such as `PopScope`, `BackButtonListener` and nested navigators keep working.

`BackButtonHandler` is asked last. A back reaches it only when the router had nothing to go back to, and then `atRoot` decides.

## Android

On the first page, Android closes the app without asking Flutter, unless Flutter says that it handles back. `BackButtonHandler` says so when `atRoot` or `onExit` needs it. With `AtRoot.exit` and no `onExit` it does not, so the predictive back animation to the home screen stays.

## iOS

Flutter turns its back swipe off on a page that cannot simply pop. `BackScope` adds a swipe for exactly that case, with the same start area and the same distance. All other pages keep Flutter's own animated swipe. The page does not follow the finger when `onBack` runs.

## Desktop

Desktop systems have no back message, so the package listens to the back button of the mouse and the usual back keys. It listens around the app, so a shortcut of your own page for the same key is used first.

## Web

Routers add a browser entry for each page. Browser back then loads an old address, and Flutter never asks the current page. The package sits between Flutter and the browser and keeps exactly two entries for the app:

```text
[site before] [base] [trap]
                       ^ the app is always here
```

1. The user presses back. The browser moves from the trap to the base.
2. The package moves forward to the trap, and waits until the browser is there.
3. It sends `popRoute`, like Android. The new address is written on the trap.

It moves forward instead of adding an entry, because Chrome skips entries that were added without a click.

| Case | What happens |
| --- | --- |
| Refresh | Both entries are still there and are used again |
| Typed `#/address`, or a link to one | The router opens it, and the extra entry is folded into the trap |
| Coming back after leaving the site | The trap is used again, or built again |
| Leaving in a new tab | There is nothing behind the app, so the browser stays |
| A very fast second back, before step 2 ends | The browser may leave the site |
