import 'dart:math' as math;

import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  group('Iris label pipeline', () {
    test('extracts region flags and strips decorative emoji', () {
      final sg = parseIrisLabel('🇸🇬 新加坡 aws 1Gbps');
      expect(sg.region, 'SG');
      expect(sg.text, '新加坡 aws 1Gbps');

      final hk = parseIrisLabel('🇭🇰 香港 伪装住宅');
      expect(hk.region, 'HK');
      expect(hk.text, '香港 伪装住宅');

      final group = parseIrisLabel('🖥️ 日常使用');
      expect(group.region, isNull);
      expect(group.text, '日常使用');

      final telegram = parseIrisLabel('📨 Telegram');
      expect(telegram.region, isNull);
      expect(telegram.text, 'Telegram');
    });

    test('preserves raw name when stripped result is empty or collides', () {
      final emojiOnly = parseIrisLabel('🏡🔗');
      expect(emojiOnly.text, '🏡🔗');

      final resolved = resolveIrisLabels([
        '🖥️ 核心线路',
        '🔗 核心线路',
        '🇸🇬 新加坡 01',
      ]);
      expect(resolved['🖥️ 核心线路']!.text, '🖥️ 核心线路');
      expect(resolved['🔗 核心线路']!.text, '🔗 核心线路');
      expect(resolved['🇸🇬 新加坡 01']!.region, 'SG');
      expect(resolved['🇸🇬 新加坡 01']!.text, '新加坡 01');
    });
  });

  group('Iris grayscale & contrast discipline', () {
    for (final brightness in Brightness.values) {
      test('selected foregrounds meet WCAG AA 4.5:1 in $brightness', () {
        final scheme = irisScheme(
          seededColorScheme(
            seedColor: const Color(0xFF03A9F4),
            brightness: brightness,
          ),
        );
        final bg = scheme.irisSelectedBg;
        expect(
          _contrastRatio(bg, scheme.irisSelectedFg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(bg, scheme.irisSelectedSecondaryFg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(bg, scheme.irisSelectedWarningFg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(bg, scheme.irisSelectedErrorFg),
          greaterThanOrEqualTo(4.5),
        );
        expect(scheme.delayColor(66), scheme.onSurface);
        expect(scheme.delayColor(320), scheme.onSurfaceVariant);
        expect(scheme.delayColor(650), scheme.warningFill);
        expect(scheme.delayColor(-1), scheme.error);
        expect(scheme.delayColor(66, inverted: true), scheme.irisSelectedFg);
        expect(
          scheme.delayColor(320, inverted: true),
          scheme.irisSelectedSecondaryFg,
        );
        expect(
          scheme.delayColor(-1, inverted: true),
          scheme.irisSelectedErrorFg,
        );
      });
    }
  });

  testWidgets('IrisRollingDigits transitions digits and units cleanly', (
    tester,
  ) async {
    Future<void> pumpValue(
      String value, {
      bool disableAnimations = false,
    }) async {
      await tester.pumpWidget(
        TestApp(
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: Center(child: IrisRollingDigits(value)),
          ),
        ),
      );
    }

    await pumpValue('9');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('9'), findsOneWidget);

    await pumpValue('10');
    await tester.pump(const Duration(milliseconds: 110));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('10'), findsOneWidget);

    await pumpValue('99');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('99'), findsOneWidget);

    await pumpValue('1.2 MB/s');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('1.2 MB/s'), findsOneWidget);

    await pumpValue('46', disableAnimations: true);
    await tester.pump();
    expect(find.bySemanticsLabel('46'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'IrisTopNavBar stays operable on narrow widths and high text scale',
    (tester) async {
      var selected = 0;
      const destinations = [
        IrisTopNavDestination(label: 'Overview', glyph: AppGlyphs.dashboard),
        IrisTopNavDestination(label: 'Nodes', glyph: AppGlyphs.proxies),
        IrisTopNavDestination(
          label: 'Connections',
          glyph: AppGlyphs.connections,
        ),
        IrisTopNavDestination(
          label: 'Settings',
          glyph: AppGlyphs.settings,
          badgeAlert: true,
        ),
      ];

      for (final (width, scale) in [(1280.0, 1.0), (620.0, 1.5)]) {
        tester.view.physicalSize = Size(width, 400);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          TestApp(
            child: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 400),
                textScaler: TextScaler.linear(scale),
              ),
              child: StatefulBuilder(
                builder: (context, setState) => Align(
                  alignment: Alignment.topCenter,
                  child: IrisTopNavBar(
                    brandTitle: 'IrisClash',
                    running: true,
                    destinations: destinations,
                    selectedIndex: selected,
                    onSelected: (index) => setState(() => selected = index),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Nodes'));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(
          tester.takeException(),
          isNull,
          reason: 'width=$width scale=$scale',
        );
      }
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    },
  );
}
