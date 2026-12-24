import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/context.dart';

abstract final class IrisMotion {
  static const enter = Cubic(0.22, 1, 0.36, 1);
  static const exit = Cubic(0.4, 0, 0.8, 0.4);
  static const shift = Cubic(0.35, 0, 0.2, 1);
  static const expand = Duration(milliseconds: 240);
  static const fast = Duration(milliseconds: 160);
  static const nav = Duration(milliseconds: 220);
  static const scan = Duration(milliseconds: 640);
  static const page = Duration(milliseconds: 210);

  static const spring = _IrisSpring();
  static const power = Duration(milliseconds: 360);
  static const icon = Duration(milliseconds: 280);
  static const press = Duration(milliseconds: 80);
  static const lift = 6.0;
  static Duration arc(double length) =>
      Duration(milliseconds: (200 + length * .5).clamp(200, 400).round());
  static Curve row(int index) =>
      Interval(index.clamp(0, 4) / 12, 1, curve: enter);
}

class IrisRail extends StatelessWidget {
  const IrisRail({
    super.key,
    required this.index,
    required this.count,
    required this.child,
  });
  final int index;
  final int count;
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      if (count > 0)
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          child: IgnorePointer(
            child: AnimatedAlign(
              alignment: AlignmentDirectional(
                count < 2 ? 0 : 2 * index / (count - 1) - 1,
                0,
              ),
              duration: context.motionDuration(IrisMotion.nav),
              curve: IrisMotion.shift,
              child: FractionallySizedBox(
                widthFactor: 1 / count,
                child: Center(
                  child: SizedBox(
                    width: 32,
                    height: 2,
                    child: ColoredBox(color: context.colorScheme.onSurface),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _IrisSpring extends Curve {
  const _IrisSpring();
  @override
  double transformInternal(double t) {
    const points = [
      (0.0, 0.0),
      (.07, .09),
      (.16, .34),
      (.30, .71),
      (.44, .93),
      (.55, 1.0),
      (.66, 1.018),
      (.8, 1.009),
      (1.0, 1.0),
    ];
    for (var i = 1; i < points.length; i++) {
      final (end, to) = points[i];
      if (t <= end) {
        final (start, from) = points[i - 1];
        return lerpDouble(from, to, (t - start) / (end - start))!;
      }
    }
    return 1;
  }
}

class IrisDisclosure extends StatefulWidget {
  const IrisDisclosure({super.key, required this.open, required this.child});
  final bool open;
  final Widget child;
  @override
  State<IrisDisclosure> createState() => _IrisDisclosureState();
}

class _IrisDisclosureState extends State<IrisDisclosure>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
  );
  @override
  void didUpdateWidget(IrisDisclosure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open != oldWidget.open) {
      _progress.animateTo(
        widget.open ? 1 : 0,
        duration: context.motionDuration(
          widget.open ? IrisMotion.expand : IrisMotion.fast,
        ),
        curve: widget.open ? IrisMotion.enter : IrisMotion.exit,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.disableAnimations) _progress.value = widget.open ? 1 : 0;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    builder: (context, _) {
      final t = _progress.value;
      if (t == 0 && !widget.open) return const SizedBox.shrink();
      return ClipRect(
        child: Align(
          heightFactor: t,
          alignment: Alignment.topCenter,
          child: IgnorePointer(
            ignoring: !widget.open,
            child: ExcludeFocus(
              excluding: !widget.open,
              child: ExcludeSemantics(
                excluding: !widget.open,
                child: Opacity(opacity: t, child: widget.child),
              ),
            ),
          ),
        ),
      );
    },
  );
}
