import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import '../system_back.dart';
import 'back_url_strategy.dart';

BackUrlStrategy? _strategy;

/// Starts handling browser back. Does nothing outside web, or a second time.
void startWebBack(UrlStrategy? urlStrategy) {
  if (!kIsWeb || _strategy != null) return;
  final strategy = BackUrlStrategy(
    urlStrategy ?? const HashUrlStrategy(),
    onBack: dispatchSystemBack,
  );
  setUrlStrategy(strategy);
  _strategy = strategy;
}

/// Leaves the site. Returns false when browser back is not handled here.
bool leaveSite() {
  final strategy = _strategy;
  strategy?.leave();
  return strategy != null;
}

/// See [BackUrlStrategy.restore].
void restoreWebBack() => _strategy?.restore();
