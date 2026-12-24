<h1 align="center">back_button_handler</h1>

<p align="center">
  <b>One back behavior for Android, iOS and web.</b><br>
  Android back, the iOS edge swipe, the browser back button and your own back arrow all do the same thing, with any router.
</p>

<p align="center">
  <a href="https://pub.dev/packages/back_button_handler"><img src="https://img.shields.io/pub/v/back_button_handler?label=pub&color=0F766E" alt="pub version"></a>
  <a href="https://pub.dev/packages/back_button_handler/score"><img src="https://img.shields.io/pub/points/back_button_handler" alt="pub points"></a>
  <a href="https://github.com/alisinaee/back_button_handler/actions/workflows/ci.yml"><img src="https://github.com/alisinaee/back_button_handler/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/alisinaee/back_button_handler/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT license"></a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/alisinaee/back_button_handler/main/screenshots/home.png" alt="The demo's home page" width="220">
  &nbsp;
  <img src="https://raw.githubusercontent.com/alisinaee/back_button_handler/main/screenshots/confirm.png" alt="Back on a changed form asks: Discard changes?" width="220">
  &nbsp;
  <img src="https://raw.githubusercontent.com/alisinaee/back_button_handler/main/screenshots/exit.png" alt="Back on the first page says: Press back again to exit" width="220">
</p>

<p align="center">
  <b><a href="https://alisinaee.github.io/back_button_handler/">Try the live demo</a></b> and press your browser's back button.
</p>

## Why

`PopScope` alone does not give you the same back everywhere:

| Back from | `PopScope(canPop: false)` alone | With this package |
| --- | --- | --- |
| Android button or gesture | Your callback runs | Your callback runs |
| iOS edge swipe | The swipe is off, **nothing runs** | Your callback runs |
| Browser back, with a router | **Not asked**, an old address is restored | Your callback runs |
| Your own back arrow | Whatever you wrote for it | Your callback runs |

## Features

- **One rule** for every kind of back, on every platform.
- **Any router**: go_router, auto_route, Beamer, GetX and plain Navigator are tested. There is no adapter to add.
- **Ask before leaving** a page, or **block** back, with one widget.
- **First page**: exit, stay, or "press back again to exit".
- **Web**: refresh, deep links and typed addresses keep working, with or without `#`.
- **Right-to-left** layouts swipe from the right edge.
- No dependencies other than Flutter.

## Quick start

```bash
flutter pub add back_button_handler
```

```dart
import 'package:back_button_handler/back_button_handler.dart';

void main() {
  BackButtonHandler.initialize(); // Browser back. Does nothing outside web.
  runApp(
    MaterialApp.router(
      routerConfig: router,
      builder: (context, child) => BackButtonHandler(child: child!),
    ),
  );
}
```

That is all for normal pages. It is the same for `MaterialApp`, `CupertinoApp` and `GetMaterialApp`.

## The rule

The first line that fits decides:

1. A dialog or bottom sheet is open: close it.
2. The page has a `BackScope`: do what it says.
3. There is a page behind this one: go back to it.
4. This is the first page: do what `atRoot` says.

## One page

Ask before the user loses changes:

```dart
BackScope(
  enabled: hasChanges,
  onBack: (context) async {
    if (await confirmDiscard(context) && context.mounted) {
      Navigator.of(context).pop();
    }
  },
  child: formPage,
)
```

Make back do nothing, for example during a payment:

```dart
BackScope.blocked(enabled: isPaying, child: paymentPage)
```

`onBack` never runs twice at the same time. `Navigator.pop` in your code always pops: a scope only controls back from the user.

## Your own back arrow

```dart
IconButton(
  icon: const BackButtonIcon(),
  onPressed: BackButtonHandler.back,
)
```

Now the arrow and the system back can never differ.

## The first page

```dart
BackButtonHandler(
  atRoot: AtRoot.doubleBackToExit,
  onFirstBackAtRoot: (context) => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Press back again to exit')),
  ),
  child: child!,
)
```

| `atRoot` | Android | Web | iOS |
| --- | --- | --- | --- |
| `exit` (default) | Closes the app | Leaves the site | Stays |
| `doubleBackToExit` | Closes on the second back | Leaves on the second back | Stays |
| `ignore` | Stays | Stays | Stays |

iOS apps must not close themselves. Use `onExit` to do something else instead of leaving, on every platform, such as telling the native app that shows your web page to close it.

## Web

- Call `BackButtonHandler.initialize()` **instead of** `usePathUrlStrategy()`. For addresses without `#`:

  ```dart
  BackButtonHandler.initialize(urlStrategy: PathUrlStrategy());
  ```

  On web, `PathUrlStrategy()` is not constant, so write it without `const`.
- The address always shows the current page, but the browser keeps only two entries for your app. So the browser's **forward button and its history list do not show your pages**. If you need those, do not call `initialize()`: the browser and your router then decide what browser back does, and the rest of the package still works.
- A browser may skip your app on back when the user has not clicked or typed anything yet. No site can change that.

More in [How it works](https://github.com/alisinaee/back_button_handler/blob/main/doc/how-it-works.md).

## Routers

| Router | Setup | Good to know |
| --- | --- | --- |
| go_router | None | |
| Navigator | None | |
| auto_route | None | For pages behind a deep link on web: `config(includePrefixMatches: true)` |
| Beamer | None | |
| GetX | None | Tested with `GetMaterialApp`. A deep link opens as the first page |

The [example](https://github.com/alisinaee/back_button_handler/tree/main/example) has the same app in all five.

## What is tested

The same scenarios run in all five routers, and the results must match:

- Widget tests with Android and iOS behavior.
- Chromium, Firefox and WebKit (the engine of Safari), with real addresses, refresh and deep links.
- The real back button on an Android emulator, and the example on an iOS simulator.

Not tested yet: Safari on a real iPhone. On desktop, your own back arrow follows the rule; there is no system back.

## Contributing and license

Issues and pull requests are welcome: see [CONTRIBUTING.md](https://github.com/alisinaee/back_button_handler/blob/main/CONTRIBUTING.md). MIT license.
