import 'dart:io';
import 'dart:ui' as ui;

import 'package:fl_clash/common/constant.dart';
import 'package:flutter_test/flutter_test.dart';

String _androidAttribute(String source, String element, String attribute) {
  final elementTag = RegExp('<$element\\b[^>]*>').firstMatch(source)!.group(0)!;
  return RegExp(
    'android:$attribute="([^"]+)"',
  ).firstMatch(elementTag)!.group(1)!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TV launcher icons meet density-specific minimum sizes', () async {
    const expectedSizes = {
      'mdpi': 80,
      'hdpi': 120,
      'xhdpi': 160,
      'xxhdpi': 240,
      'xxxhdpi': 320,
    };

    for (final MapEntry(key: density, value: size) in expectedSizes.entries) {
      final file = File(
        'android/app/src/main/res/'
        'mipmap-television-$density/ic_launcher.webp',
      );
      expect(file.existsSync(), isTrue, reason: 'missing ${file.path}');

      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      final frame = await codec.getNextFrame();
      expect(
        (frame.image.width, frame.image.height),
        (size, size),
        reason: file.path,
      );
      frame.image.dispose();
      codec.dispose();
    }
  });

  test('TV adaptive launcher icon stays centered in the safe zone', () {
    final adaptiveIcon = _resource('mipmap-television-anydpi-v26/ic_launcher');
    expect(
      _androidAttribute(adaptiveIcon, 'foreground', 'drawable'),
      '@drawable/ic_launcher_foreground_tv',
    );
    expect(
      _androidAttribute(adaptiveIcon, 'background', 'drawable'),
      '@drawable/ic_launcher_plate',
    );

    final glyph = _irisBounds('ic_launcher_foreground_tv', 108);
    const safeZone = ui.Rect.fromLTWH(18, 18, 72, 72);

    expect(glyph.left, greaterThanOrEqualTo(safeZone.left));
    expect(glyph.top, greaterThanOrEqualTo(safeZone.top));
    expect(glyph.right, lessThanOrEqualTo(safeZone.right));
    expect(glyph.bottom, lessThanOrEqualTo(safeZone.bottom));
    expect(glyph.center.dx, closeTo(safeZone.center.dx, 0.5));
    expect(glyph.center.dy, closeTo(safeZone.center.dy, 0.5));
    expect(glyph.height, closeTo(64.8, 0.5));
  });

  test('phone adaptive launcher glyph stays centered at its size', () {
    final icon = _resource('mipmap-anydpi-v26/ic_launcher');
    expect(
      _androidAttribute(icon, 'foreground', 'drawable'),
      '@drawable/ic_launcher_foreground',
    );
    expect(
      _androidAttribute(icon, 'background', 'drawable'),
      '@drawable/ic_launcher_plate',
    );
    final glyph = _irisBounds('ic_launcher_foreground', 108);
    expect(glyph.center.dx, closeTo(54, 0.5));
    expect(glyph.center.dy, closeTo(54, 0.5));
    expect(glyph.height, closeTo(64.8, 0.5));
    expect(glyph.width / 2, lessThanOrEqualTo(33));
  });

  test('the plate and seven vector paths match the Iris master', () {
    final master = File(
      'assets_source/images/icon/iris.svg',
    ).readAsStringSync();
    final paths = RegExp(
      r'<path(?: fill="([^"]+)")?[^>]* d="([^"]+)"',
    ).allMatches(master).toList();
    expect(paths, hasLength(8));
    expect(paths.first[1], '#161616');
    expect(
      _androidAttribute(
        _resource('drawable/ic_launcher_plate'),
        'solid',
        'color',
      ),
      '@color/ic_launcher_background',
    );
    expect(
      _resource('values/ic_launcher_background'),
      contains('name="ic_launcher_background">#161616</color>'),
    );
    final vector = _resource('drawable/ic_launcher_glyph');
    final defaultFill = RegExp(
      r'<svg[^>]* fill="([^"]+)"',
    ).firstMatch(master)![1]!;
    expect(
      [
        for (final path in RegExp(r'<path\b[^>]*>').allMatches(vector))
          (
            _androidAttribute(path[0]!, 'path', 'fillColor'),
            _androidAttribute(path[0]!, 'path', 'pathData'),
          ),
      ],
      [for (final path in paths.skip(1)) (path[1] ?? defaultFill, path[2])],
    );
  });

  test('the splash screen draws only the vector glyph', () {
    for (final styles in ['values-v27', 'values-night-v27']) {
      final source = _resource('$styles/styles');
      expect(
        RegExp(
          r'name="android:windowSplashScreenAnimatedIcon"[^>]*>([^<]+)<',
        ).firstMatch(source)![1],
        '@drawable/ic_splash',
        reason: styles,
      );
      expect(source, contains('>@color/ic_launcher_background</item>'));
    }

    // An unplated splash icon is 288 dp and must fit a centered 192 dp circle.
    final glyph = _irisBounds('ic_splash', 288);
    expect(glyph.center.dx, closeTo(144, 0.5));
    expect(glyph.center.dy, closeTo(144, 0.5));
    expect(glyph.height, closeTo(64.8 / 108 * 288, 0.5));
    expect(glyph.width / 2, lessThanOrEqualTo(96));
  });

  test('launcher shortcuts sit on the default primary color', () {
    final color = RegExp(
      r'<color name="shortcut_background">#([0-9A-F]{6})</color>',
    ).firstMatch(_resource('values/colors'))![1]!;
    expect(int.parse('FF$color', radix: 16), defaultPrimaryColor);
    for (final action in ['start', 'stop', 'toggle']) {
      final circle = RegExp(
        r'<path\b[^>]*>',
      ).firstMatch(_resource('drawable/ic_shortcut_$action'))![0]!;
      expect(
        _androidAttribute(circle, 'path', 'fillColor'),
        '@color/shortcut_background',
        reason: action,
      );
    }
  });
}

const _res = 'android/app/src/main/res';

String _resource(String name) => File('$_res/$name.xml').readAsStringSync();

ui.Rect _irisBounds(String drawable, double canvas) {
  final source = _resource('drawable/$drawable');
  expect(
    _androidAttribute(source, 'inset', 'drawable'),
    '@drawable/ic_launcher_glyph',
  );
  expect(_androidAttribute(source, 'inset', 'inset'), '0dp');
  final vector = _resource('drawable/ic_launcher_glyph');
  expect(vector, startsWith('<vector'));
  expect(vector, isNot(contains('<group')));
  expect(vector, isNot(contains('stroke')));
  expect(_androidAttribute(vector, 'vector', 'viewportWidth'), '960');
  expect(_androidAttribute(vector, 'vector', 'viewportHeight'), '960');

  // The outer three-quarter arc runs from twelve to three via the left rim.
  final arc = RegExp(
    r'android:pathData="M(\d+) (\d+) A(\d+) (\d+) 0 1 0 (\d+) (\d+) A',
  ).firstMatch(vector)!;
  double dp(int index) => double.parse(arc[index]!) * canvas / 960;
  final center = ui.Offset(dp(1), dp(6));
  final radius = dp(3);
  expect(dp(4), radius);
  expect(dp(2), closeTo(center.dy - radius, 0.001));
  expect(dp(5), closeTo(center.dx + radius, 0.001));
  return ui.Rect.fromCircle(center: center, radius: radius);
}
