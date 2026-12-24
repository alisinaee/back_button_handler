import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

/// Sits between Flutter and the browser history, so browser back becomes a
/// normal back.
///
/// Flutter's routers add a browser entry for every page, and browser back then
/// restores an old address without asking the current page. Here the browser
/// always holds exactly two entries for the app:
///
/// ```text
/// [base] [trap]
///          ^ the app is always here; its address follows the current page
/// ```
///
/// Browser back moves to the base. We return to the trap first, and only then
/// tell Flutter that the user went back. Returning uses the existing entry
/// instead of adding one, because Chrome skips entries that were added without
/// a user gesture.
class BackUrlStrategy extends UrlStrategy {
  /// Wraps [_inner], which reads and writes the real address.
  BackUrlStrategy(
    this._inner, {
    required this.onBack,
    this.returnTimeout = const Duration(seconds: 1),
  });

  final UrlStrategy _inner;

  /// Called for each browser back, when the browser is on the trap again.
  final AsyncCallback onBack;

  /// How long to wait for the browser to return to the trap.
  final Duration returnTimeout;

  static const String _markKey = 'back_button_handler';
  static const String _stateKey = 'state';
  static const String _base = 'base';
  static const String _trap = 'trap';

  final List<ValueChanged<Object?>> _listeners = [];
  VoidCallback? _detach;

  /// What Flutter believes the current entry holds.
  Object? _state;
  String _url = '/';

  /// Set while Flutter uses its "single entry" history (a plain Navigator).
  Object? _origin;

  bool _started = false;
  bool _atTrap = false;
  bool _notifying = false;
  bool _isBack = false;
  Timer? _returning;
  String? _typedUrl;
  Future<void> _backs = Future<void>.value();

  static String? _markOf(Object? raw) => raw is Map ? raw[_markKey] as String? : null;

  Map<String, Object?> _marked(String mark, Object? state) => {_markKey: mark, _stateKey: state};

  // What Flutter calls.

  @override
  VoidCallback addPopStateListener(ValueChanged<Object?> fn) {
    _listeners.add(fn);
    _attach();
    return () {
      _listeners.remove(fn);
      if (_listeners.isEmpty) {
        _detach?.call();
        _detach = null;
        _returning?.cancel();
        _returning = null;
      }
    };
  }

  @override
  String getPath() => _atTrap ? _inner.getPath() : _url;

  @override
  Object? getState() => _started ? _state : _unwrap(_inner.getState());

  @override
  String prepareExternalUrl(String internalUrl) => _inner.prepareExternalUrl(internalUrl);

  @override
  void pushState(Object? state, String title, String url) => replaceState(state, title, url);

  @override
  void replaceState(Object? state, String title, String url) {
    if (state is Map && state['origin'] == true) {
      // The entry below a plain Navigator's page. Our base has that role.
      _origin = state;
      _state = state;
      return;
    }
    // One entry means Flutter's own entry counter must stay at zero.
    _state = state is Map && state['serialCount'] != null
        ? <Object?, Object?>{...state, 'serialCount': 0.0}
        : state;
    _url = url;
    // While the browser is away from the trap, the write waits for its return.
    if (_atTrap) _write();
  }

  @override
  Future<void> go(int count) async {
    if (count >= 0) return;
    if (_notifying) {
      // A plain Navigator removes the entry of a typed address, then expects to
      // land on its own entry. That entry is already gone.
      final state = _state;
      scheduleMicrotask(() => _notify(state));
      return;
    }
    if (_origin != null && !identical(_state, _origin)) {
      _state = _origin;
      return;
    }
    leave();
  }

  // What the package calls.

  /// Leaves the site. Does nothing when no page is behind it, as in a new tab.
  void leave() => unawaited(_inner.go(-2));

  /// Returns to the trap when the browser put us on the base without an event.
  /// This happens when the user comes back to the site and the browser had kept
  /// the page in memory.
  void restore() {
    if (_detach == null || _returning != null) return;
    if (_markOf(_inner.getState()) == _base) {
      _atTrap = false;
      _returnToTrap(isBack: false);
    }
  }

  // The browser.

  void _attach() {
    if (_detach != null) return;
    _started = true;
    _detach = _inner.addPopStateListener(_onPopState);
    final raw = _inner.getState();
    _state = _unwrap(raw);
    _url = _inner.getPath();
    switch (_markOf(raw)) {
      case _trap:
        // A refresh: both entries are still there.
        _atTrap = true;
      case _base:
        _atTrap = true;
        _inner.pushState(_marked(_trap, _state), '', _url);
      default:
        _inner.replaceState(_marked(_base, _state), '', _url);
        _atTrap = true;
        _inner.pushState(_marked(_trap, _state), '', _url);
    }
  }

  void _write() => _inner.replaceState(_marked(_trap, _state), '', _url);

  static Object? _unwrap(Object? raw) => _markOf(raw) == null ? raw : (raw! as Map)[_stateKey];

  void _onPopState(Object? raw) {
    switch (_markOf(raw)) {
      case _base:
        _atTrap = false;
        if (_returning == null) _returnToTrap(isBack: true);
      case _trap:
        _onTrap();
      default:
        // A typed address or a `#link` added an entry above the trap. Go back to
        // the trap and show that address there.
        _atTrap = false;
        _typedUrl = _inner.getPath();
        unawaited(_inner.go(-1));
    }
  }

  void _returnToTrap({required bool isBack}) {
    _isBack = isBack;
    _returning = Timer(returnTimeout, () {
      // The trap is gone. Build a new one.
      _inner.pushState(_marked(_trap, _state), '', _url);
      _onTrap();
    });
    unawaited(_inner.go(1));
  }

  void _onTrap() {
    final wasReturning = _returning != null;
    _returning?.cancel();
    _returning = null;
    _atTrap = true;

    final typedUrl = _typedUrl;
    if (typedUrl != null) {
      _typedUrl = null;
      _url = typedUrl;
      _write();
      _notify(null);
      return;
    }

    if (!wasReturning) return;
    _write();
    // One at a time, so a quick second back sees the result of the first.
    if (_isBack) _backs = _backs.then((_) => onBack());
  }

  void _notify(Object? state) {
    _notifying = state == null;
    try {
      for (final listener in List.of(_listeners)) {
        listener(state);
      }
    } finally {
      _notifying = false;
    }
  }
}
