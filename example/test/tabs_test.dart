import 'dart:async';

import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Tabs that each keep their own pages, with go_router's StatefulShellRoute.
void main() {
  late GoRouter router;

  Widget app() {
    router = GoRouter(
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => BackScope(
            enabled: shell.currentIndex != 0,
            onBack: (_) => shell.goBranch(0),
            child: shell,
          ),
          branches: [
            StatefulShellBranch(
              routes: [GoRoute(path: '/', builder: (_, __) => const Scaffold(body: Text('Home')))],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, __) => const Scaffold(body: Text('Profile')),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (_, __) => const Scaffold(body: Text('Edit')),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    return MaterialApp.router(
      routerConfig: router,
      builder: (_, child) => BackButtonHandler(atRoot: AtRoot.ignore, child: child!),
    );
  }

  Future<void> follow(WidgetTester tester, Future<void> Function() back) async {
    await tester.pumpWidget(app());
    router.go('/profile/edit');
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    await back();
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget, reason: 'first the page in the tab');
    await back();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget, reason: 'then the first tab');
    await back();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  }

  testWidgets('back leaves the page, then the tab', (tester) async {
    await follow(tester, () async => unawaited(BackButtonHandler.back()));
  }, variant: TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS}));

  testWidgets('the edge swipe does the same', (tester) async {
    await follow(
      tester,
      () => tester.timedDragFrom(
        const Offset(5, 300),
        const Offset(600, 0),
        const Duration(milliseconds: 300),
      ),
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
