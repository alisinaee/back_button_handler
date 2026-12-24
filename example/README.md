# Example

The same small app in five routers, with one back behavior.

```bash
flutter run                                   # go_router
flutter run --dart-define=ROUTER=beamer       # navigator, auto_route, beamer or getx
```

On web, add `?router=beamer` to the address instead.

- [`lib/pages.dart`](lib/pages.dart): the pages, with `BackScope`, and the `BackButtonHandler` around the app.
- [`lib/routers/`](lib/routers): the setup of each router.
