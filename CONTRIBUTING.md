# Contributing

Thanks for helping.

## Set up

```bash
fvm use            # or install the Flutter version in .fvmrc
flutter pub get
flutter analyze
flutter test
(cd example && flutter pub get && flutter test)
```

Browser tests:

```bash
(cd example && flutter build web)
cd e2e && npm install && npx playwright install chromium
node back.mjs
```

## Rules for every change

1. **The same result everywhere.** A change in behavior needs a scenario in `example/test/routers_test.dart`, and one in `e2e/back.mjs` when it touches the web.
2. **No code for a certain router** in `lib/`, and no new dependency.
3. **Never break the host app.** An error in `onBack` is reported, and back keeps working.
4. **Changelog in the same pull request**, under `## Unreleased`.
5. Every public symbol has a dartdoc comment.

## Release

Set `version:` in `pubspec.yaml`, date the changelog, and push a tag such as `v0.1.0`. The release workflow publishes it after the owner approves the run.
