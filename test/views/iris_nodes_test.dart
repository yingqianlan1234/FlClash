import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/pages/home.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/proxies/iris_nodes_matrix.dart';
import 'package:fl_clash/views/proxies/iris_node_frame.dart';
import 'package:fl_clash/views/proxies/iris_nodes_panel.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/glyph_finders.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

part 'iris_node_routes.dart';
part 'iris_node_fixture.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  registerNodeRoutes();
  testWidgets('desktop group index does not repeat group titles '
      'and browsing groups preserves selection', (tester) async {
    final (container, action, _) = await pumpNodes(tester);

    expect(find.text('日常使用'), findsOneWidget);
    expect(find.text('静态住宅IP'), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('SG'), findsWidgets);
    expect(find.text('AnyTLS'), findsWidgets);

    await tester.tap(find.text('静态住宅IP'));
    await tester.pumpAndSettle();

    expect(container.read(unfoldSetProvider), {'🖥️ 日常使用'});
    expect(
      container.read(currentProfileProvider)?.currentGroupName,
      '🖥️ 日常使用',
    );
    expect(action.proxyChanges, isEmpty);
    expect(find.text('原生住宅'), findsWidgets);
  });

  testWidgets('inline search updates test matched count and targets only '
      'matched proxies, and empty search can clear', (tester) async {
    final (_, action, _) = await pumpNodes(tester);
    final strings = currentAppLocalizations;

    expect(find.text(strings.testGroup), findsOneWidget);
    await tester.tap(find.text(strings.testGroup));
    await tester.pumpAndSettle();
    expect(action.testedGroups, ['🖥️ 日常使用']);

    if (find.byType(EditableText).evaluate().isEmpty) {
      await tester.tap(find.byKey(const ValueKey('node-search')));
      await tester.pumpAndSettle();
    }
    await tester.enterText(find.byType(EditableText), 'SG');
    await tester.pumpAndSettle();
    expect(find.text(strings.testMatched(1)), findsOneWidget);

    await tester.tap(find.text(strings.testMatched(1)));
    await tester.pumpAndSettle();
    expect(action.testedBatches, [
      ['🇸🇬 新加坡 aws 1Gbps'],
    ]);

    await tester.enterText(find.byType(EditableText), 'nonexistent');
    await tester.pumpAndSettle();
    expect(find.text(strings.clearFilter), findsOneWidget);

    await tester.tap(find.text(strings.clearFilter));
    await tester.pumpAndSettle();
    expect(find.text(strings.testGroup), findsOneWidget);
  });

  testWidgets(
    'pinning a node in computed group updates pin state and restore auto clears it',
    (tester) async {
      final (container, action, _) = await pumpNodes(
        tester,
        selectedMap: const {},
        unfoldSet: const {'🖥️ 日常使用'},
      );
      final strings = currentAppLocalizations;
      final groupSection = find.byKey(const ValueKey('node-group-🖥️ 日常使用'));
      final panel = find.byType(IrisNodesExpandedPanel);

      expect(
        find.descendant(of: groupSection, matching: find.text(strings.auto)),
        findsOneWidget,
      );
      expect(find.text(strings.restoreAuto), findsNothing);
      final hkCell = find.byKey(const ValueKey('🖥️ 日常使用.🇭🇰 香港 伪装住宅'));
      await tester.tap(hkCell);
      await tester.pumpAndSettle();

      expect(action.proxyChanges, [('🖥️ 日常使用', '🇭🇰 香港 伪装住宅')]);
      expect(
        find.descendant(of: hkCell, matching: find.byGlyph(AppGlyphs.pin)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: groupSection,
          matching: find.text(strings.pinnedGroup),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Semantics>(
              find.ancestor(
                of: find.text(strings.restoreAuto),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Semantics &&
                      w.properties.label == strings.restoreAuto,
                ),
              ),
            )
            .properties
            .enabled,
        isTrue,
      );

      await tester.tap(
        find.descendant(of: panel, matching: find.text(strings.restoreAuto)),
      );
      await tester.pumpAndSettle();

      expect(action.proxyChanges.last, ('🖥️ 日常使用', ''));
      expect(
        find.descendant(of: hkCell, matching: find.byGlyph(AppGlyphs.pin)),
        findsNothing,
      );
      expect(
        find.descendant(of: groupSection, matching: find.text(strings.auto)),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('exit-summary')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.checkInConnections));
      await tester.pumpAndSettle();
      expect(container.read(currentPageLabelProvider), PageLabel.requests);
    },
  );

  testWidgets(
    'residential group probes its own exit IP and renders region, IP and organization',
    (tester) async {
      final (container, _, ipProbe) = await pumpNodes(
        tester,
        selectedMap: const {
          '🖥️ 日常使用': '🇸🇬 新加坡 aws 1Gbps',
          '🏡 静态住宅IP': '🇸🇬 原生住宅',
        },
        ipQualities: const {
          '198.51.100.88': IpQuality(
            ip: '198.51.100.88',
            type: IpType.residential,
            reports: [],
            organization: 'StarHub Residential',
          ),
        },
      );
      final strings = currentAppLocalizations;

      await tester.tap(find.text('静态住宅IP'));
      await tester.pumpAndSettle();
      expect(container.read(unfoldSetProvider), {'🖥️ 日常使用'});

      final panel = find.byType(IrisNodesExpandedPanel);
      await tester.tap(find.byKey(const ValueKey('exit-summary')));
      await tester.pumpAndSettle();
      expect(ipProbe.refreshed, isEmpty);
      await tester.tap(
        find.descendant(
          of: panel,
          matching: find.text(strings.verifyOutboundIp),
        ),
      );
      await tester.pumpAndSettle();
      expect(ipProbe.refreshed, [
        ['🇸🇬 原生住宅'],
      ]);

      ipProbe.setEntries(const {
        '🇸🇬 原生住宅': ProbeEntry<IpInfo>(phase: ProbePhase.failed),
      });
      await tester.pumpAndSettle();
      expect(find.text(strings.serviceFailed), findsOneWidget);
      await tester.tap(find.text(strings.verifyOutboundIp));
      await tester.pumpAndSettle();
      expect(ipProbe.refreshed.length, 2);
      ipProbe.setEntries(const {
        '🇸🇬 原生住宅': ProbeEntry<IpInfo>(
          phase: ProbePhase.fresh,
          value: IpInfo(ip: '198.51.100.88', countryCode: 'SG'),
        ),
      });
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: panel, matching: find.text('198.51.100.88')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('StarHub Residential')),
        findsOneWidget,
      );
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      '$brightness selected node and group sign use contrasting ink on card surfaces',
      (tester) async {
        await pumpNodes(
          tester,
          brightness: brightness,
          delayMap: const {
            defaultTestUrl: {'🇸🇬 新加坡 aws 1Gbps': 48, '🇭🇰 香港 伪装住宅': 120},
          },
        );
        final scheme = irisScheme(
          seededColorScheme(
            seedColor: const Color(0xFF03A9F4),
            brightness: brightness,
          ),
        );

        Color surface(Finder owner) {
          final frame = find.descendant(
            of: owner,
            matching: find.byType(NodeFrame),
          );
          final box = tester.widget<DecoratedBox>(
            find
                .descendant(of: frame, matching: find.byType(DecoratedBox))
                .first,
          );
          return (box.decoration as ShapeDecoration).color!;
        }

        final groupSection = find.byKey(const ValueKey('node-group-🖥️ 日常使用'));
        final headerBg = surface(groupSection);
        expect(headerBg, SurfaceLevel.card.colorOf(scheme));
        final headerTitleColor = tester
            .widget<Text>(
              find.descendant(of: groupSection, matching: find.text('日常使用')),
            )
            .style!
            .color!;
        expect(headerTitleColor, scheme.onSurface);
        expect(
          _contrastRatio(headerBg, headerTitleColor),
          greaterThanOrEqualTo(4.5),
        );

        final selectedCell = find.byKey(
          const ValueKey('🖥️ 日常使用.🇸🇬 新加坡 aws 1Gbps'),
        );
        final cellBg = surface(selectedCell);
        expect(cellBg, SurfaceLevel.card.colorOf(scheme));

        final nameColor = tester
            .widget<Text>(
              find.descendant(
                of: selectedCell,
                matching: find.text('新加坡 aws 1Gbps'),
              ),
            )
            .style!
            .color!;
        final protoColor = tester
            .widget<Text>(
              find.descendant(of: selectedCell, matching: find.text('AnyTLS')),
            )
            .style!
            .color!;
        final delayColor = tester
            .widget<Text>(
              find.descendant(of: selectedCell, matching: find.text('48 ms')),
            )
            .style!
            .color!;
        expect(nameColor, scheme.onSurface);
        expect(protoColor, scheme.onSurfaceVariant);
        expect(delayColor, scheme.delayColor(48, inverted: false));
        expect(_contrastRatio(cellBg, nameColor), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(cellBg, protoColor), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(cellBg, delayColor), greaterThanOrEqualTo(4.5));

        final unselectedCell = find.byKey(
          const ValueKey('🖥️ 日常使用.🇭🇰 香港 伪装住宅'),
        );
        final unselectedBg = surface(unselectedCell);
        expect(
          _contrastRatio(cellBg, scheme.irisSlate),
          greaterThanOrEqualTo(3),
        );
        expect(
          _contrastRatio(scheme.surfaceContainerHigh, scheme.onSurface),
          greaterThanOrEqualTo(4.5),
        );
        expect(unselectedBg, SurfaceLevel.card.colorOf(scheme));
      },
    );
  }
  testWidgets(
    'bridge sits outside three physical columns and index stays stable',
    (tester) async {
      await pumpNodes(tester);
      final matrix = find.byType(IrisNodesHairlineMatrix);
      final matrixRect = tester.getRect(
        find.byKey(const ValueKey('🖥️ 日常使用.🇭🇰 香港 伪装住宅')),
      );
      final firstCellRect = tester.getRect(
        find.byKey(const ValueKey('target-备用连接')),
      );
      final thirdCellRect = tester.getRect(
        find.byKey(const ValueKey('🖥️ 日常使用.🇯🇵 东京 aws 1Gbps')),
      );
      final fourthCellRect = tester.getRect(
        find.byKey(const ValueKey('🖥️ 日常使用.🇸🇬 新加坡 aws 1Gbps')),
      );

      expect(firstCellRect.top, greaterThan(matrixRect.bottom));
      expect(thirdCellRect.top, fourthCellRect.top);
      expect(thirdCellRect.right, lessThan(fourthCellRect.left));
      expect(matrixRect.height, thirdCellRect.height);
      expect(
        tester.getRect(find.text('日常使用')).right,
        lessThan(matrixRect.left),
      );
      expect(
        find.descendant(of: matrix, matching: find.text('备用连接')),
        findsNothing,
      );
      expect(matrixRect.height, lessThan(220));

      final residentialHeaderBefore = tester.getRect(find.text('静态住宅IP'));
      await tester.tap(find.text('静态住宅IP'));
      await tester.pumpAndSettle();
      final residentialHeaderAfter = tester.getRect(find.text('静态住宅IP'));
      expect(residentialHeaderAfter.top, equals(residentialHeaderBefore.top));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'inline search runs before hide-timeout so timed-out matches stay testable',
    (tester) async {
      const testUrl = defaultTestUrl;
      const timeoutGroups = [
        Group(
          name: '🖥️ 日常使用',
          type: GroupType.Selector,
          hidden: false,
          now: '🇭🇰 香港 选中超时',
          all: [
            Proxy(name: '🇸🇬 新加坡 正常A', type: 'AnyTLS'),
            Proxy(name: '🇭🇰 香港 选中超时', type: 'Vless'),
            Proxy(name: '🇯🇵 东京 超时B', type: 'AnyTLS'),
            Proxy(name: '🇸🇬 新加坡 超时C', type: 'AnyTLS'),
          ],
        ),
      ];
      const delays = {
        testUrl: {
          '🇸🇬 新加坡 正常A': 55,
          '🇭🇰 香港 选中超时': -1,
          '🇯🇵 东京 超时B': -1,
          '🇸🇬 新加坡 超时C': -1,
        },
      };

      // 1. Hide timeout OFF: all 4 proxies are visible and searchable.
      final (c1, a1, _) = await pumpNodes(
        tester,
        groups: timeoutGroups,
        selectedMap: const {'🖥️ 日常使用': '🇭🇰 香港 选中超时'},
        delayMap: delays,
        hideTimeoutProxies: false,
      );
      final strings = currentAppLocalizations;
      expect(find.text('新加坡 正常A'), findsOneWidget);
      expect(find.text('东京 超时B'), findsOneWidget);
      expect(find.text('新加坡 超时C'), findsOneWidget);
      expect(find.text('香港 选中超时'), findsWidgets);

      if (find.byType(EditableText).evaluate().isEmpty) {
        await tester.tap(find.byKey(const ValueKey('node-search')));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(EditableText), 'SG');
      await tester.pumpAndSettle();
      expect(find.text(strings.testMatched(2)), findsOneWidget);
      await tester.tap(find.text(strings.testMatched(2)));
      await tester.pumpAndSettle();
      expect(a1.testedBatches, [
        ['🇸🇬 新加坡 正常A', '🇸🇬 新加坡 超时C'],
      ]);

      // 2. Hide timeout ON (no search): hides unselected timeouts, keeps healthy + selected.
      c1
          .read(proxiesStyleSettingProvider.notifier)
          .update((s) => s.copyWith(hideTimeoutProxies: true));
      await tester.enterText(find.byType(EditableText), '');
      await tester.pumpAndSettle();
      expect(find.text('新加坡 正常A'), findsOneWidget);
      expect(find.text('香港 选中超时'), findsWidgets);
      expect(find.text('东京 超时B'), findsNothing);
      expect(find.text('新加坡 超时C'), findsNothing);

      // 3. Hide timeout ON + timeout-only search: keeps timed-out match for retest.
      await tester.enterText(find.byType(EditableText), '东京');
      await tester.pumpAndSettle();
      expect(find.text('东京 超时B'), findsOneWidget);
      expect(find.text(strings.testMatched(1)), findsOneWidget);
      await tester.tap(find.text(strings.testMatched(1)));
      await tester.pumpAndSettle();
      expect(a1.testedBatches.last, ['🇯🇵 东京 超时B']);

      // 4. Hide timeout ON + mixed search (healthy + unselected timeout): hides timeout.
      if (find.byType(EditableText).evaluate().isEmpty) {
        await tester.tap(find.byKey(const ValueKey('node-search')));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(EditableText), 'SG');
      await tester.pumpAndSettle();
      expect(find.text('新加坡 正常A'), findsOneWidget);
      expect(find.text('新加坡 超时C'), findsNothing);
      expect(find.text(strings.testMatched(1)), findsOneWidget);
      await tester.tap(find.text(strings.testMatched(1)));
      await tester.pumpAndSettle();
      expect(a1.testedBatches.last, ['🇸🇬 新加坡 正常A']);

      // Mixed search matching selected timeout + unselected timeout keeps selected timeout.
      await tester.enterText(find.byType(EditableText), '超时');
      await tester.pumpAndSettle();
      expect(find.text('香港 选中超时'), findsWidgets);
      expect(find.text('东京 超时B'), findsNothing);
      expect(find.text('新加坡 超时C'), findsNothing);
      expect(find.text(strings.testMatched(1)), findsOneWidget);
      await tester.tap(find.text(strings.testMatched(1)));
      await tester.pumpAndSettle();
      expect(a1.testedBatches.last, ['🇭🇰 香港 选中超时']);
    },
  );
}
