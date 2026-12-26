import 'dart:math' as math;
import 'dart:ui' show PathMetric, PointMode;

import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

import '../iris_motion.dart';

Offset _project(double lon, double lat) {
  final sine = math.sin(lat * math.pi / 180);
  return Offset(
    380 + (((lon + 42) % 360) / 350 - .5) * 736 * (1 - .11 * sine * sine),
    24 + (78 - lat) / 132 * 260,
  );
}

const _land = [
  '...............................................................................',
  '...........................................................................x...',
  '................................................x..........................x...',
  '.................................................x.........................xx..',
  '.........................................xxx...............................xx..',
  '.............xxx....................xxxxxxxx...............................xx..',
  '.............xxxx..................xxxxxxxxx...............................xxx.',
  '.............xxxxx..x...............xxxxxxxx...............................xxx.',
  '.............xxxxx..x................xxxxxx................................xxx.',
  '.............xxxxx..x..................xx..................................xxxx',
  '............xxxxxxx.......................x...............................xxxxx',
  '............xxxxxxx......................x...............................xxxxxx',
  '............xxxxxxxx............x.xx.....................................xxxxxx',
  '............xxxxxxxx...........xx..x......................................xxxxx',
  '.......xxxxxxxxxxxxxx................x....................................xxxx.',
  '......xxxxxxxxxxxxx........x....xx...x.........................................',
  '......xxxxxxxxxxxxxxxx....xxx..xxx...x..............................xxx........',
  '......xxxxxxxxxxxxxxxx....xxxxxxxxx...............................xxx..........',
  '.......xxxxxxxxxxxxxxx.xxxxxxxxxxxxxx............................xxxx..........',
  '.......xxxxxxxxxx.xxxxxxxxxxxxxxxxxxx............................xxxxxxx.......',
  '........xxxx......xxxxxxxxxxxxxxxxxxx...........................xxxxxxxxxx.....',
  '........xx....x.xxxxxxxxxxxxxxxxxxxxx.x........................xxxxxxxxxxxx....',
  '........xxx..xxxxxxxxxxxxxxxxxxxxxxxxxxx.x.....................xxxxxxxxxxxxx...',
  '.........xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx......................xxxxxxxxxxxxxxx.',
  '........xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.....................xxxxxxxxxxxxxxx..',
  '........x...xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx...............xxxxxxxxxxxx......',
  '...........xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx......xxxx.xxxxxxxxxxxxx.......',
  'x...........xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx...xxxxxxxxxxxxxxxxx.........',
  'xxx..........xxxxxx..xxxxxxxxxxxxxxxxxxxxxxxxxxx.......xxxxxxxxxxx.............',
  'xxxx.....................xxxxxxxxxxxxxx........................................',
];

List<Offset> _dots(bool bright) => [
  for (final (j, row) in _land.indexed)
    for (var i = 0; i < row.length; i++)
      if (row[i] == 'x' &&
          (math.sin((-40 + i * 4.4) * .08 + (-52 + j * 4.3) * .1) > .25) ==
              bright)
        _project(-40 + i * 4.4, -52 + j * 4.3),
];

final _dimDots = _dots(false);
final _brightDots = _dots(true);
final _origin = _project(121.5, 31.2);

final _countryAnchors = <String, Offset>{
  'HK': _project(114.2, 22.3),
  'TW': _project(121.5, 25),
  'JP': _project(139.7, 35.7),
  'SG': _project(103.8, 1.3),
  'PH': _project(121.0, 14.6),
  'KR': _project(127, 37.6),
  'US': _project(-98.5, 39.8),
  'CA': _project(-106.3, 56.1),
  'GB': _project(-1.5, 52.8),
  'DE': _project(10.4, 51.1),
  'FR': _project(2.2, 46.6),
  'NL': _project(5.3, 52.1),
  'AU': _project(133.8, -25.3),
  'IN': _project(78.9, 21.1),
  'RU': _project(60.0, 58.0),
  'MY': _project(101.9, 4.2),
  'TH': _project(100.9, 15.8),
  'VN': _project(106.7, 14.1),
  'BR': _project(-51.9, -14.2),
};

String? irisDestinationLabelOf(String? country, {String? city}) {
  final upperCountry = country?.trim().toUpperCase();
  if (upperCountry == null || upperCountry.isEmpty) return null;
  final cleanCity = city?.trim();
  if (cleanCity != null && cleanCity.isNotEmpty) {
    return '$upperCountry·${cleanCity.toUpperCase()}';
  }
  return upperCountry;
}

class IrisMap extends StatefulWidget {
  const IrisMap({
    super.key,
    required this.ink,
    required this.node,
    required this.country,
    this.city,
    this.beat = 0,
    this.embedded = false,
    this.hudText,
    this.originTag = 'LOCAL',
    this.destTag,
  });

  final Color ink;
  final String? node;
  final String? country;
  final String? city;
  final int beat;
  final bool embedded;
  final String? hudText;
  final String originTag;
  final String? destTag;

  @override
  State<IrisMap> createState() => _IrisMapState();
}

class _IrisMapState extends State<IrisMap> with TickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this);
  late final _flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );
  PathMetric? _arc;
  Offset? _destPoint;
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduce != context.disableAnimations || _arc == null) {
      _reduce = context.disableAnimations;
      _update();
    }
  }

  @override
  void didUpdateWidget(IrisMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node || oldWidget.country != widget.country) {
      _update();
    } else if (widget.beat != oldWidget.beat &&
        !_reduce &&
        _arc != null &&
        !_flow.isAnimating) {
      _flow.repeat(count: 2);
    }
  }

  void _update() {
    _motion.stop();
    _flow.reset();
    final key = widget.country?.trim().toUpperCase();
    final end = widget.node == null || key == null
        ? null
        : _countryAnchors[key];
    _arc = null;
    _destPoint = end;
    if (end == null) return;
    final lift = ((end - _origin).distance * .28).clamp(26.0, 96.0);
    final path = Path()
      ..moveTo(_origin.dx, _origin.dy)
      ..quadraticBezierTo(
        (_origin.dx + end.dx) / 2,
        math.max(16.0, math.min(_origin.dy, end.dy) - lift),
        end.dx,
        end.dy,
      );
    final arc = _arc = path.computeMetrics().first;
    if (_reduce) {
      _motion.value = 1;
    } else {
      _motion.duration = Duration(
        milliseconds: IrisMotion.arc(arc.length).inMilliseconds.clamp(260, 380),
      );
      _motion.forward(from: 0).then((_) {
        if (mounted && !_reduce) _flow.repeat(count: 2);
      });
    }
  }

  @override
  void dispose() {
    _flow.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final resolvedDest =
        widget.destTag ??
        irisDestinationLabelOf(widget.country, city: widget.city);
    final hud =
        widget.hudText ??
        (widget.node != null && resolvedDest != null
            ? '${widget.originTag} -> $resolvedDest'
            : widget.originTag);
    return AspectRatio(
      aspectRatio: 760 / 320,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sx = constraints.maxWidth / 760;
          final sy = constraints.maxHeight / 320;
          final originPos = Offset(_origin.dx * sx, _origin.dy * sy);
          final destPos = _destPoint == null
              ? null
              : Offset(_destPoint!.dx * sx, _destPoint!.dy * sy);
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: _Land(widget.ink))),
              if (_arc case final arc?)
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _Arc(widget.ink, arc, _motion, _flow),
                  ),
                ),
              Positioned(
                top: 6,
                right: 6,
                child: _MapHudChip(text: hud, scheme: scheme),
              ),
              if (destPos != null &&
                  resolvedDest != null &&
                  constraints.maxHeight >= 85) ...[
                if (!widget.embedded)
                  _MapPinTag(
                    anchor: originPos,
                    maxSize: constraints.biggest,
                    label: widget.originTag,
                    above: true,
                  ),
                _MapPinTag(
                  anchor: destPos,
                  maxSize: constraints.biggest,
                  label: resolvedDest,
                  above: false,
                  emphasized: true,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MapHudChip extends StatelessWidget {
  const _MapHudChip({required this.text, required this.scheme});

  final String text;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(scheme).withValues(alpha: 0.9),
        shape: AppShape.xs.copyWith(
          side: BorderSide(color: scheme.outlineVariant, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          text,
          maxLines: 1,
          style: AppTextStyle.caption2
              .of(context, emphasized: true)
              .toJetBrainsMono
              .copyWith(color: scheme.onSurface, letterSpacing: 0.4),
        ),
      ),
    );
  }
}

class _MapPinTag extends StatelessWidget {
  const _MapPinTag({
    required this.anchor,
    required this.maxSize,
    required this.label,
    required this.above,
    this.emphasized = false,
  });

  final Offset anchor;
  final Size maxSize;
  final String label;
  final bool above;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final left = (anchor.dx + 8)
        .clamp(4.0, math.max(4.0, maxSize.width - 76))
        .toDouble();
    final top = (anchor.dy + (above ? -22 : 10))
        .clamp(4.0, math.max(4.0, maxSize.height - 22))
        .toDouble();
    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: emphasized
                ? scheme.primary
                : SurfaceLevel.card.colorOf(scheme).withValues(alpha: 0.92),
            shape: AppShape.xs.copyWith(
              side: BorderSide(
                color: emphasized ? scheme.primary : scheme.outlineVariant,
                width: 1,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            child: Text(
              label,
              maxLines: 1,
              style: AppTextStyle.caption2
                  .of(context, emphasized: true)
                  .toJetBrainsMono
                  .copyWith(
                    color: emphasized ? scheme.onPrimary : scheme.onSurface,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Land extends CustomPainter {
  const _Land(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 760, size.height / 320);
    final paint = Paint()..color = ink.withValues(alpha: .08);
    for (var x = 20.0; x < 760; x += 60) {
      canvas.drawLine(Offset(x, 0), Offset(x, 320), paint);
    }
    for (var y = 30.0; y < 320; y += 60) {
      canvas.drawLine(Offset(0, y), Offset(760, y), paint);
    }
    paint
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.8
      ..color = ink.withValues(alpha: .22);
    canvas.drawPoints(PointMode.points, _dimDots, paint);
    canvas.drawPoints(
      PointMode.points,
      _brightDots,
      paint..color = ink.withValues(alpha: .42),
    );
  }

  @override
  bool shouldRepaint(_Land oldDelegate) => ink != oldDelegate.ink;
}

class _Arc extends CustomPainter {
  _Arc(this.ink, this.arc, this.motion, this.flow)
    : super(repaint: Listenable.merge([motion, flow]));
  final Animation<double> flow;
  final Color ink;
  final PathMetric arc;
  final Animation<double> motion;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 760, size.height / 320);
    final length = arc.length * IrisMotion.trace.transform(motion.value);
    final paint = Paint()
      ..color = ink
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;
    paint.strokeCap = StrokeCap.round;
    for (var start = flow.value * 48 - 48; start < length; start += 16) {
      if (start + 9 > 0) {
        canvas.drawPath(
          arc.extractPath(math.max(0, start), math.min(length, start + 9)),
          paint,
        );
      }
    }
    final tip = arc.getTangentForOffset(length)?.position;
    if (tip == null) return;
    if (motion.isCompleted) {
      for (final offset in [0.0, .5]) {
        final phase = (flow.value + offset) % 1;
        canvas.drawCircle(
          tip,
          7 + phase * 24,
          Paint()
            ..color = ink.withValues(alpha: .55 * (1 - phase))
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
      }
    }
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(_origin, 3.2, paint);
    canvas.drawCircle(tip, 3.6, paint);
  }

  @override
  bool shouldRepaint(_Arc oldDelegate) =>
      ink != oldDelegate.ink || arc != oldDelegate.arc;
}
