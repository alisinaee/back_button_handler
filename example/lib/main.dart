import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/material.dart';

import 'app/router_choice.dart';

/// Addresses without a `#`: `--dart-define=PATH_URLS=true`.
const pathUrls = bool.fromEnvironment('PATH_URLS');

void main() {
  BackButtonHandler.initialize(urlStrategy: pathUrls ? PathUrlStrategy() : null);
  runApp(
    ValueListenableBuilder(
      valueListenable: currentRouter,
      builder: (_, router, __) => KeyedSubtree(key: ValueKey(router), child: apps[router]!),
    ),
  );
}
