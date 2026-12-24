import 'dart:async';

import 'package:back_button_handler/back_button_handler.dart';
import 'package:back_button_handler_example/main.dart';
import 'package:flutter/foundation.dart';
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

  final platforms = TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS});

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

      testWidgets('goes back page by page, then exits on the second back', (tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        await tap(tester, 'Details');
        await tap(tester, 'Edit form');
        isOn('Form');
        await back(tester);
        isOn('Edit form');
        await back(tester);
        isOn('Home');
        expect(exits, 0);

        unawaited(BackButtonHandler.back());
        await tester.pump(const Duration(milliseconds: 100));
        isOn('Press back again to exit');
        expect(exits, 0);
        unawaited(BackButtonHandler.back());
        await tester.pump();
        expect(exits, defaultTargetPlatform == TargetPlatform.iOS ? 0 : 1);
        await tester.pumpAndSettle();
      }, variant: platforms);

      testWidgets('a dialog closes first', (tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        await tap(tester, 'Details');
        await tap(tester, 'Open dialog');
        isOn('A dialog');
        await back(tester);
        expect(find.text('A dialog'), findsNothing);
        isOn('Edit form');
      }, variant: platforms);

      testWidgets('a changed form asks first', (tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        await tap(tester, 'Details');
        await tap(tester, 'Edit form');
        await tap(tester, 'I changed something');
        await back(tester);
        isOn('Discard changes?');
        await tap(tester, 'Keep editing');
        isOn('Form');
        await back(tester);
        await tap(tester, 'Discard');
        isOn('Edit form');
        expect(find.text('I changed something'), findsNothing);
      }, variant: platforms);

      testWidgets('a blocked page stays until it is done', (tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        await tap(tester, 'Blocked');
        await back(tester);
        await back(tester);
        isOn('Work is done');
        await tap(tester, 'Work is done');
        await back(tester);
        isOn('Home');
        expect(exits, 0);
      }, variant: platforms);
    });
  }
}
