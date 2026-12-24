import 'dart:async';

import 'package:back_button_handler/src/web/back_url_strategy.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_browser.dart';

/// Flutter's state for a page of a router.
Map<Object?, Object?> page(int count, [Object? state]) => {
      'serialCount': count.toDouble(),
      'state': state,
    };

void main() {
  late FakeBrowser browser;
  late BackUrlStrategy strategy;
  late List<Object?> toFlutter;
  late List<String> backs;

  void start(FakeBrowser fake, {void Function()? onBack}) {
    browser = fake;
    toFlutter = [];
    backs = [];
    strategy = BackUrlStrategy(
      browser,
      returnTimeout: const Duration(milliseconds: 10),
      onBack: () async {
        browser.log.add('back');
        backs.add(browser.url);
        onBack?.call();
      },
    );
    strategy.addPopStateListener(toFlutter.add);
  }

  test('keeps two entries, whatever the router adds', () {
    start(FakeBrowser(url: '/start'));
    strategy.replaceState(page(0), 'flutter', '/start');
    strategy.pushState(page(1), 'flutter', '/a');
    strategy.pushState(page(2), 'flutter', '/b');

    expect(browser.urls, ['/start', '/b']);
    expect(strategy.getPath(), '/b');
    expect((strategy.getState()! as Map)['serialCount'], 0.0);
  });

  test('returns to the trap before it tells Flutter', () async {
    start(FakeBrowser());
    strategy.pushState(page(1), 'flutter', '/a');
    browser.log.clear();

    await browser.pressBack();

    expect(browser.log, ['at 0', 'at 1', 'replace /a', 'back']);
    expect(backs, ['/a']);
    expect(toFlutter, isEmpty, reason: 'the router must not restore an old address');
  });

  test('the address written by a back lands on the trap', () async {
    start(FakeBrowser(url: '/start'), onBack: () => strategy.replaceState(page(0), '', '/a'));
    strategy.pushState(page(1), 'flutter', '/b');
    await browser.pressBack();
    expect(browser.urls, ['/start', '/a']);
    expect(browser.index, 1);
  });

  test('works again and again', () async {
    start(FakeBrowser());
    for (var i = 0; i < 5; i++) {
      await browser.pressBack();
    }
    expect(backs, hasLength(5));
    expect(browser.entries, hasLength(2));
    expect(browser.left, isFalse);
  });

  test('an address written while the browser is away waits for the trap', () async {
    start(FakeBrowser(url: '/start'));
    unawaited(browser.go(-1));
    await Future<void>.delayed(const Duration(milliseconds: 3));
    expect(browser.index, 0);
    strategy.pushState(page(1), 'flutter', '/late');
    expect(strategy.getPath(), '/late');
    await browser.settle();
    expect(browser.urls, ['/start', '/late']);
  });

  test('a refresh reuses both entries', () async {
    start(FakeBrowser(url: '/start'));
    strategy.pushState(page(1, 'saved'), 'flutter', '/a');

    final reloaded = FakeBrowser()
      ..entries.clear()
      ..entries.addAll(browser.entries)
      ..index = 1;
    start(reloaded);

    expect(browser.urls, ['/start', '/a']);
    expect((strategy.getState()! as Map)['state'], 'saved');
    await browser.pressBack();
    expect(backs, ['/a']);
  });

  test('a start on the base builds the trap again', () async {
    start(FakeBrowser(url: '/start'));
    final reloaded = FakeBrowser()
      ..entries.clear()
      ..entries.addAll(browser.entries);
    start(reloaded);
    expect(browser.entries, hasLength(2));
    expect(browser.index, 1);
    await browser.pressBack();
    expect(backs, hasLength(1));
  });

  test('a lost return builds the trap again and still goes back', () async {
    start(FakeBrowser());
    strategy.pushState(page(1), 'flutter', '/a');
    unawaited(browser.go(-1));
    await Future<void>.delayed(Duration.zero);
    // The move to the base is already on its way; the return gets lost.
    browser.loseNextMove = true;
    await browser.settle();
    await browser.settle();
    expect(backs, ['/a']);
    expect(browser.entries, hasLength(2));
    expect(browser.index, 1);
  });

  test('a typed address goes to the router, not back', () async {
    start(FakeBrowser(url: '/start'));
    await browser.typeUrl('/typed');
    expect(backs, isEmpty);
    expect(toFlutter, [null]);
    expect(strategy.getPath(), '/typed');
    expect(browser.index, 1);

    await browser.pressBack();
    expect(backs, ['/typed']);
  });

  test('leaving goes behind both entries', () async {
    start(FakeBrowser());
    strategy.leave();
    await browser.settle();
    expect(browser.left, isTrue);
  });

  test('leaving in a new tab changes nothing', () async {
    start(FakeBrowser(hasPageBehind: false));
    strategy.leave();
    await browser.settle();
    expect(browser.left, isFalse);
    expect(browser.index, 1);
    await browser.pressBack();
    expect(backs, hasLength(1));
  });

  test('restore returns from the base without a back', () async {
    start(FakeBrowser());
    browser.index = 0; // Restored from the browser's memory: no event.
    strategy.restore();
    await browser.settle();
    expect(browser.index, 1);
    expect(backs, isEmpty);

    strategy.restore();
    await browser.settle();
    expect(browser.index, 1);
  });

  group('a plain Navigator', () {
    const flutterEntry = {'flutter': true};

    setUp(() {
      start(FakeBrowser(url: '/start'));
      strategy
        ..replaceState({'origin': true, 'state': null}, 'origin', '')
        ..pushState(flutterEntry, 'flutter', '/home');
    });

    test('has the same two entries', () async {
      expect(browser.urls, ['/start', '/home']);
      expect(strategy.getState(), flutterEntry);
      await browser.pressBack();
      expect(backs, hasLength(1));
      expect(toFlutter, isEmpty);
    });

    test('a typed address becomes a new route', () async {
      // Flutter answers a typed address by going back to its own entry.
      strategy.addPopStateListener((state) {
        if (state == null) unawaited(strategy.go(-1));
      });
      await browser.typeUrl('/typed');
      expect(toFlutter, [null, flutterEntry]);
      expect(browser.left, isFalse);
    });

    test('shutting down ends on the origin, then leaves', () async {
      await strategy.go(-1);
      expect(strategy.getState(), containsPair('origin', true));
      expect(browser.left, isFalse);
      await strategy.go(-1);
      await browser.settle();
      expect(browser.left, isTrue);
    });
  });

  test('stops listening with its last listener', () async {
    start(FakeBrowser());
    final other = BackUrlStrategy(browser, onBack: () async => backs.add('other'));
    final remove = other.addPopStateListener((_) {});
    remove();
    await browser.pressBack();
    expect(backs, isNot(contains('other')));
  });
}
