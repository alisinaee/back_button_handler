import 'package:flutter/widgets.dart';

/// Does what the Android back button does.
///
/// Every router already listens to it, so back from any source takes the same
/// path: dialogs, `PopScope`, nested navigators and router callbacks all work.
/// Completes when Flutter has handled the back.
Future<void> dispatchSystemBack() async {
  // The one entry point for a system back. Sending the platform message by hand
  // would do the same, but it leaves the zone of the caller, also in tests.
  // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
  await WidgetsBinding.instance.handlePopRoute();
}
