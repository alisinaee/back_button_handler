/// One back behavior for Android, iOS and web, with any router.
///
/// Put a [BackButtonHandler] in the `builder` of your app, and a [BackScope]
/// around each page that needs its own back behavior. On web, call
/// [BackButtonHandler.initialize] before `runApp`.
library;

export 'package:flutter_web_plugins/url_strategy.dart'
    show HashUrlStrategy, PathUrlStrategy, UrlStrategy;

export 'src/at_root.dart' show AtRoot;
export 'src/back_button_handler.dart' show BackButtonHandler;
export 'src/back_scope.dart' show BackScope, OnBack;
