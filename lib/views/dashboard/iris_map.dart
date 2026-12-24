import 'dart:math' as math;
import 'dart:ui' show PathMetric, PointMode;

import 'package:flutter/widgets.dart';

import '../iris_motion.dart';

Offset _project(double lon, double lat) {
  final sine = math.sin(lat * math.pi / 180);
  return Offset(
    380 + (((lon + 42) % 360) / 350 - .5) * 736 * (1 - .11 * sine * sine),
    24 + (78 - lat) / 132 * 260,
  );
}

// Land samples in 4.4° longitude steps, south to north at 4.3° intervals.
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

final _cities = <String, Offset>{
  'HK': _project(114.2, 22.3),
  'TW': _project(121.5, 25),
  'JP': _project(139.7, 35.7),
  'SG': _project(103.8, 1.3),
  'KR': _project(127, 37.6),
  'US': _project(-118.2, 34),
  'CA': _project(-123, 49.3),
  'GB': _project(-.1, 51.5),
  'DE': _project(8.7, 50),
  'FR': _project(2.4, 48.9),
  'NL': _project(4.9, 52.4),
  'AU': _project(151, -34),
  'IN': _project(72.9, 19),
  'RU': _project(37.6, 55.8),
  'MY': _project(101.7, 3.1),
  'TH': _project(100.5, 13.8),
  'VN': _project(106.7, 10.8),
  'BR': _project(-46.6, -23.5),
};

class IrisMap extends StatefulWidget {
  const IrisMap({
    super.key,
    required this.ink,
    required this.node,
    required this.country,
  });
  final Color ink;
  final String? node;
  final String? country;

  @override
  State<IrisMap> createState() => _IrisMapState();
}

class _IrisMapState extends State<IrisMap> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this);
  PathMetric? _arc;
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    _update();
  }

  @override
  void didUpdateWidget(IrisMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node || oldWidget.country != widget.country) {
      _update();
    }
  }

  void _update() {
    _motion.stop();
    final end = widget.node == null ? null : _cities[widget.country];
    _arc = null;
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
        milliseconds: (200 + arc.length * .5).clamp(200, 400).round(),
      );
      _motion.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 760 / 300,
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _Land(widget.ink))),
        if (_arc case final arc?)
          RepaintBoundary(
            child: CustomPaint(painter: _Arc(widget.ink, arc, _motion)),
          ),
      ],
    ),
  );
}

class _Land extends CustomPainter {
  const _Land(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 760, size.height / 300);
    final paint = Paint()..color = ink.withValues(alpha: .085);
    for (var x = 20.0; x < 760; x += 60) {
      canvas.drawLine(Offset(x, 0), Offset(x, 300), paint);
    }
    for (var y = 30.0; y < 300; y += 60) {
      canvas.drawLine(Offset(0, y), Offset(760, y), paint);
    }
    paint
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = ink.withValues(alpha: .24);
    canvas.drawPoints(PointMode.points, _dimDots, paint);
    canvas.drawPoints(
      PointMode.points,
      _brightDots,
      paint..color = ink.withValues(alpha: .44),
    );
  }

  @override
  bool shouldRepaint(_Land oldDelegate) => ink != oldDelegate.ink;
}

class _Arc extends CustomPainter {
  _Arc(this.ink, this.arc, this.motion) : super(repaint: motion);
  final Color ink;
  final PathMetric arc;
  final Animation<double> motion;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 760, size.height / 300);
    final length = arc.length * IrisMotion.enter.transform(motion.value);
    final paint = Paint()
      ..color = ink
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke;
    canvas.drawPath(arc.extractPath(0, length), paint);
    final tip = arc.getTangentForOffset(length)?.position;
    if (tip == null) return;
    canvas.drawCircle(tip, 10, paint..strokeWidth = 1.5);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(_origin, 4, paint);
    canvas.drawCircle(tip, 5, paint);
  }

  @override
  bool shouldRepaint(_Arc oldDelegate) =>
      ink != oldDelegate.ink || arc != oldDelegate.arc;
}
