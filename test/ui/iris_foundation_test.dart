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
    test(
      'extracts region flags, strips decorative emoji and keeps semantics',
      () {
        final sg = parseIrisLabel('🇸🇬 新加坡 aws 1Gbps');
        expect(sg.region, 'SG');
        expect(sg.regions, ['SG']);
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

        final warning = parseIrisLabel('⚠️ 香港 维护中');
        expect(warning.text, '⚠️ 香港 维护中');

        final keycap = parseIrisLabel('🇭🇰 香港 2️⃣x');
        expect(keycap.regions, ['HK']);
        expect(keycap.text, '香港 2️⃣x');

        final freeTag = parseIrisLabel('🆓 🇸🇬 新加坡');
        expect(freeTag.regions, ['SG']);
        expect(freeTag.text, '🆓 新加坡');

        final multiFlag = parseIrisLabel('🇭🇰🇺🇸 港美专线');
        expect(multiFlag.regions, ['HK', 'US']);
        expect(multiFlag.text, '港美专线');

        final relayFlag = parseIrisLabel('🇭🇰➡️🇺🇸 港美中转');
        expect(relayFlag.regions, ['HK', 'US']);
        expect(relayFlag.text, '➡️ 港美中转');
      },
    );

    test(
      'preserves raw name on empty or colliding stripped labels and distinguishes regions',
      () {
        final emojiOnly = parseIrisLabel('🏡🔗');
        expect(emojiOnly.text, '🏡🔗');
        expect(emojiOnly.fallbackToRaw, isTrue);

        final resolved = resolveIrisLabels([
          '🚀 香港 01',
          '🏠 香港 01',
          '🇭🇰 专线 01',
          '🇸🇬 专线 01',
          '🇭🇰🇺🇸 港美专线',
        ]);
        expect(resolved['🚀 香港 01']!.text, '🚀 香港 01');
        expect(resolved['🚀 香港 01']!.fallbackToRaw, isTrue);
        expect(resolved['🏠 香港 01']!.text, '🏠 香港 01');
        expect(resolved['🏠 香港 01']!.fallbackToRaw, isTrue);

        expect(resolved['🇭🇰 专线 01']!.regions, ['HK']);
        expect(resolved['🇭🇰 专线 01']!.text, '专线 01');
        expect(resolved['🇭🇰 专线 01']!.fallbackToRaw, isFalse);
        expect(resolved['🇸🇬 专线 01']!.regions, ['SG']);
        expect(resolved['🇸🇬 专线 01']!.text, '专线 01');
        expect(resolved['🇸🇬 专线 01']!.fallbackToRaw, isFalse);

        expect(resolved['🇭🇰🇺🇸 港美专线']!.regions, ['HK', 'US']);
        expect(resolved['🇭🇰🇺🇸 港美专线']!.text, '港美专线');
      },
    );

    testWidgets(
      'renders multi-flag badges and keeps region prefix when badge hidden',
      (tester) async {
        final resolved = resolveIrisLabels([
          '🇭🇰🇺🇸 港美专线',
          '🇭🇰 专线 01',
          '🇸🇬 专线 01',
        ]);
        await tester.pumpWidget(
          TestApp(
            child: Column(
              children: [
                IrisNameText(
                  '🇭🇰🇺🇸 港美专线',
                  resolved: resolved['🇭🇰🇺🇸 港美专线'],
                ),
                IrisNameText(
                  '🇭🇰 专线 01',
                  resolved: resolved['🇭🇰 专线 01'],
                  showBadge: false,
                ),
                IrisNameText(
                  '🇸🇬 专线 01',
                  resolved: resolved['🇸🇬 专线 01'],
                  showBadge: false,
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(IrisRegionBadge), findsNWidgets(2));
        expect(find.text('HK'), findsOneWidget);
        expect(find.text('US'), findsOneWidget);
        expect(find.text('港美专线'), findsOneWidget);
        expect(find.text('HK 专线 01'), findsOneWidget);
        expect(find.text('SG 专线 01'), findsOneWidget);
      },
    );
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
