import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/material.dart';

import 'routers/auto_route_app.dart';
import 'routers/beamer_app.dart';
import 'routers/getx_app.dart';
import 'routers/go_router_app.dart';
import 'routers/navigator_app.dart';

/// The demo in every supported router.
const apps = <String, Widget>{
  'go_router': GoRouterApp(),
  'navigator': NavigatorApp(),
  'auto_route': AutoRouteApp(),
  'beamer': BeamerApp(),
  'getx': GetXApp(),
};

/// Choose the router with `--dart-define=ROUTER=beamer`, or `?router=beamer` on
/// web.
final router = Uri.base.queryParameters['router'] ??
    const String.fromEnvironment('ROUTER', defaultValue: 'go_router');

/// Addresses without a `#`: `--dart-define=PATH_URLS=true`.
const pathUrls = bool.fromEnvironment('PATH_URLS');

void main() {
  BackButtonHandler.initialize(urlStrategy: pathUrls ? PathUrlStrategy() : null);
  runApp(apps[router] ?? const GoRouterApp());
}
