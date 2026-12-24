import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'system_back.dart';

/// Whether this is a desktop app. In a browser on a desktop, the browser
/// handles these keys and buttons itself.
bool get isDesktopApp =>
    !kIsWeb &&
    switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => true,
      _ => false,
    };

/// Turns the back button of a mouse and the back keys of the platform into a
/// back: Command+[ on macOS, Alt+Left on Windows and Linux.
class DesktopBack extends StatelessWidget {
  /// Listens in [child].
  const DesktopBack({super.key, required this.child});

  /// The app.
  final Widget child;

  static void _back() => unawaited(dispatchSystemBack());

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        if (defaultTargetPlatform == TargetPlatform.macOS)
          const SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true, includeRepeats: false):
              _back
        else
          const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true, includeRepeats: false):
              _back,
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) {
          if (event.buttons & kBackMouseButton != 0) _back();
        },
        child: child,
      ),
    );
  }
}
