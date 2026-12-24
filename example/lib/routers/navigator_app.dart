import 'package:flutter/material.dart';

import '../app/pages.dart';
import '../app/shell.dart';

void _open(BuildContext context, String path) => Navigator.of(context).pushNamed(path);

/// The demo with Flutter's own Navigator.
class NavigatorApp extends StatelessWidget {
  const NavigatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Navigator',
      theme: demoTheme(Brightness.light),
      darkTheme: demoTheme(Brightness.dark),
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => pageFor(settings.name ?? '/', _open),
      ),
      builder: withBackButtonHandler,
    );
  }
}
