import 'dart:async';

import 'package:back_button_handler/back_button_handler.dart';
import 'package:back_button_handler_example/app/router_choice.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The same scenarios in every router, on every platform. The results must be
/// the same: that is what the package promises.
void main() {
  late int exits;

  setUp(() {
    exits = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
  });

  final platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.macOS,
  });

  for (final MapEntry(key: name, value: app) in apps.entries) {
    group(name, () {
      Future<void> tap(WidgetTester tester, String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      Future<void> back(WidgetTester tester) async {
        unawaited(BackButtonHandler.back());
        await tester.pumpAndSettle();
      }

      void isOn(String title) => expect(find.text(title), findsWidgets, reason: 'page $title');

      Future<void> start(WidgetTester tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        isOn('Book list');
      }

      testWidgets('goes back page by page, then exits on the second back', (tester) async {
        await start(tester);
        await tap(tester, 'Trip to Lisbon');
        await tap(tester, 'Edit');
        isOn('Pin this note');
        await back(tester);
        isOn('Edit');
        await back(tester);
        isOn('Book list');
        expect(exits, 0);

        final canLeave = defaultTargetPlatform == TargetPlatform.android;
        unawaited(BackButtonHandler.back());
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Press back again to exit'), canLeave ? findsOneWidget : findsNothing);
        expect(exits, 0);
        unawaited(BackButtonHandler.back());
        await tester.pump();
        expect(exits, canLeave ? 1 : 0);
        await tester.pumpAndSettle();
      }, variant: platforms);

      testWidgets('a sheet closes first', (tester) async {
        await start(tester);
        await tap(tester, 'Trip to Lisbon');
        await tester.tap(find.byTooltip('Share'));
        await tester.pumpAndSettle();
        isOn('Copy link');
        await back(tester);
        expect(find.text('Copy link'), findsNothing);
        isOn('Edit');
      }, variant: platforms);

      testWidgets('a changed note asks first', (tester) async {
        await start(tester);
        await tap(tester, 'Trip to Lisbon');
        await tap(tester, 'Edit');
        await tester.enterText(find.byType(TextField), 'New text');
        await tester.pumpAndSettle();
        await back(tester);
        isOn('Discard changes?');
        await tap(tester, 'Keep editing');
        isOn('Pin this note');
        await back(tester);
        await tap(tester, 'Discard');
        isOn('Edit');
        expect(find.text('Pin this note'), findsNothing);
      }, variant: platforms);

      testWidgets('a running backup blocks back, then the tab follows', (tester) async {
        await start(tester);
        await tap(tester, 'Settings');
        await tap(tester, 'Back up notes');
        await tester.tap(find.text('Start backup'));
        await tester.pump();
        for (var i = 0; i < 3; i++) {
          unawaited(BackButtonHandler.back());
          await tester.pump(const Duration(milliseconds: 500));
        }
        isOn('Saving your notes. Back does nothing now.');
        await tester.pumpAndSettle();
        isOn('Backup done. Back works again.');
        await back(tester);
        isOn('Back up notes');
        await back(tester);
        isOn('Book list');
        expect(exits, 0);
      }, variant: platforms);

      testWidgets('an open search closes first', (tester) async {
        await start(tester);
        await tester.tap(find.byTooltip('Search'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'trip');
        await tester.pumpAndSettle();
        expect(find.text('Book list'), findsNothing);
        await back(tester);
        isOn('Book list');
        expect(exits, 0);
      }, variant: platforms);
    });
  }

  testWidgets('a backup takes its time when animations are off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(apps['go_router']!);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back up notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start backup'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Saving your notes. Back does nothing now.'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Backup done. Back works again.'), findsOneWidget);
  });

  testWidgets('the wide layout explains the last back', (tester) async {
    tester.view
      ..physicalSize = const Size(1280, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(apps['go_router']!);
    await tester.pumpAndSettle();
    expect(find.text('There is a page behind'), findsOneWidget);
    await tester.tap(find.text('Trip to Lisbon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Do the same from code'));
    await tester.pumpAndSettle();
    expect(find.text('Went to the page behind'), findsOneWidget);
  });
}
