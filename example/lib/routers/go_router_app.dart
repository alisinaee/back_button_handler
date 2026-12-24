import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../pages.dart';

void _open(BuildContext context, String path) => context.go(path);

Widget _page(BuildContext _, GoRouterState state) => pageFor(state.uri.path, _open);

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
          GoRoute(
            path: 'details',
            builder: _page,
            routes: [GoRoute(path: 'form', builder: _page)],
          ),
          GoRoute(path: 'blocked', builder: _page),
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
