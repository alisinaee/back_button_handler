import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../routers/auto_route_app.dart';
import '../routers/beamer_app.dart';
import '../routers/getx_app.dart';
import '../routers/go_router_app.dart';
import '../routers/navigator_app.dart';
import 'open_router_stub.dart' if (dart.library.js_interop) 'open_router_web.dart';

/// The demo in every supported router.
const apps = <String, Widget>{
  'go_router': GoRouterApp(),
  'navigator': NavigatorApp(),
  'auto_route': AutoRouteApp(),
  'beamer': BeamerApp(),
  'getx': GetXApp(),
};

const _names = {
  'go_router': 'go_router',
  'navigator': 'Navigator',
  'auto_route': 'auto_route',
  'beamer': 'Beamer',
  'getx': 'GetX',
};

/// The running router. On web, `?router=beamer` in the address chooses it.
final currentRouter = ValueNotifier<String>(_initialRouter());

String _initialRouter() {
  final name = Uri.base.queryParameters['router'] ??
      const String.fromEnvironment('ROUTER', defaultValue: 'go_router');
  return apps.containsKey(name) ? name : 'go_router';
}

class RouterChoice extends StatelessWidget {
  const RouterChoice({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final MapEntry(key: router, value: name) in _names.entries)
          ChoiceChip(
            label: Text(name),
            selected: router == currentRouter.value,
            showCheckmark: false,
            onSelected: (_) {
              if (router == currentRouter.value) return;
              // A page has one address, so on web each router starts fresh.
              kIsWeb ? openRouter(router) : currentRouter.value = router;
            },
          ),
      ],
    );
  }
}
