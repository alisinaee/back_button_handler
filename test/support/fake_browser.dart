import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

/// A browser history in memory. Like a real one, moving is asynchronous, a push
/// removes the entries ahead, and moving too far does nothing.
class FakeBrowser extends UrlStrategy {
  FakeBrowser({this.hasPageBehind = true, String url = '/', Object? state})
      : entries = [(url: url, state: state)];

  final List<({String url, Object? state})> entries;
  final bool hasPageBehind;
  final List<ValueChanged<Object?>> _listeners = [];
  int index = 0;
  bool left = false;

  /// Everything that happened, in order.
  final List<String> log = [];

  /// Set to make the next move get lost.
  bool loseNextMove = false;

  String get url => entries[index].url;
  List<String> get urls => [for (final e in entries) e.url];

  Future<void> pressBack() => _move(-1);
  Future<void> pressForward() => _move(1);

  /// The user edits the `#` part of the address.
  Future<void> typeUrl(String url) async {
    _push(null, url);
    _emit();
    await settle();
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

  Future<void> _move(int count) async {
    unawaited(go(count));
    await settle();
  }

  void _push(Object? state, String url) {
    entries
      ..removeRange(index + 1, entries.length)
      ..add((url: url, state: state));
    index++;
  }

  void _emit() {
    for (final listener in List.of(_listeners)) {
      listener(entries[index].state);
    }
  }

  @override
  VoidCallback addPopStateListener(ValueChanged<Object?> fn) {
    _listeners.add(fn);
    return () => _listeners.remove(fn);
  }

  @override
  String getPath() => entries[index].url;

  @override
  Object? getState() => entries[index].state;

  @override
  String prepareExternalUrl(String internalUrl) => '#$internalUrl';

  @override
  void pushState(Object? state, String title, String url) {
    log.add('push $url');
    _push(state, url);
  }

  @override
  void replaceState(Object? state, String title, String url) {
    log.add('replace $url');
    entries[index] = (url: url, state: state);
  }

  @override
  Future<void> go(int count) async {
    if (loseNextMove) {
      loseNextMove = false;
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final target = index + count;
    if (target < 0) {
      if (hasPageBehind) left = true;
      return;
    }
    if (target >= entries.length) return;
    index = target;
    log.add('at $index');
    _emit();
  }
}
