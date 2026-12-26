import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../iris_motion.dart';
import '../usage/usage.dart';
import 'style.dart';

class IrisSpeed extends ConsumerWidget {
  const IrisSpeed({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final samples = ref.watch(trafficsProvider).list;
    final latest = samples.safeLast(const Traffic());
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    return Row(
      children: [
        for (final down in [true, false]) ...[
          if (!down)
            SizedBox(width: 1, child: ColoredBox(color: scheme.irisHairline)),
          Expanded(
            child: _TelemetryCell(
              label: down ? strings.download : strings.upload,
              value: '${dashboardTraffic(down ? latest.down : latest.up)}/s',
              foot: IrisHalftoneWave(
                values: [
                  for (final sample in samples)
                    (down ? sample.down : sample.up).toDouble(),
                ],
                stroke: down ? scheme.onSurface : scheme.irisSlate,
                dotInk: scheme.irisSlate.withValues(alpha: .24),
                dashed: !down,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class IrisConnections extends ConsumerWidget {
  const IrisConnections({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(requestsProvider.select((log) => log.activeCount));
    return _TelemetryCell(
      label: context.appLocalizations.connections,
      value: '$count',
      foot: Text(
        context.appLocalizations.captureLive,
        style: DashboardText.label(context),
      ),
      onTap: () => ref
          .read(currentPageLabelProvider.notifier)
          .toPage(PageLabel.requests),
    );
  }
}

class IrisTraffic extends ConsumerWidget {
  const IrisTraffic({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(totalTrafficProvider);
    final bytes = total.up + total.down;
    return _TelemetryCell(
      label: context.appLocalizations.totalTraffic,
      value: dashboardTraffic(bytes),
      onTap: () => showUsageSheet(context),
      compactFoot: true,
      foot: Center(
        child: _GrowingTrack(
          ratio: bytes == 0 ? 0 : total.down / bytes,
          active: context.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _TelemetryCell extends StatelessWidget {
  const _TelemetryCell({
    required this.label,
    required this.value,
    required this.foot,
    this.onTap,
    this.compactFoot = false,
  });

  final String label;
  final String value;
  final Widget foot;
  final VoidCallback? onTap;
  final bool compactFoot;

  @override
  Widget build(BuildContext context) {
    final content = LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 90;
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: compact ? 3 : 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DashboardText.cardTitle(context),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: IrisRollingDigits(
                    value,
                    style: DashboardText.figure(context, AppTextStyle.title2),
                    unitStyle: DashboardText.label(context),
                    duration: IrisMotion.feedback,
                    curve: IrisMotion.enter,
                  ),
                ),
              ),
              if (!compact || compactFoot)
                SizedBox(
                  height: compact ? 5 : box.maxHeight * .28,
                  width: double.infinity,
                  child: foot,
                ),
            ],
          ),
        );
      },
    );
    return onTap == null ? content : PressRegion(onTap: onTap, child: content);
  }
}

class IrisHalftoneWave extends StatelessWidget {
  const IrisHalftoneWave({
    super.key,
    required this.values,
    required this.stroke,
    required this.dotInk,
    required this.dashed,
  });

  final List<double> values;
  final Color stroke;
  final Color dotInk;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: TweenAnimationBuilder<List<double>>(
        tween: _Samples(values),
        duration: context.motionDuration(IrisMotion.expand),
        curve: IrisMotion.reveal,
        builder: (context, samples, _) => CustomPaint(
          painter: _HalftoneWavePainter(
            values: samples,
            stroke: stroke,
            dotInk: dotInk,
            dashed: dashed,
          ),
        ),
      ),
    );
  }
}

class _Samples extends Tween<List<double>> {
  _Samples(List<double> samples) : super(end: samples);
  @override
  List<double> lerp(double t) {
    final from = begin!;
    final to = end!;
    return List.generate(to.length, (i) {
      final old = i < from.length ? from[i] : 0.0;
      return old + (to[i] - old) * t;
    }, growable: false);
  }
}

class _HalftoneWavePainter extends CustomPainter {
  const _HalftoneWavePainter({
    required this.values,
    required this.stroke,
    required this.dotInk,
    required this.dashed,
  });

  final List<double> values;
  final Color stroke;
  final Color dotInk;
  final bool dashed;

  static const _minScale = 8 * 1024.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final baselineY = size.height - 1.5;
    final series = values.length < 2 ? [0.0, 0.0] : values;
    var peak = _minScale;
    for (final v in series) {
      if (v > peak) peak = v;
    }
    final stepX = size.width / (series.length - 1);
    final points = <Offset>[
      for (var i = 0; i < series.length; i++)
        Offset(
          i * stepX,
          baselineY - (series[i] / peak).clamp(0.0, 1.0) * (size.height - 4),
        ),
    ];

    final dots = <Offset>[];
    const dotStep = 5.0;
    for (var x = 2.0; x < size.width - 1; x += dotStep) {
      final pos = (x / stepX).clamp(0.0, (series.length - 1).toDouble());
      final idx = pos.floor();
      final next = math.min(idx + 1, series.length - 1);
      final t = pos - idx;
      final curveY = points[idx].dy + (points[next].dy - points[idx].dy) * t;
      for (var y = baselineY - 2; y >= curveY + 2; y -= dotStep) {
        dots.add(Offset(x, y));
      }
    }
    if (dots.isNotEmpty) {
      canvas.drawPoints(
        PointMode.points,
        dots,
        Paint()
          ..color = dotInk
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final cur = points[i];
      final midX = (prev.dx + cur.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
    }

    final linePaint = Paint()
      ..color = stroke
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (!dashed) {
      canvas.drawPath(path, linePaint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      const dash = 4.0;
      const gap = 3.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), linePaint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_HalftoneWavePainter oldDelegate) =>
      oldDelegate.stroke != stroke ||
      oldDelegate.dotInk != dotInk ||
      oldDelegate.dashed != dashed ||
      oldDelegate.values.length != values.length ||
      (values.isNotEmpty &&
          oldDelegate.values.isNotEmpty &&
          oldDelegate.values.last != values.last);
}

class IrisQuotaRuler extends StatelessWidget {
  const IrisQuotaRuler({
    super.key,
    required this.ratio,
    required this.usedLabel,
    required this.totalLabel,
  });

  final double ratio;
  final String usedLabel;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final clamped = ratio.clamp(0.0, 1.0);
    final warn = clamped >= 0.9;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        SizedBox(
          width: 112,
          height: 10,
          child: _GrowingTrack(
            ratio: clamped,
            active: warn ? scheme.error : scheme.onSurface,
          ),
        ),
        Text(
          '$usedLabel / $totalLabel',
          style: AppTextStyle.caption1
              .of(context, emphasized: warn)
              .toJetBrainsMono
              .toTabular
              .copyWith(color: warn ? scheme.error : scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _GrowingTrack extends StatelessWidget {
  const _GrowingTrack({required this.ratio, required this.active});
  final double ratio;
  final Color active;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 10,
    width: double.infinity,
    child: RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: ratio),
        duration: context.motionDuration(IrisMotion.scan),
        curve: IrisMotion.trace,
        builder: (context, value, _) => CustomPaint(
          painter: _QuotaTrackPainter(
            ratio: value,
            active: active,
            track: context.colorScheme.outline,
          ),
        ),
      ),
    ),
  );
}

class _QuotaTrackPainter extends CustomPainter {
  const _QuotaTrackPainter({
    required this.ratio,
    required this.active,
    required this.track,
  });

  final double ratio;
  final Color active;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 20;
    final gap = size.width / count;
    final filled = (ratio * count).round();
    final midY = size.height / 2;
    for (var i = 0; i < count; i++) {
      final isFilled = i < filled;
      canvas.drawCircle(
        Offset(i * gap + gap / 2, midY),
        isFilled ? 2.0 : 1.4,
        Paint()..color = isFilled ? active : track,
      );
    }
  }

  @override
  bool shouldRepaint(_QuotaTrackPainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.active != active ||
      oldDelegate.track != track;
}
