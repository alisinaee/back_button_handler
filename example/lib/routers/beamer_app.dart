import 'package:beamer/beamer.dart';
import 'package:flutter/material.dart';

import '../app/notes.dart';
import '../app/pages.dart';
import '../app/shell.dart';

void _open(BuildContext context, String path) => context.beamToNamed(path);

BeamPage _page(String path) =>
    BeamPage(key: ValueKey(path), title: path, child: pageFor(path, _open));

/// The demo with Beamer.
class BeamerApp extends StatefulWidget {
  const BeamerApp({super.key});

  @override
  State<BeamerApp> createState() => _BeamerAppState();
}

class _BeamerAppState extends State<BeamerApp> {
  final _delegate = BeamerDelegate(
    locationBuilder: RoutesLocationBuilder(
      routes: {
        '/': (_, __, ___) => _page('/'),
        for (final note in Note.values) ...{
          note.path: (_, __, ___) => _page(note.path),
          note.editPath: (_, __, ___) => _page(note.editPath),
        },
        '/backup': (_, __, ___) => _page('/backup'),
      },
    ).call,
  );

  @override
  void dispose() {
    _delegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Beamer',
      theme: demoTheme(Brightness.light),
      darkTheme: demoTheme(Brightness.dark),
      routerDelegate: _delegate,
      routeInformationParser: BeamerParser(),
      builder: withBackButtonHandler,
    );
  }
}
