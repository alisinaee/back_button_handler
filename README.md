<h1 align="center">back_button_handler</h1>

<p align="center">
  <b>One back behavior for your whole Flutter app.</b><br>
  Android back, the iOS edge swipe, the browser back button and desktop back all do the same thing, with any router.
</p>

<p align="center">
  <a href="https://pub.dev/packages/back_button_handler"><img src="https://img.shields.io/pub/v/back_button_handler?label=pub&color=0F766E" alt="pub version"></a>
  <a href="https://pub.dev/packages/back_button_handler/score"><img src="https://img.shields.io/pub/points/back_button_handler" alt="pub points"></a>
  <a href="https://pub.dev/packages/back_button_handler/score"><img src="https://img.shields.io/pub/likes/back_button_handler" alt="pub likes"></a>
  <a href="https://github.com/alisinaee/back_button_handler/actions/workflows/ci.yml"><img src="https://github.com/alisinaee/back_button_handler/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/platforms-android%20%7C%20ios%20%7C%20web%20%7C%20macos%20%7C%20windows%20%7C%20linux-blue" alt="platforms">
  <a href="https://github.com/alisinaee/back_button_handler/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT license"></a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/alisinaee/back_button_handler/main/screenshots/demo.gif" alt="The browser back button closes a sheet, asks before it discards changes, goes to the page behind, and asks for a second back on the first page" width="800">
</p>

<p align="center">
  <b><a href="https://alisinaee.github.io/back_button_handler/">Try the live demo</a></b>
  &nbsp;&middot;&nbsp;
  <b><a href="https://github.com/alisinaee/back_button_handler/blob/main/example/example.md">Copy a recipe</a></b>
  &nbsp;&middot;&nbsp;
  <b><a href="https://github.com/alisinaee/back_button_handler/blob/main/doc/how-it-works.md">How it works</a></b>
</p>

## Why

`PopScope` works well on Android. In other places it leaves gaps:

| The user goes back with | `PopScope(canPop: false)` alone | With this package |
| --- | --- | --- |
| Android button or gesture | Your callback runs | Your callback runs |
| iOS edge swipe | Nothing happens | Your callback runs |
| Browser back, in an app with a router | Your callback is skipped, and an older address opens | Your callback runs |
| Mouse back button or back keys on desktop | Nothing happens | Your callback runs |

## Contents

- [Quick start](#quick-start)
- [The four rules](#the-four-rules)
- [Recipes](#recipes)
- [The first page](#the-first-page)
- [Routers](#routers)
- [Platforms](#platforms)
- [Web](#web)
- [Test your back behavior](#test-your-back-behavior)
- [Troubleshooting](#troubleshooting)
- [What is tested](#what-is-tested)
- [Read more](#read-more)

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

## The four rules

The first one that fits decides:

1. **Something is open**, such as a dialog or a bottom sheet: close it.
2. **The page has a `BackScope`**: do what it says.
3. **There is a page behind**: go to it.
4. **This is the first page**: do what `atRoot` says.

## Recipes

### Ask before losing changes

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

`onBack` never runs twice at the same time, so a quick second back cannot open two dialogs.

### Block back while something runs

```dart
BackScope.blocked(enabled: isPaying, child: paymentPage)
```

### Return to the first tab, then exit

With go_router's `StatefulShellRoute`. Pages inside a tab close first.

```dart
StatefulShellRoute.indexedStack(
  builder: (context, state, shell) => BackScope(
    enabled: shell.currentIndex != 0,
    onBack: (_) => shell.goBranch(0),
    child: ScaffoldWithTabs(shell: shell),
  ),
  branches: branches,
)
```

### Close a search or a selection

```dart
BackScope(
  enabled: isSearching,
  onBack: (_) => setState(() => isSearching = false),
  child: listPage,
)
```

### Use your own back arrow

```dart
IconButton(
  icon: const BackButtonIcon(),
  onPressed: BackButtonHandler.back,
)
```

The arrow and system back can then never differ.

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

| `atRoot` | Android | Web | iOS and desktop |
| --- | --- | --- | --- |
| `exit` (default) | Closes the app | Leaves the site | Stays |
| `doubleBackToExit` | Closes on the second back | Leaves on the second back | Stays, without the message |
| `ignore` | Stays | Stays | Stays |

`onExit` replaces leaving, on every platform. Use it when a native app shows your web page and must close it, for example.

## Routers

All of these work, with nothing to add for the router itself:

| Router | Works | After opening a link to an inner page on web |
| --- | :---: | --- |
| go_router | ✅ | Back goes through the parent pages |
| Navigator with named routes | ✅ | Back goes through the parent pages |
| auto_route | ✅ | The same, with `router.config(includePrefixMatches: true)` |
| Beamer | ✅ | Back goes through the parent pages |
| GetX, with `GetMaterialApp` | ✅ | The linked page is the first page, so `atRoot` decides |

The [example](https://github.com/alisinaee/back_button_handler/tree/main/example) is the same app in all five. Another router works too if it handles Android back, because every back takes that path.

## Platforms

| Platform | What counts as back |
| --- | --- |
| Android | The back button and the back gesture |
| iOS | The edge swipe, from the right edge in right-to-left layouts |
| Web | The back button, keys and gestures of the browser |
| macOS | The mouse back button and `⌘[` |
| Windows and Linux | The mouse back button and `Alt+Left` |
| All | `BackButtonHandler.back()` |

Turn the desktop ones off with `BackButtonHandler(desktopBack: false)`.

## Web

Refresh, deep links and typed addresses keep working. For addresses without `#`, use this **instead of** `usePathUrlStrategy()`:

```dart
BackButtonHandler.initialize(urlStrategy: PathUrlStrategy());
```

Two things to know before you choose it:

- The address always shows the current page, but the browser keeps only two entries for your app. So the **forward button and the history list do not show your pages**. If you need those, do not call `initialize()`. The rest of the package still works.
- A browser may skip your app on back until the user has clicked or typed something. No site can change that.

## Test your back behavior

`BackButtonHandler.back()` is a real system back, so a widget test can use it:

```dart
testWidgets('asks before losing changes', (tester) async {
  await tester.pumpWidget(const MyApp());
  // Open the form and change something, then:
  await BackButtonHandler.back();
  await tester.pumpAndSettle();
  expect(find.text('Discard changes?'), findsOneWidget);
});
```

## Troubleshooting

| Problem | Reason |
| --- | --- |
| Browser back ignores `BackScope` | `BackButtonHandler.initialize()` is missing, or runs after `runApp` |
| An error says the URL strategy is already set | Remove `usePathUrlStrategy()` or `setUrlStrategy()`, and pass the strategy to `initialize` |
| `onBack` does not run after `Navigator.pop` | Correct: a scope controls back from the user, not from your code |
| `PathUrlStrategy()` is not constant on web | Write it without `const` |
| The app does not close on iOS or desktop | Correct: apps there do not close on back. Use `onExit` for your own action |

## What is tested

The same scenarios run in all five routers, and the results must match:

- **Android**: the real back button, on an emulator.
- **iOS**: the edge swipe, on a simulator.
- **Web**: Chromium, Firefox and WebKit, the engine of Safari.
- **Desktop**: widget tests with simulated keys and mouse buttons.
- The oldest supported Flutter (3.27) and the newest.

Safari on a real iPhone is tested by hand.

## Read more

- [Article: back is four different things in Flutter](https://dev.to/alisinaee/back-is-four-different-things-in-flutter-52o4)
- [LinkedIn post with pictures](https://www.linkedin.com/posts/alisinaee_flutter-dart-opensource-activity-7544656217629945856-6EHa), in Persian and English

## Contributing and license

Issues and pull requests are welcome: see [CONTRIBUTING.md](https://github.com/alisinaee/back_button_handler/blob/main/CONTRIBUTING.md). MIT license.
