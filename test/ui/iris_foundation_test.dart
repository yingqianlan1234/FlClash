import 'dart:math' as math;

import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/manager/window_manager.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_motion.dart';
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
  testWidgets(
    'disclosure reverses at its visible height and releases closed content',
    (tester) async {
      const content = ValueKey('body');
      Future<void> show(bool open, {bool reduce = false}) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Center(
            child: IrisDisclosure(
              open: open,
              child: const SizedBox(key: content, width: 120, height: 100),
            ),
          ),
        ),
      );
      double height() => tester.getSize(find.byType(IrisDisclosure)).height;
      await show(true);
      expect(height(), 100);
      await show(false);
      await tester.pump();
      await tester.pump(IrisMotion.leave ~/ 2);
      final halfway = height();
      expect(halfway, inExclusiveRange(0, 100));
      expect(find.byKey(content), findsOneWidget);
      await show(true);
      expect(height(), closeTo(halfway, 0.01));
      await tester.pumpAndSettle();
      expect(height(), 100);
      await show(false);
      await tester.pumpAndSettle();
      expect(height(), 0);
      expect(find.byKey(content), findsNothing);
      await show(true, reduce: true);
      expect(height(), 100);
      await show(false, reduce: true);
      expect(height(), 0);
      expect(find.byKey(content), findsNothing);
    },
  );

  testWidgets(
    'switch keeps only the latest target interactive and accessible',
    (tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);
      final taps = <String>[];
      Future<void> show(String name, {bool reduce = false}) =>
          tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduce),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Center(
                  child: IrisSwitcher(
                    child: GestureDetector(
                      key: ValueKey(name),
                      onTap: () => taps.add(name),
                      child: Text(name),
                    ),
                  ),
                ),
              ),
            ),
          );
      await show('one');
      await show('two');
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.bySemanticsLabel('one'), findsNothing);
      await tester.tap(find.text('two'));
      expect(taps, ['two']);
      await show('one');
      await tester.pumpAndSettle();
      expect(find.text('two'), findsNothing);
      final rect = tester.getRect(find.text('one'));
      await show('two', reduce: true);
      await show('one', reduce: true);
      expect(find.text('two'), findsNothing);
      expect(tester.getRect(find.text('one')), rect);
      expect(tester.takeException(), isNull);
    },
  );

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

    test('preserves raw name on empty or colliding stripped labels and distinguishes regions', () {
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
    });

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

  testWidgets(
    'IrisRollingDigits keeps clipped non-overlapping slots across rapid updates',
    (tester) async {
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

      void expectCleanSettledLayout(String expected) {
        expect(find.bySemanticsLabel(expected), findsOneWidget);
        final parts = expected.split(' ');
        final expectedSlots = parts.first.length;
        final slots = find.descendant(
          of: find.byType(IrisRollingDigits),
          matching: find.byType(ClipRect),
        );
        expect(slots, findsNWidgets(expectedSlots));
        final rects = <Rect>[];
        final buffer = StringBuffer();
        for (var i = 0; i < expectedSlots; i++) {
          final texts = find.descendant(
            of: slots.at(i),
            matching: find.byType(Text),
          );
          expect(texts, findsOneWidget);
          buffer.write(tester.widget<Text>(texts).data);
          rects.add(tester.getRect(slots.at(i)));
        }
        expect(buffer.toString(), parts.first);
        for (var i = 1; i < rects.length; i++) {
          expect(rects[i - 1].right, lessThanOrEqualTo(rects[i].left + 0.5));
        }
        if (parts.length > 1) {
          final unitText = parts.sublist(1).join(' ');
          final unitRect = tester.getRect(find.text(unitText));
          expect(rects.last.right, lessThanOrEqualTo(unitRect.left + 0.5));
        }
      }

      for (final value in const ['9', '10', '99', '100', '99', '1.2 MB/s']) {
        await pumpValue(value);
        await tester.pump(const Duration(milliseconds: 90));
        await tester.pumpAndSettle();
        expectCleanSettledLayout(value);
      }

      // Rapid back-to-back updates without waiting for previous transitions.
      for (final value in const ['98', '99', '100', '101', '99']) {
        await pumpValue(value);
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pumpAndSettle();
      expectCleanSettledLayout('99');

      await pumpValue('46', disableAnimations: true);
      await tester.pump();
      expectCleanSettledLayout('46');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'IrisTopNavBar and full WindowHeaderBar keep rightmost nav item and caption actions operable at 620dp 1.5x',
    (tester) async {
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

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final (width, scale) in [(1280.0, 1.0), (620.0, 1.5)]) {
        var selected = 0;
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
        final bar = tester.getRect(find.byType(IrisTopNavBar));
        expect(bar, Rect.fromLTWH(0, 0, width, irisTopNavHeight));
        final strip = tester.widget<IrisTopNavStrip>(
          find.byType(IrisTopNavStrip),
        );
        expect(strip.compact, width == 620);
        final labels = destinations
            .map((item) => tester.getRect(find.text(item.label)))
            .toList();
        expect(labels, hasLength(4));
        for (final (index, label) in labels.indexed) {
          expect(label.center.dy, bar.center.dy);
          if (index > 0)
            expect(label.left, greaterThan(labels[index - 1].right));
        }
        await tester.tap(find.text('Nodes'));
        await tester.pumpAndSettle();
        expect(selected, 1);

        await tester.ensureVisible(find.text('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(selected, 3);
        expect(
          tester.takeException(),
          isNull,
          reason: 'width=$width scale=$scale',
        );
      }

      // Full Windows header bar with brand, nav strip and caption buttons at 620dp 1.5x.
      var headerSelected = 0;
      var minimized = 0;
      var closed = 0;
      final captionState = ValueNotifier(const WindowCaptionState());
      addTearDown(captionState.dispose);

      tester.view.physicalSize = const Size(620, 400);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        TestApp(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(620, 400),
              textScaler: TextScaler.linear(1.5),
            ),
            child: StatefulBuilder(
              builder: (context, setState) => Align(
                alignment: Alignment.topCenter,
                child: WindowHeaderBar(
                  height: irisTopNavHeight,
                  onDragStart: () {},
                  leading: const IrisTopNavBrand(
                    title: 'IrisClash',
                    running: true,
                    compact: true,
                  ),
                  center: IrisTopNavStrip(
                    destinations: destinations,
                    selectedIndex: headerSelected,
                    compact: true,
                    onSelected: (index) =>
                        setState(() => headerSelected = index),
                  ),
                  actions: WindowHeaderActions(
                    state: captionState,
                    onPin: () {},
                    onMinimize: () => minimized++,
                    onMaximize: () {},
                    onClose: () => closed++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final stripRect = tester.getRect(find.byType(IrisTopNavStrip));
      final actionsRect = tester.getRect(find.byType(WindowHeaderActions));
      expect(actionsRect.center.dy, stripRect.center.dy);
      expect(actionsRect.height, irisTopNavHeight);
      expect(actionsRect.right, lessThanOrEqualTo(620.5));
      expect(stripRect.right, lessThanOrEqualTo(actionsRect.left + 0.5));

      await tester.ensureVisible(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pump();
      final strings = currentAppLocalizations;
      await tester.tap(find.byTooltip(strings.minimize));
      await tester.pumpAndSettle();
      expect(headerSelected, 3);
      expect(minimized, 1);
      expect(tester.getRect(find.byType(WindowHeaderActions)), actionsRect);
      await tester.tap(find.byTooltip(strings.minimize));
      await tester.tap(find.byTooltip(strings.close));
      await tester.pumpAndSettle();
      expect(minimized, 2);
      expect(closed, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
