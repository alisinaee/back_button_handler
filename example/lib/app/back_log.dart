import 'package:flutter/foundation.dart';

/// The rule of the package, in order. The first one that fits decides.
enum BackRule {
  open('Something is open', 'Back closes the dialog or sheet'),
  page('The page has a BackScope', 'Back does what the page says'),
  behind('There is a page behind', 'Back goes to it'),
  first('This is the first page', 'Back does what atRoot says');

  const BackRule(this.title, this.result);

  final String title;
  final String result;
}

/// What the last backs did. Only for the demo panel: an app needs none of this.
final backLog = ValueNotifier<List<(BackRule, String)>>(const []);

void logBack(BackRule rule, String result) {
  backLog.value = [(rule, result), ...backLog.value.take(3)];
}
