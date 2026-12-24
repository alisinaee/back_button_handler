// package:flutter/material.dart is deprecated in new Flutter versions, but
// Flutter 3.27 has no replacement.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final navigator = GlobalKey<NavigatorState>();
late List<MethodCall> platformCalls;

int get exits => platformCalls.where((c) => c.method == 'SystemNavigator.pop').length;
bool? get flutterHandlesBack => platformCalls
    .lastWhere(
      (c) => c.method == 'SystemNavigator.setFrameworkHandlesBack',
      orElse: () => const MethodCall(''),
    )
    .arguments as bool?;

Widget app({
  AtRoot atRoot = AtRoot.exit,
  ValueChanged<BuildContext>? onFirstBackAtRoot,
  VoidCallback? onExit,
  bool desktopBack = true,
  TextDirection direction = TextDirection.ltr,
  Widget home = const Scaffold(body: Text('home')),
}) =>
    MaterialApp(
      navigatorKey: navigator,
      home: home,
      builder: (context, child) => Directionality(
        textDirection: direction,
        child: BackButtonHandler(
          atRoot: atRoot,
          onFirstBackAtRoot: onFirstBackAtRoot,
          onExit: onExit,
          desktopBack: desktopBack,
          child: child!,
        ),
      ),
    );

Future<void> push(WidgetTester tester, Widget page) async {
  unawaited(navigator.currentState!.push<void>(MaterialPageRoute(builder: (_) => page)));
  await tester.pumpAndSettle();
}

Future<void> back(WidgetTester tester) async {
  unawaited(BackButtonHandler.back());
  await tester.pumpAndSettle();
}

Future<void> swipe(WidgetTester tester, {double from = 5, double by = 500}) async {
  await tester.dragFrom(Offset(from, 300), Offset(by, 0));
  await tester.pumpAndSettle();
}

const plain = Scaffold(body: Text('page'));

void main() {
  setUp(() {
    platformCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call);
        return null;
      },
    );
  });

  final everyPlatform = TargetPlatformVariant.all();
  const desktop = {TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux};
  // A browser can leave the site on every platform.
  final canLeave = TargetPlatformVariant.all(
    excluding: kIsWeb ? {} : {TargetPlatform.iOS, ...desktop},
  );
  final cannotLeave = TargetPlatformVariant({TargetPlatform.iOS, ...desktop});
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  group('the rule', () {
    testWidgets('a normal page pops', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, plain);
      await back(tester);
      expect(find.text('home'), findsOneWidget);
      expect(exits, 0);
    }, variant: everyPlatform);

    testWidgets('onBack runs instead of a pop', (tester) async {
      var calls = 0;
      await tester.pumpWidget(app());
      await push(tester, BackScope(onBack: (_) => calls++, child: plain));
      await back(tester);
      expect(calls, 1);
      expect(find.text('page'), findsOneWidget);
    }, variant: everyPlatform);

    testWidgets('a blocked page stays', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, const BackScope.blocked(child: plain));
      await back(tester);
      expect(find.text('page'), findsOneWidget);
      expect(exits, 0);
    }, variant: everyPlatform);

    testWidgets('an open dialog closes first', (tester) async {
      var calls = 0;
      await tester.pumpWidget(app());
      await push(tester, BackScope(onBack: (_) => calls++, child: plain));
      unawaited(
        showDialog<void>(
          context: navigator.currentContext!,
          builder: (_) => const AlertDialog(title: Text('dialog')),
        ),
      );
      await tester.pumpAndSettle();
      await back(tester);
      expect(find.text('dialog'), findsNothing);
      expect(calls, 0);
      await back(tester);
      expect(calls, 1);
    }, variant: everyPlatform);
  });

  group('BackScope', () {
    testWidgets('onBack can leave the page', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, BackScope(onBack: (c) => Navigator.of(c).pop(), child: plain));
      await back(tester);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('a pop in code ignores the scope', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, const BackScope.blocked(child: plain));
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('disabled is a normal page', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, BackScope(enabled: false, onBack: (_) => fail('off'), child: plain));
      await back(tester);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('never runs onBack twice at the same time', (tester) async {
      var calls = 0;
      final asked = Completer<void>();
      await tester.pumpWidget(app());
      await push(
        tester,
        BackScope(
          onBack: (_) {
            calls++;
            return asked.future;
          },
          child: plain,
        ),
      );
      await back(tester);
      await back(tester);
      expect(calls, 1);
      asked.complete();
      await back(tester);
      expect(calls, 2);
    });

    testWidgets('works again after onBack throws', (tester) async {
      var calls = 0;
      await tester.pumpWidget(app());
      await push(
        tester,
        BackScope(
          onBack: (_) {
            if (calls++ == 0) throw StateError('first');
          },
          child: plain,
        ),
      );
      await back(tester);
      expect(tester.takeException(), isStateError);
      await back(tester);
      expect(calls, 2);
    });

    testWidgets('the innermost enabled scope wins', (tester) async {
      final calls = <String>[];
      Widget page({required bool inner}) => BackScope(
            onBack: (_) => calls.add('outer'),
            child: BackScope(enabled: inner, onBack: (_) => calls.add('inner'), child: plain),
          );
      await tester.pumpWidget(app(home: page(inner: true)));
      await back(tester);
      await tester.pumpWidget(app(home: page(inner: false)));
      await back(tester);
      expect(calls, ['inner', 'outer']);
    });

    testWidgets('a scope that goes away stops acting', (tester) async {
      var calls = 0;
      Widget page({required bool inner}) => BackScope(
            onBack: (_) => calls++,
            child: inner ? const BackScope.blocked(child: plain) : plain,
          );
      await tester.pumpWidget(app(home: page(inner: true)));
      await back(tester);
      expect(calls, 0);
      await tester.pumpWidget(app(home: page(inner: false)));
      await back(tester);
      expect(calls, 1);
    });
  });

  group('the first page', () {
    testWidgets('exit closes the app', (tester) async {
      await tester.pumpWidget(app());
      await back(tester);
      expect(exits, 1);
    }, variant: canLeave);

    testWidgets('an iOS or desktop app never closes itself', (tester) async {
      for (final atRoot in AtRoot.values) {
        await tester.pumpWidget(app(atRoot: atRoot));
        await back(tester);
        await back(tester);
      }
      expect(exits, 0);
    }, variant: cannotLeave, skip: kIsWeb);

    testWidgets('ignore stays', (tester) async {
      await tester.pumpWidget(app(atRoot: AtRoot.ignore));
      await back(tester);
      expect(exits, 0);
    }, variant: everyPlatform);

    testWidgets('double back tells the user, then exits', (tester) async {
      var told = 0;
      await tester.pumpWidget(
        app(
          atRoot: AtRoot.doubleBackToExit,
          onFirstBackAtRoot: (context) {
            told++;
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('again')));
          },
        ),
      );
      unawaited(BackButtonHandler.back());
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('again'), findsOneWidget);
      expect((told, exits), (1, 0));
      unawaited(BackButtonHandler.back());
      await tester.pump();
      expect((told, exits), (1, 1));
    }, variant: canLeave);

    testWidgets('opening a page between two backs starts again', (tester) async {
      await tester.pumpWidget(app(atRoot: AtRoot.doubleBackToExit));
      await back(tester);
      await push(tester, plain);
      await back(tester);
      await back(tester);
      expect(exits, 0);
    });

    testWidgets('onExit replaces leaving', (tester) async {
      var calls = 0;
      await tester.pumpWidget(app(onExit: () => calls++));
      await back(tester);
      expect((calls, exits), (1, 0));
    }, variant: everyPlatform);
  });

  group('desktop', () {
    Future<void> press(
        WidgetTester tester, LogicalKeyboardKey modifier, LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(modifier);
      await tester.pumpAndSettle();
    }

    Future<void> keys(WidgetTester tester) => defaultTargetPlatform == TargetPlatform.macOS
        ? press(tester, LogicalKeyboardKey.metaLeft, LogicalKeyboardKey.bracketLeft)
        : press(tester, LogicalKeyboardKey.altLeft, LogicalKeyboardKey.arrowLeft);

    Future<void> mouse(WidgetTester tester, {int buttons = kBackMouseButton}) async {
      await tester.tapAt(
        const Offset(400, 300),
        buttons: buttons,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
    }

    for (final (name, goBack) in [('the back keys', keys), ('the mouse back button', mouse)]) {
      testWidgets('$name follow the rule', (tester) async {
        var calls = 0;
        await tester.pumpWidget(app());
        await push(tester, plain);
        await push(
            tester, BackScope(onBack: (_) => calls++, child: const Scaffold(body: Text('form'))));
        unawaited(
          showDialog<void>(
            context: navigator.currentContext!,
            builder: (_) => const AlertDialog(title: Text('dialog')),
          ),
        );
        await tester.pumpAndSettle();

        await goBack(tester);
        expect(find.text('dialog'), findsNothing);
        expect(calls, 0);
        await goBack(tester);
        expect(calls, 1);
        navigator.currentState!.pop();
        await tester.pumpAndSettle();
        await goBack(tester);
        expect(find.text('home'), findsOneWidget);
        await goBack(tester);
        expect(exits, 0);
      }, variant: const TargetPlatformVariant(desktop));
    }

    testWidgets('work while typing', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, const Scaffold(body: TextField(autofocus: true)));
      await keys(tester);
      expect(find.text('home'), findsOneWidget);
    }, variant: const TargetPlatformVariant(desktop));

    testWidgets('other mouse buttons do nothing', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, plain);
      await mouse(tester, buttons: kPrimaryMouseButton);
      await mouse(tester, buttons: kForwardMouseButton);
      expect(find.text('page'), findsOneWidget);
    }, variant: const TargetPlatformVariant(desktop));

    testWidgets('can be turned off', (tester) async {
      await tester.pumpWidget(app(desktopBack: false));
      await push(tester, plain);
      await keys(tester);
      await mouse(tester);
      expect(find.text('page'), findsOneWidget);
    }, variant: const TargetPlatformVariant(desktop));

    testWidgets('onExit still runs', (tester) async {
      var left = 0;
      await tester.pumpWidget(app(onExit: () => left++));
      await mouse(tester);
      expect(left, 1);
    }, variant: const TargetPlatformVariant(desktop));
  }, skip: kIsWeb ? 'Browsers handle these themselves' : null);

  testWidgets('does not promise an exit that cannot happen', (tester) async {
    var told = 0;
    await tester.pumpWidget(
      app(atRoot: AtRoot.doubleBackToExit, onFirstBackAtRoot: (_) => told++),
    );
    await back(tester);
    expect(told, 0);
  }, variant: cannotLeave, skip: kIsWeb);

  group('Android is told who handles back', () {
    testWidgets('exit on the first page is left to Android', (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(flutterHandlesBack, isFalse);
      await push(tester, plain);
      expect(flutterHandlesBack, isTrue);
      await back(tester);
      expect(flutterHandlesBack, isFalse);
    });

    testWidgets('every other setting needs Flutter', (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(app(atRoot: AtRoot.ignore));
      await tester.pumpAndSettle();
      expect(flutterHandlesBack, isTrue);

      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(flutterHandlesBack, isFalse, reason: 'the setting changed');

      await tester.pumpWidget(app(onExit: () {}));
      await tester.pumpAndSettle();
      expect(flutterHandlesBack, isTrue);
    });
  }, skip: kIsWeb ? 'Only in native apps' : null);

  group('iOS swipe', () {
    testWidgets('runs onBack', (tester) async {
      var calls = 0;
      await tester.pumpWidget(app());
      await push(tester, BackScope(onBack: (_) => calls++, child: plain));
      await swipe(tester);
      expect(calls, 1);
      expect(find.text('page'), findsOneWidget);
    }, variant: ios);

    testWidgets('a normal page keeps the swipe of Flutter', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, BackScope(enabled: false, onBack: (_) => fail('off'), child: plain));
      await swipe(tester);
      expect(find.text('home'), findsOneWidget);
    }, variant: ios);

    testWidgets('must start at the edge, go far enough, and go forward', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, BackScope(onBack: (_) => fail('no back'), child: plain));
      await swipe(tester, from: 100);
      await tester.timedDragFrom(
        const Offset(5, 300),
        const Offset(200, 0),
        const Duration(seconds: 2),
      );
      await tester.pumpAndSettle();
      expect(find.text('page'), findsOneWidget);
    }, variant: ios);

    testWidgets('a short quick swipe is enough', (tester) async {
      var calls = 0;
      await tester.pumpWidget(app());
      await push(tester, BackScope(onBack: (_) => calls++, child: plain));
      await tester.flingFrom(const Offset(5, 300), const Offset(150, 0), 2000);
      await tester.pumpAndSettle();
      expect(calls, 1);
    }, variant: ios);

    testWidgets('starts at the right edge in right-to-left', (tester) async {
      var calls = 0;
      await tester.pumpWidget(app(direction: TextDirection.rtl));
      await push(tester, BackScope(onBack: (_) => calls++, child: plain));
      await swipe(tester);
      expect(calls, 0);
      await swipe(tester, from: 795, by: -500);
      expect(calls, 1);
    }, variant: ios);

    testWidgets('does nothing when blocked, turned off, or under a dialog', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, const BackScope.blocked(child: plain));
      await swipe(tester);
      expect(find.text('page'), findsOneWidget);

      await push(
        tester,
        BackScope(iosSwipe: false, onBack: (_) => fail('off'), child: const Text('second')),
      );
      await swipe(tester);

      await push(tester, BackScope(onBack: (_) => fail('covered'), child: const Text('third')));
      unawaited(
        showDialog<void>(
          context: navigator.currentContext!,
          builder: (_) => const AlertDialog(title: Text('dialog')),
        ),
      );
      await tester.pumpAndSettle();
      await swipe(tester);
      expect(find.text('dialog'), findsOneWidget);
    }, variant: ios);

    testWidgets('runs once for two scopes', (tester) async {
      final calls = <String>[];
      await tester.pumpWidget(app());
      await push(
        tester,
        BackScope(
          onBack: (_) => calls.add('outer'),
          child: BackScope(onBack: (_) => calls.add('inner'), child: plain),
        ),
      );
      await swipe(tester);
      expect(calls, ['inner']);
    }, variant: ios);

    testWidgets('exists only on iOS', (tester) async {
      await tester.pumpWidget(app());
      await push(tester, BackScope(onBack: (_) => fail('no swipe'), child: plain));
      await swipe(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }, skip: kIsWeb ? 'Only in native apps' : null);

  testWidgets('initialize does nothing outside web', (tester) async {
    BackButtonHandler.initialize();
    BackButtonHandler.initialize();
    await tester.pumpWidget(app());
    expect(find.text('home'), findsOneWidget);
  }, skip: kIsWeb);
}
