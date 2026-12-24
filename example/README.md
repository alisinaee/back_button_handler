# Example

A small notes app, the same in five routers. A panel shows which rule decided the last back.

```bash
flutter run                                   # go_router
flutter run --dart-define=ROUTER=beamer       # navigator, auto_route, beamer or getx
```

On a wide screen you can also change the router in the panel.

- [`example.md`](example.md): the shortest complete app, to copy.
- [`lib/app/pages.dart`](lib/app/pages.dart): the pages, with every kind of `BackScope`.
- [`lib/app/shell.dart`](lib/app/shell.dart): the `BackButtonHandler` around the app.
- [`lib/routers/`](lib/routers): the setup of each router.
- [`test/tabs_test.dart`](test/tabs_test.dart): tabs with their own pages.

The other files in `lib/app/` are only for the panel.
