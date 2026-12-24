import 'package:back_button_handler/src/at_root.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const window = Duration(seconds: 2);
  final start = DateTime(2026);
  late RootBackDecider decider;
  RootBackResult back(AtRoot atRoot, [int ms = 0]) =>
      decider.decide(atRoot, window: window, now: start.add(Duration(milliseconds: ms)));

  setUp(() => decider = RootBackDecider());

  test('exit and ignore', () {
    expect(back(AtRoot.exit), RootBackResult.exit);
    expect(back(AtRoot.ignore), RootBackResult.stay);
  });

  test('double back inside the window exits', () {
    expect(back(AtRoot.doubleBackToExit), RootBackResult.firstBack);
    expect(back(AtRoot.doubleBackToExit, 2000), RootBackResult.exit);
    expect(back(AtRoot.doubleBackToExit, 2100), RootBackResult.firstBack);
  });

  test('double back after the window starts again', () {
    back(AtRoot.doubleBackToExit);
    expect(back(AtRoot.doubleBackToExit, 2001), RootBackResult.firstBack);
    expect(back(AtRoot.doubleBackToExit, 3000), RootBackResult.exit);
  });

  test('reset forgets the first back', () {
    back(AtRoot.doubleBackToExit);
    decider.reset();
    expect(back(AtRoot.doubleBackToExit, 100), RootBackResult.firstBack);
  });
}
