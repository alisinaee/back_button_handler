/// What back does on the first page, when there is nothing left to go back to.
enum AtRoot {
  /// Leaves the app: closes it on Android, leaves the site on web.
  ///
  /// Does nothing on iOS, where an app must not close itself, and on desktop.
  exit,

  /// Does nothing. The user stays on the first page.
  ignore,

  /// Leaves the app only when back is used twice in a short time.
  ///
  /// Does nothing on iOS, where an app must not close itself, and on desktop.
  doubleBackToExit,
}

/// The outcome of one back on the first page.
enum RootBackResult {
  /// Leave the app.
  exit,

  /// Stay, and tell the user that one more back leaves the app.
  firstBack,

  /// Stay, and do nothing else.
  stay,
}

/// Decides what one back on the first page does. Plain Dart, no Flutter.
class RootBackDecider {
  DateTime? _firstBack;

  /// The result for a back at the time [now].
  RootBackResult decide(AtRoot atRoot, {required Duration window, required DateTime now}) {
    switch (atRoot) {
      case AtRoot.exit:
        return RootBackResult.exit;
      case AtRoot.ignore:
        return RootBackResult.stay;
      case AtRoot.doubleBackToExit:
        final first = _firstBack;
        if (first != null && now.difference(first) <= window) {
          _firstBack = null;
          return RootBackResult.exit;
        }
        _firstBack = now;
        return RootBackResult.firstBack;
    }
  }

  /// Forgets an earlier back, so the next one counts as the first again.
  void reset() => _firstBack = null;
}
