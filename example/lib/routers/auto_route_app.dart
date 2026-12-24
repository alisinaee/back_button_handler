import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../pages.dart';

void _open(BuildContext context, String path) => context.router.pushPath(path);

// Written by hand to keep code generation out of the example.
PageInfo _info(String name, String path) => PageInfo(name, builder: (_) => pageFor(path, _open));

class _AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
        AutoRoute(path: '/', page: _info('HomeRoute', '/'), initial: true),
        AutoRoute(path: '/details', page: _info('DetailsRoute', '/details')),
        AutoRoute(path: '/details/form', page: _info('FormRoute', '/details/form')),
        AutoRoute(path: '/blocked', page: _info('BlockedRoute', '/blocked')),
      ];
}

/// The demo with auto_route.
class AutoRouteApp extends StatefulWidget {
  const AutoRouteApp({super.key});

  @override
  State<AutoRouteApp> createState() => _AutoRouteAppState();
}

class _AutoRouteAppState extends State<AutoRouteApp> {
  final _router = _AppRouter();
  // A deep link then has its parent pages behind it, also on web.
  late final _config = _router.config(includePrefixMatches: true);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'auto_route',
      theme: demoTheme(Brightness.light),
      darkTheme: demoTheme(Brightness.dark),
      routerConfig: _config,
      builder: withBackButtonHandler,
    );
  }
}
