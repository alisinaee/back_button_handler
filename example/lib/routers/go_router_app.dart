import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/notes.dart';
import '../app/pages.dart';
import '../app/shell.dart';

void _open(BuildContext context, String path) => context.go(path);

// Not state.uri: that is the address of the top page, also for the pages behind.
Widget _page(BuildContext _, GoRouterState state) => pageFor(state.matchedLocation, _open);

/// The demo with go_router.
class GoRouterApp extends StatefulWidget {
  const GoRouterApp({super.key});

  @override
  State<GoRouterApp> createState() => _GoRouterAppState();
}

class _GoRouterAppState extends State<GoRouterApp> {
  final _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: _page,
        routes: [
          for (final note in Note.values)
            GoRoute(
              path: note.name,
              builder: _page,
              routes: [GoRoute(path: 'edit', builder: _page)],
            ),
          GoRoute(path: 'backup', builder: _page),
        ],
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'go_router',
      theme: demoTheme(Brightness.light),
      darkTheme: demoTheme(Brightness.dark),
      routerConfig: _router,
      builder: withBackButtonHandler,
    );
  }
}
