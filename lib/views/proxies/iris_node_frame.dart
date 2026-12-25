import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import '../iris_motion.dart';

class NodeFrame extends StatelessWidget {
  const NodeFrame({
    super.key,
    required this.active,
    required this.child,
    this.bridge = false,
    this.railOffset,
    this.hover = false,
  });
  final bool active, bridge, hover;
  final Widget child;
  final double? railOffset;
  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final ink = scheme.onSurface;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: bridge || hover
            ? scheme.surfaceContainerHigh
            : SurfaceLevel.card.colorOf(scheme),
        shape: AppShape.xs.copyWith(
          side: BorderSide(
            width: active ? 1.5 : 1,
            color: bridge
                ? const Color(0x00000000)
                : active
                ? ink
                : scheme.irisHairline,
          ),
        ),
      ),
      child: TweenAnimationBuilder<double>(
        duration: context.motionDuration(
          railOffset == null
              ? IrisMotion.fast
              : const Duration(milliseconds: 180),
        ),
        curve: railOffset == null ? IrisMotion.enter : IrisMotion.shift,
        tween: Tween(begin: 0, end: active ? 1 : 0),
        builder: (_, t, body) => CustomPaint(
          painter: _NodeInk(
            ink,
            t,
            bridge,
            active
                ? railOffset
                : railOffset == null
                ? null
                : 0,
          ),
          child: body,
        ),
        child: child,
      ),
    );
  }
}

class _NodeInk extends CustomPainter {
  _NodeInk(this.ink, this.t, this.bridge, this.railOffset);
  final double? railOffset;
  final Color ink;
  final double t;
  final bool bridge;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    if (bridge) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 + .5 * t
        ..color = ink.withValues(alpha: .5 + .5 * t);
      for (final metric
          in AppShape.xs.getOuterPath(Offset.zero & size).computeMetrics()) {
        for (double i = 0; i < metric.length; i += 8) {
          canvas.drawPath(metric.extractPath(i, i + 4), paint);
        }
      }
    }
    if (railOffset != null) {
      paint.color = ink.withValues(alpha: .35);
      canvas.drawRect(Rect.fromLTWH(0, 9, 3, size.height - 18), paint);
    }
    if (t == 0 && !bridge) return;
    paint
      ..style = PaintingStyle.fill
      ..color = ink.withValues(alpha: .04);
    for (double y = 6; y < size.height - 4; y += 7) {
      for (double x = 6; x < size.width - 4; x += 7) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
    if (t == 0) return;
    paint.color = ink.withValues(alpha: t);
    final bar = Rect.fromCenter(
      center: Offset(1.5, size.height / 2 + (railOffset ?? 0) * (1 - t)),
      width: 3,
      height: (size.height - 12) * (railOffset == null ? t : 1),
    );
    if (bridge) {
      canvas.drawRect(
        Rect.fromLTRB(bar.left, bar.top, bar.right, bar.center.dy - 2 * t),
        paint,
      );
      canvas.drawRect(
        Rect.fromLTRB(bar.left, bar.center.dy + 2 * t, bar.right, bar.bottom),
        paint,
      );
    } else {
      canvas.drawRect(bar, paint);
    }
    canvas.drawCircle(Offset(size.width - 8, 8), 2.8 * (.6 + .4 * t), paint);
  }

  @override
  bool shouldRepaint(_NodeInk old) =>
      old.railOffset != railOffset ||
      old.t != t ||
      old.ink != ink ||
      old.bridge != bridge;
}
