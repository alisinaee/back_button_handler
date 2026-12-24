import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'at_root.dart';
import 'desktop_back.dart';
import 'system_back.dart';
import 'web/web_back.dart';

/// Gives the whole app one back behavior.
///
/// Put it in the `builder` of `MaterialApp`, `CupertinoApp` or `WidgetsApp`:
///
/// ```dart
/// void main() {
///   BackButtonHandler.initialize();
///   runApp(
///     MaterialApp.router(
///       routerConfig: router,
///       builder: (context, child) => BackButtonHandler(child: child!),
///     ),
///   );
/// }
/// ```
///
/// Back first closes an open dialog, then follows the page's `BackScope`, then
/// goes to the page behind. On the first page it follows [atRoot].
class BackButtonHandler extends StatefulWidget {
  /// Creates the handler. Use one per app.
  const BackButtonHandler({
    super.key,
    this.atRoot = AtRoot.exit,
    this.doubleBackWindow = const Duration(seconds: 2),
    this.onFirstBackAtRoot,
    this.onExit,
    this.desktopBack = true,
    required this.child,
  });

  /// What back does on the first page.
  final AtRoot atRoot;

  /// The time for the second back of [AtRoot.doubleBackToExit].
  final Duration doubleBackWindow;

  /// Called on the first back of [AtRoot.doubleBackToExit].
  ///
  /// Show a message such as "Press back again to exit" here. It is not called
  /// where back cannot leave the app: on iOS and desktop without [onExit].
  final ValueChanged<BuildContext>? onFirstBackAtRoot;

  /// Called instead of leaving the app, for example to tell the native app that
  /// hosts your web page to close it.
  ///
  /// It is called on iOS and desktop too, where leaving otherwise does nothing.
  final VoidCallback? onExit;

  /// Whether a desktop app goes back with the back button of the mouse, and with
  /// Command+[ on macOS or Alt+Left on Windows and Linux.
  ///
  /// Shortcuts of your own pages for the same keys are used first.
  final bool desktopBack;

  /// The app, from the `builder`.
  final Widget child;

  /// Handles the browser back button on web. Call it before `runApp`.
  ///
  /// Without it, the browser and your router decide what browser back does.
  /// Outside web this does nothing, so no platform check is needed.
  ///
  /// Use this instead of `usePathUrlStrategy()` or `setUrlStrategy()`. Pass
  /// `PathUrlStrategy()` as [urlStrategy] for addresses without a `#`.
  static void initialize({UrlStrategy? urlStrategy}) => startWebBack(urlStrategy);

  /// Goes back, exactly like the system back button.
  ///
  /// Use it for your own back button, so that both always do the same.
  static Future<void> back() => dispatchSystemBack();

  @override
  State<BackButtonHandler> createState() => _BackButtonHandlerState();
}

class _BackButtonHandlerState extends State<BackButtonHandler> with WidgetsBindingObserver {
  final RootBackDecider _decider = RootBackDecider();
  bool _appCanPop = false;
  bool _observing = false;

  @override
  void initState() {
    super.initState();
    _observeLast();
  }

  @override
  void didUpdateWidget(BackButtonHandler oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.atRoot != oldWidget.atRoot) _decider.reset();
    // The app was rebuilt, maybe with a new router.
    _observeLast();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reportCanPop();
    });
  }

  @override
  void dispose() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Observers are asked in order. Being last means that a back reaches us only
  /// when the router had nothing to do with it.
  void _observeLast() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_observing) WidgetsBinding.instance.removeObserver(this);
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    });
  }

  /// Whether a back on the first page must reach us. Android closes the app by
  /// itself otherwise.
  bool get _handlesRoot => widget.atRoot != AtRoot.exit || widget.onExit != null;

  void _reportCanPop() {
    NavigationNotification(canHandlePop: _appCanPop || _handlesRoot).dispatch(context);
  }

  bool _onNavigation(NavigationNotification notification) {
    _appCanPop = notification.canHandlePop;
    if (_appCanPop) _decider.reset();
    _reportCanPop();
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) restoreWebBack();
  }

  /// Apps on iOS must not close themselves, and nobody expects back to close a
  /// desktop app.
  bool get _canLeave =>
      widget.onExit != null ||
      kIsWeb ||
      !(isDesktopApp || defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<bool> didPopRoute() {
    if (!_canLeave) return SynchronousFuture(true);
    final result = _decider.decide(
      widget.atRoot,
      window: widget.doubleBackWindow,
      now: DateTime.now(),
    );
    switch (result) {
      case RootBackResult.exit:
        _exit();
      case RootBackResult.firstBack:
        widget.onFirstBackAtRoot?.call(context);
      case RootBackResult.stay:
        break;
    }
    return SynchronousFuture(true);
  }

  void _exit() {
    final onExit = widget.onExit;
    if (onExit != null) {
      onExit();
    } else if (kIsWeb) {
      if (!leaveSite()) unawaited(SystemNavigator.pop());
    } else {
      unawaited(SystemNavigator.pop());
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<NavigationNotification>(
      onNotification: _onNavigation,
      child: widget.desktopBack && isDesktopApp ? DesktopBack(child: widget.child) : widget.child,
    );
  }
}
