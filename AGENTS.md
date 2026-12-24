# Notes for AI agents working on this repo

- Read `doc/how-it-works.md` first. All kinds of back go through `popRoute`; keep it that way.
- `lib/` has no code for a certain router and no dependency besides Flutter.
- Check work with `flutter analyze`, `flutter test`, and `flutter test` in `example/`. Web changes also need `e2e/back.mjs`.
- `lib/src/web/back_url_strategy.dart` has no browser code, so it is tested with a fake history in `test/support/`.
- Add a line under `## Unreleased` in `CHANGELOG.md`.
