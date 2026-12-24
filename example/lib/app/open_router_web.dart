import 'dart:js_interop';

@JS('location.assign')
external void _assign(String address);

/// Loads the demo with another router.
void openRouter(String router) => _assign('?router=$router');
