import 'dart:ui' show PointMode;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'fonts.dart';
import 'iris_motion.dart';
import 'iris_theme.dart';

class IrisDotCanvas extends StatelessWidget {
  const IrisDotCanvas({super.key, required this.child, this.spacing = 18.0});

  final Widget child;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: SurfaceLevel.page.colorOf(scheme)),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _DotGridPainter(
                    ink: scheme.irisDotInk,
                    spacing: spacing,
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({required this.ink, required this.spacing});

  final Color ink;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || spacing <= 0) return;
    final points = <Offset>[];
    for (var y = spacing / 2; y < size.height; y += spacing) {
      for (var x = spacing / 2; x < size.width; x += spacing) {
        points.add(Offset(x, y));
      }
    }
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = ink
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;
    canvas.drawPoints(PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.spacing != spacing;
}

class IrisRulerDivider extends StatelessWidget {
  const IrisRulerDivider({
    super.key,
    this.tickSpacing = 24.0,
    this.height = 12.0,
  });

  final double tickSpacing;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RulerPainter(
            line: scheme.irisHairline,
            tick: scheme.onSurfaceVariant.withValues(alpha: 0.34),
            cross: scheme.onSurfaceVariant.withValues(alpha: 0.58),
            tickSpacing: tickSpacing,
          ),
        ),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.line,
    required this.tick,
    required this.cross,
    required this.tickSpacing,
  });

  final Color line;
  final Color tick;
  final Color cross;
  final double tickSpacing;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    final midY = size.height / 2;
    final linePaint = Paint()
      ..color = line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), linePaint);

    final tickPaint = Paint()
      ..color = tick
      ..strokeWidth = 1;
    var index = 1;
    for (var x = tickSpacing; x < size.width - 8; x += tickSpacing) {
      final major = index % 4 == 0;
      final extent = major ? 3.5 : 2.0;
      canvas.drawLine(
        Offset(x, midY - extent),
        Offset(x, midY + extent),
        tickPaint,
      );
      index++;
    }

    final crossPaint = Paint()
      ..color = cross
      ..strokeWidth = 1;
    for (final x in [4.0, size.width - 4.0]) {
      canvas
        ..drawLine(Offset(x - 3, midY), Offset(x + 3, midY), crossPaint)
        ..drawLine(Offset(x, midY - 3), Offset(x, midY + 3), crossPaint);
    }
  }

  @override
  bool shouldRepaint(_RulerPainter oldDelegate) =>
      oldDelegate.line != line ||
      oldDelegate.tick != tick ||
      oldDelegate.cross != cross ||
      oldDelegate.tickSpacing != tickSpacing;
}

class IrisRollingDigits extends StatelessWidget {
  const IrisRollingDigits(
    this.value, {
    super.key,
    this.style,
    this.unitStyle,
    this.duration = IrisMotion.nav,
    this.curve = IrisMotion.shift,
  });

  final String value;
  final TextStyle? style;
  final TextStyle? unitStyle;
  final Duration duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final parts = value.split(' ');
    final digits = parts.first.split('');
    final digitStyle =
        (style ?? AppTextStyle.title2.of(context, emphasized: true))
            .toJetBrainsMono
            .toTabular;
    final suffixStyle =
        (unitStyle ??
                AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: context.colorScheme.onSurfaceVariant))
            .toJetBrainsMono;
    final motionDuration = context.motionDuration(duration);
    return Semantics(
      label: value,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (final (i, digit) in digits.indexed)
            _RollingSlot(
              key: ValueKey('slot-${digits.length - i}'),
              digit: digit,
              style: digitStyle,
              duration: motionDuration,
              curve: curve,
            ),
          if (parts.length > 1)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(parts.sublist(1).join(' '), style: suffixStyle),
            ),
        ],
      ),
    );
  }
}

class _RollingSlot extends StatelessWidget {
  const _RollingSlot({
    super.key,
    required this.digit,
    required this.style,
    required this.duration,
    required this.curve,
  });

  final String digit;
  final TextStyle style;
  final Duration duration;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final currentKey = ValueKey(digit);
    final child = Text(digit, key: currentKey, style: style);
    if (duration == Duration.zero) {
      return ClipRect(child: child);
    }
    return ClipRect(
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: curve,
        reverseDuration: IrisMotion.fast,
        switchOutCurve: IrisMotion.exit.flipped,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: Alignment.center,
          children: [...previousChildren, ?currentChild],
        ),
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == currentKey;
          final offset = Tween<Offset>(
            begin: isIncoming ? const Offset(0, 0.85) : const Offset(0, -0.85),
            end: Offset.zero,
          ).animate(animation);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: offset, child: child),
          );
        },
        child: child,
      ),
    );
  }
}
