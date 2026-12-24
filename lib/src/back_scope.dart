import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'ios_back_swipe.dart';

/// Called instead of a normal back. [context] is inside the page, so
/// `Navigator.of(context)` and your router's extensions work.
typedef OnBack = FutureOr<void> Function(BuildContext context);

/// Changes what back does on one page.
///
/// The Android back button and gesture, the iOS edge swipe, the browser back
/// button and `BackButtonHandler.back` all follow it.
///
/// ```dart
/// BackScope(
///   onBack: (context) async {
///     if (await confirmLeave(context) && context.mounted) {
///       Navigator.of(context).pop();
///     }
///   },
///   child: page,
/// )
/// ```
///
/// Only back from the user is affected. `Navigator.pop` in code always pops.
/// When a page has more than one enabled scope, the innermost one is used.
class BackScope extends StatefulWidget {
  /// Runs [onBack] instead of going back.
  const BackScope({
    super.key,
    required OnBack this.onBack,
    this.enabled = true,
    this.iosSwipe = true,
    required this.child,
  });

  /// Makes back do nothing on this page.
  const BackScope.blocked({super.key, this.enabled = true, required this.child})
      : onBack = null,
        iosSwipe = false;

  /// Runs instead of going back. The page stays unless this navigates.
  ///
  /// It never runs twice at the same time: another back is ignored until this
  /// one completes. Null in [BackScope.blocked].
  final OnBack? onBack;

  /// Whether this scope is active. When false, back is normal.
  ///
  /// Use it for a form without changes, for example.
  final bool enabled;

  /// Whether the iOS edge swipe runs [onBack].
  ///
  /// Flutter turns its own swipe off on such a page, so without this the swipe
  /// does nothing.
  final bool iosSwipe;

  /// The page.
  final Widget child;

  @override
  State<BackScope> createState() => _BackScopeState();
}

class _BackScopeState extends State<BackScope> {
  /// Scopes of each page, outermost first.
  static final Expando<List<_BackScopeState>> _scopesOf = Expando<List<_BackScopeState>>();

  /// Shared by scopes that have no route, for example directly under a `Router`.
  static final Object _noRoute = Object();

  Object? _owner;
  bool _running = false;

  /// Only the innermost enabled scope of a page acts.
  bool get _wins {
    final scopes = _scopesOf[_owner!]!;
    return identical(scopes.lastWhere((s) => s.widget.enabled, orElse: () => this), this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = ModalRoute.of(context) ?? _noRoute;
    if (identical(owner, _owner)) return;
    _leaveOwner();
    _owner = owner;
    (_scopesOf[owner] ??= <_BackScopeState>[]).add(this);
  }

  @override
  void dispose() {
    _leaveOwner();
    super.dispose();
  }

  void _leaveOwner() {
    final owner = _owner;
    if (owner != null) _scopesOf[owner]?.remove(this);
  }

  Future<void> _onBack() async {
    final onBack = widget.onBack;
    if (onBack == null || _running || !widget.enabled || !_wins) return;
    _running = true;
    try {
      await onBack(context);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'back_button_handler',
          context: ErrorDescription('while running BackScope.onBack'),
        ),
      );
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && widget.iosSwipe) {
      child = IosBackSwipe(isEnabled: () => widget.enabled && !_running && _wins, child: child);
    }
    return PopScope<Object?>(
      canPop: !widget.enabled,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_onBack());
      },
      child: child,
    );
  }
}
