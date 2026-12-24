import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _StubProxiesAction extends ProxiesAction {
  final List<String> testedGroups = [];
  final List<List<String>> testedBatches = [];
  final List<(String, String)> proxyChanges = [];

  @override
  Future<void> delayTestPageGroup(
    String groupName, {
    bool matchSearch = true,
  }) async {
    testedGroups.add(groupName);
  }

  @override
  Future<void> delayTest(List<Proxy> proxies, [String? testUrl]) async {
    testedBatches.add([for (final p in proxies) p.name]);
  }

  @override
  void changeProxyDebounce(String groupName, String proxyName) {
    proxyChanges.add((groupName, proxyName));
    ref
        .read(profilesActionProvider.notifier)
        .updateCurrentSelectedMap(groupName, proxyName);
  }
}

class _StubOutboundIpProbe extends OutboundIpProbe {
  final List<List<String>> refreshed = [];

  @override
  RoutedProbeState<String, IpInfo> build() => const RoutedProbeState();

  @override
  void refresh(Iterable<String> targets) {
    refreshed.add(targets.toList());
  }
}

void main() {
  final defaultGroups = [
    const Group(
      name: '🖥️ 日常使用',
      type: GroupType.Fallback,
      hidden: false,
      now: '🇸🇬 新加坡 aws 1Gbps',
      all: [
        Proxy(name: '备用连接', type: 'Smart'),
        Proxy(name: '🇭🇰 香港 伪装住宅', type: 'Vless'),
        Proxy(name: '🇯🇵 东京 aws 1Gbps', type: 'AnyTLS'),
        Proxy(name: '🇸🇬 新加坡 aws 1Gbps', type: 'AnyTLS'),
      ],
    ),
    const Group(
      name: '🏡 静态住宅IP',
      type: GroupType.Selector,
      hidden: false,
      now: '🇸🇬 原生住宅',
      all: [
        Proxy(name: '🇸🇬 原生住宅', type: 'Vless'),
        Proxy(name: '🇺🇸 洛杉矶 家宽', type: 'Vless'),
      ],
    ),
    const Group(
      name: '📨 Telegram',
      type: GroupType.Selector,
      hidden: false,
      now: '🇸🇬 新加坡 aws 1Gbps',
      all: [Proxy(name: '🇸🇬 新加坡 aws 1Gbps', type: 'AnyTLS')],
    ),
  ];

  Future<(ProviderContainer, _StubProxiesAction, _StubOutboundIpProbe)>
  pumpNodes(
    WidgetTester tester, {
    Size size = const Size(1280, 860),
    Brightness brightness = Brightness.light,
    Map<String, String> selectedMap = const {'🖥️ 日常使用': '🇸🇬 新加坡 aws 1Gbps'},
    Set<String> unfoldSet = const {'🖥️ 日常使用'},
    List<Group>? groups,
    DelayMap delayMap = const {},
    bool hideTimeoutProxies = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final effectiveGroups = groups ?? defaultGroups;
    final action = _StubProxiesAction();
    final ipProbe = _StubOutboundIpProbe();
    final profile = Profile.normal().copyWith(
      currentGroupName: effectiveGroups.first.name,
      selectedMap: selectedMap,
      unfoldSet: unfoldSet,
    );
    final container = ProviderContainer(
      overrides: [
        initProvider.overrideWithBuild((_, _) => true),
        viewSizeProvider.overrideWithBuild((_, _) => size),
        profilesProvider.overrideWith(() => TestProfiles([profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
        groupsProvider.overrideWithValue(effectiveGroups),
        currentGroupsStateProvider.overrideWithValue(
          GroupsState(value: effectiveGroups),
        ),
        proxiesStyleSettingProvider.overrideWithBuild(
          (_, _) => ProxiesStyleProps(hideTimeoutProxies: hideTimeoutProxies),
        ),
        delayDataSourceProvider.overrideWithBuild((_, _) => delayMap),
        proxiesActionProvider.overrideWith(() => action),
        outboundIpProbeProvider.overrideWith(() => ipProbe),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          theme: ThemeData(
            colorScheme: irisScheme(
              seededColorScheme(
                seedColor: const Color(0xFF03A9F4),
                brightness: brightness,
              ),
            ),
          ),
          child: const ProxiesView(nodes: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, action, ipProbe);
  }

  testWidgets('exclusive single-column workspace does not repeat group titles '
      'and browsing groups preserves selection', (tester) async {
    final (container, action, _) = await pumpNodes(tester);

    expect(find.text('日常使用'), findsOneWidget);
    expect(find.text('静态住宅IP'), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('SG'), findsWidgets);
    expect(find.text('AnyTLS'), findsWidgets);

    await tester.tap(find.text('静态住宅IP'));
    await tester.pumpAndSettle();

    expect(container.read(unfoldSetProvider), {'🏡 静态住宅IP'});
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

  testWidgets('computed groups show restore auto and exit IP probe works', (
    tester,
  ) async {
    final (container, action, ipProbe) = await pumpNodes(tester);
    final strings = currentAppLocalizations;

    expect(find.text(strings.restoreAuto), findsOneWidget);
    await tester.tap(find.text(strings.restoreAuto));
    await tester.pumpAndSettle();
    expect(action.proxyChanges, [('🖥️ 日常使用', '')]);

    await tester.tap(find.text(strings.verifyOutboundIp));
    await tester.pumpAndSettle();
    expect(ipProbe.refreshed, [
      ['🇸🇬 新加坡 aws 1Gbps'],
    ]);

    await tester.tap(find.text(strings.checkInConnections));
    await tester.pumpAndSettle();
    expect(container.read(currentPageLabelProvider), PageLabel.requests);
  });

  testWidgets('dark theme renders selected node and header with inverted ink', (
    tester,
  ) async {
    await pumpNodes(tester, brightness: Brightness.dark);
    expect(find.text('新加坡 aws 1Gbps'), findsWidgets);
    expect(find.text('香港 伪装住宅'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
