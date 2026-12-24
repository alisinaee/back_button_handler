import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'system_back.dart';

/// Turns an iOS edge swipe into a back, on pages where Flutter turns its own
/// swipe off. The start area and the distance match Flutter's.
class IosBackSwipe extends StatefulWidget {
  /// Creates the swipe area over [child].
  const IosBackSwipe({super.key, required this.isEnabled, required this.child});

  /// Asked at the start of each touch.
  final ValueGetter<bool> isEnabled;

  /// The page.
  final Widget child;

  @override
  State<IosBackSwipe> createState() => _IosBackSwipeState();
}

class _IosBackSwipeState extends State<IosBackSwipe> {
  static const double _edgeWidth = 20;

  /// Screen widths, or screen widths per second.
  static const double _minDistance = 0.5;
  static const double _minVelocity = 1;

  late final HorizontalDragGestureRecognizer _recognizer;
  double _distance = 0;

  @override
  void initState() {
    super.initState();
    _recognizer = HorizontalDragGestureRecognizer(debugOwner: this)
      ..onStart = ((_) => _distance = 0)
      ..onUpdate = ((details) => _distance += _forward(details.primaryDelta!))
      ..onEnd = _onEnd;
  }

  @override
  void dispose() {
    _recognizer.dispose();
    super.dispose();
  }

  /// Positive when the finger moves away from the start edge.
  double _forward(double dx) => Directionality.of(context) == TextDirection.rtl ? -dx : dx;

  void _onEnd(DragEndDetails details) {
    final width = context.size!.width;
    final velocity = _forward(details.velocity.pixelsPerSecond.dx) / width;
    // Like Flutter: a quick movement decides, else the distance does.
    final isBack = velocity.abs() >= _minVelocity ? velocity > 0 : _distance / width > _minDistance;
    if (isBack) unawaited(dispatchSystemBack());
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final notch = Directionality.of(context) == TextDirection.rtl ? padding.right : padding.left;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: math.max(_edgeWidth, notch),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (event) {
              if (widget.isEnabled()) _recognizer.addPointer(event);
            },
          ),
        ),
      ],
    );
  }
}
