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

class IrisTelemetryStrip extends ConsumerWidget {
  const IrisTelemetryStrip({super.key});

  List<Widget> _buildCells(BuildContext context, WidgetRef ref) {
    final samples = ref.watch(trafficsProvider);
    final traffic = samples.list.safeLast(const Traffic());
    final total = ref.watch(totalTrafficProvider);
    final runTime = ref.watch(runTimeProvider);
    final strings = context.appLocalizations;
    final active = ref.watch(requestsProvider.select((log) => log.activeCount));
    final scheme = context.colorScheme;
    final downSamples = [for (final item in samples.list) item.down.toDouble()];
    final upSamples = [for (final item in samples.list) item.up.toDouble()];
    return [
      _TelemetryCell(
        label: strings.download,
        value: '${dashboardTraffic(traffic.down)}/s',
        foot: IrisHalftoneWave(
          values: downSamples,
          stroke: scheme.onSurface,
          dotInk: scheme.onSurface.withValues(alpha: 0.24),
          dashed: false,
        ),
      ),
      _TelemetryCell(
        label: strings.upload,
        value: '${dashboardTraffic(traffic.up)}/s',
        foot: IrisHalftoneWave(
          values: upSamples,
          stroke: scheme.irisSlate,
          dotInk: scheme.irisSlate.withValues(alpha: 0.22),
          dashed: true,
        ),
      ),
      _TelemetryCell(
        label: strings.captureLive,
        value: '$active',
        onTap: () => ref
            .read(currentPageLabelProvider.notifier)
            .toPage(PageLabel.requests),
        foot: Align(
          alignment: AlignmentDirectional.bottomStart,
          child: Text(
            strings.connections,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
        ),
      ),
      _TelemetryCell(
        label: strings.totalTraffic,
        value: dashboardTraffic(total.up + total.down),
        onTap: () => showUsageSheet(context),
        foot: Align(
          alignment: AlignmentDirectional.bottomStart,
          child: Text(
            '${strings.runTime} · ${getTimeText(runTime)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context).toJetBrainsMono,
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final cells = _buildCells(context, ref);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 680;
        if (wide) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 22),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, cell) in cells.indexed) ...[
                    if (index > 0)
                      SizedBox(
                        width: 1,
                        child: ColoredBox(color: scheme.irisHairline),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: index == 0 ? 0 : 18,
                          right: index == cells.length - 1 ? 0 : 18,
                        ),
                        child: cell,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            spacing: 14,
            children: [
              Row(
                spacing: 16,
                children: [
                  Expanded(child: cells[0]),
                  Expanded(child: cells[1]),
                ],
              ),
              SizedBox(
                height: 1,
                child: ColoredBox(color: scheme.irisSubtleHairline),
              ),
              Row(
                spacing: 16,
                children: [
                  Expanded(child: cells[2]),
                  Expanded(child: cells[3]),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TelemetryCell extends StatelessWidget {
  const _TelemetryCell({
    required this.label,
    required this.value,
    required this.foot,
    this.onTap,
  });

  final String label;
  final String value;
  final Widget foot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DashboardText.label(context),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: IrisRollingDigits(
            value,
            style: AppTextStyle.title2.of(context, emphasized: true),
            unitStyle: DashboardText.label(context),
            duration: IrisMotion.expand,
            curve: IrisMotion.shift,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(height: 32, width: double.infinity, child: foot),
      ],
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
        curve: IrisMotion.enter,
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
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _QuotaTrackPainter(
                ratio: clamped,
                active: warn ? scheme.error : scheme.onSurface,
                track: scheme.irisHairline,
              ),
            ),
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
