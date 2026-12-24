import 'dart:io';

import 'package:back_button_handler_example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// The iOS edge swipe on a simulator.
///
/// Writes `back_test_result.txt` to the app's temporary folder at the end:
/// `passed`, or what failed. `e2e/ios.sh` waits for that file.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // The simulator turns accessibility on shortly after the start. In the middle
  // of a test, that would count as a semantics handle the test did not dispose.
  binding.platformDispatcher.onSemanticsEnabledChanged = null;
  var finished = 0;
  tearDownAll(() {
    final failures = binding.failureMethodsDetails.map((f) => '${f.methodName}: ${f.details}');
    final result = failures.isEmpty && finished == apps.length
        ? 'passed $finished of ${apps.length}'
        : 'FAILED, finished $finished of ${apps.length}\n${failures.join('\n')}';
    final file = File('${Directory.systemTemp.path}/back_test_result.txt');
    File('${file.path}.part')
      ..writeAsStringSync(result, flush: true)
      ..renameSync(file.path);
  });

  for (final MapEntry(key: name, value: app) in apps.entries) {
    testWidgets('$name: the edge swipe follows the rule', (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      final width = tester.getSize(find.byType(app.runtimeType)).width;

      Future<void> tap(String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      Future<void> swipe() async {
        await tester.timedDragFrom(
          const Offset(5, 400),
          Offset(width * 0.8, 0),
          const Duration(milliseconds: 300),
        );
        await tester.pumpAndSettle();
      }

      await tap('Details');
      await tap('Edit form');
      await tap('I changed something');
      await swipe();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tap('Discard');
      expect(find.text('Edit form'), findsOneWidget);

      await swipe();
      expect(find.text('Blocked'), findsOneWidget);

      await tap('Blocked');
      await swipe();
      expect(find.text('Work is done'), findsOneWidget);
      finished++;
    });
  }
}
