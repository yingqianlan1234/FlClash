import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/manager/app_manager.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/iris_blueprint.dart';
import 'package:fl_clash/views/dashboard/iris_modules.dart';
import 'package:fl_clash/views/dashboard/iris_overview_bands.dart';
import 'package:fl_clash/views/dashboard/iris_map.dart';
import 'package:fl_clash/views/dashboard/iris_overview.dart';
import 'package:fl_clash/views/dashboard/iris_telemetry.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status.dart';
import 'package:fl_clash/views/dashboard/widgets/outbound_mode.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _StubSetupAction extends SetupAction {
  final List<Mode> changedModes = [];

  @override
  Future<void> changeMode(Mode mode) async {
    changedModes.add(mode);
    ref
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(mode: mode));
  }
}

class _StaticOutboundIpProbe extends OutboundIpProbe {
  _StaticOutboundIpProbe(this._initial);

  final RoutedProbeState<String, IpInfo> _initial;

  @override
  RoutedProbeState<String, IpInfo> build() => _initial;

  @override
  void watch(String target) {}

  @override
  void unwatch(String target) {}
}

void main() {
  final sampleGroups = [
    const Group(
      name: '🖥️ 日常使用',
      type: GroupType.Fallback,
      hidden: false,
      now: '🇸🇬 新加坡 aws 1Gbps',
      all: [
        Proxy(name: '🇸🇬 新加坡 aws 1Gbps', type: 'AnyTLS'),
        Proxy(name: '🇭🇰 香港 伪装住宅', type: 'Vless'),
      ],
    ),
    const Group(
      name: '备用连接',
      type: GroupType.Smart,
      hidden: false,
      now: '🇵🇭 菲律宾 机房',
      all: [Proxy(name: '🇵🇭 菲律宾 机房', type: 'Vless')],
    ),
    const Group(
      name: '🔗 静态住宅IP 前置',
      type: GroupType.Selector,
      hidden: false,
      now: '🇭🇰 香港 伪装住宅',
      all: [Proxy(name: '🇭🇰 香港 伪装住宅', type: 'Vless')],
    ),
    const Group(
      name: '🏡 静态住宅IP',
      type: GroupType.Selector,
      hidden: false,
      now: '🇸🇬 原生住宅',
      all: [Proxy(name: '🇸🇬 原生住宅', type: 'Vless')],
    ),
    const Group(
      name: '📨 Telegram',
      type: GroupType.Selector,
      hidden: false,
      now: '🇯🇵 东京 aws 1Gbps',
      all: [Proxy(name: '🇯🇵 东京 aws 1Gbps', type: 'AnyTLS')],
    ),
    const Group(
      name: 'GLOBAL',
      type: GroupType.Selector,
      hidden: false,
      now: '🇺🇸 洛杉矶 专线',
      all: [Proxy(name: '🇺🇸 洛杉矶 专线', type: 'AnyTLS')],
    ),
  ];

  Future<(ProviderContainer, _StubSetupAction)> pumpOverview(
    WidgetTester tester, {
    Size size = const Size(1280, 900),
    Mode mode = Mode.rule,
    bool running = true,
    double? inset,
    String? currentGroupName = '📨 Telegram',
    String? probedCountry = 'SG',
    List<Group>? groups,
    Map<String, String>? selectedMap,
    String? matchTarget,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final effectiveGroups = groups ?? sampleGroups;
    final setupAction = _StubSetupAction();
    final profile = Profile.normal(url: 'https://example.com/sub.yaml')
        .copyWith(
          label: '汇流',
          lastUpdateDate: DateTime.now().subtract(const Duration(hours: 2)),
          currentGroupName: currentGroupName,
          selectedMap:
              selectedMap ??
              {
                '🖥️ 日常使用': '🇸🇬 新加坡 aws 1Gbps',
                '📨 Telegram': '🇯🇵 东京 aws 1Gbps',
                'GLOBAL': '🇺🇸 洛杉矶 专线',
              },
        );
    final probeState = probedCountry == null
        ? const RoutedProbeState<String, IpInfo>()
        : RoutedProbeState<String, IpInfo>({
            '🇸🇬 新加坡 aws 1Gbps': ProbeEntry<IpInfo>(
              phase: ProbePhase.fresh,
              value: IpInfo(ip: '203.0.113.10', countryCode: probedCountry),
            ),
          });
    final container = ProviderContainer(
      overrides: [
        viewSizeProvider.overrideWithBuild((_, _) => size),
        runTimeProvider.overrideWithBuild((_, _) => running ? 35000 : null),
        patchClashConfigProvider.overrideWithBuild(
          (_, _) => PatchClashConfig(mode: mode),
        ),
        profilesProvider.overrideWith(() => TestProfiles([profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
        profileMatchTargetProvider(
          profile.id,
        ).overrideWith((_) async => matchTarget),
        groupsProvider.overrideWithValue(effectiveGroups),
        setupActionProvider.overrideWith(() => setupAction),
        outboundIpProbeProvider.overrideWith(
          () => _StaticOutboundIpProbe(probeState),
        ),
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
                brightness: Brightness.light,
              ),
            ),
          ),
          child: inset == null
              ? const DashboardView(overview: true)
              : AppSidebarContainer(
                  child: BottomInsetScope(
                    inset: inset,
                    child: const DashboardView(overview: true),
                  ),
                ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, setupAction);
  }

  testWidgets('removes OutboundModeBar and LiveStatusButton, binds rule exit '
      'to primary rule group rather than last browsed group', (tester) async {
    final (container, setupAction) = await pumpOverview(tester);
    final strings = currentAppLocalizations;
    final exitCard = find.byType(IrisPrimaryExitCard);

    expect(find.byType(OutboundModeBar), findsNothing);
    expect(find.byType(LiveStatusButton), findsNothing);
    expect(find.byType(IrisHalftoneWave), findsNWidgets(2));
    expect(find.byType(IrisMap), findsOneWidget);
    expect(find.text(strings.nodesSummary(5, 5)), findsOneWidget);
    expect(find.text(strings.sync), findsOneWidget);
    expect(
      find.descendant(of: exitCard, matching: find.text('日常使用')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('新加坡 aws 1Gbps')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('东京 aws 1Gbps')),
      findsNothing,
    );

    final statusText = tester.widget<Text>(find.text(strings.connected));
    expect(statusText.style?.fontSize, inInclusiveRange(44.0, 50.0));

    // Browsing another group does not shift the primary rule exit.
    container.read(proxiesActionProvider.notifier).updateCurrentUnfoldSet({
      '🏡 静态住宅IP',
    });
    container
        .read(proxiesActionProvider.notifier)
        .updateCurrentGroupName('🏡 静态住宅IP');
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: exitCard, matching: find.text('日常使用')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('新加坡 aws 1Gbps')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('原生住宅')),
      findsNothing,
    );

    await tester.tap(find.text(strings.global));
    await tester.pumpAndSettle();
    expect(setupAction.changedModes, [Mode.global]);
  });

  testWidgets('global mode shows unavailable when GLOBAL group is missing', (
    tester,
  ) async {
    final withoutGlobal = [
      for (final g in sampleGroups)
        if (g.name != 'GLOBAL') g,
    ];
    await pumpOverview(
      tester,
      mode: Mode.global,
      groups: withoutGlobal,
      probedCountry: null,
    );
    final strings = currentAppLocalizations;
    final exitCard = find.byType(IrisPrimaryExitCard);

    expect(
      find.descendant(of: exitCard, matching: find.text('GLOBAL')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text(strings.noData)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('新加坡 aws 1Gbps')),
      findsNothing,
    );
    expect(find.text('GLOBAL · UNAVAILABLE'), findsOneWidget);
  });

  testWidgets('rule mode excludes leading visible GLOBAL group', (
    tester,
  ) async {
    final globalFirst = [
      sampleGroups.last,
      ...sampleGroups.take(sampleGroups.length - 1),
    ];
    await pumpOverview(tester, mode: Mode.rule, groups: globalFirst);
    final exitCard = find.byType(IrisPrimaryExitCard);

    expect(
      find.descendant(of: exitCard, matching: find.text('日常使用')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('新加坡 aws 1Gbps')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('GLOBAL')),
      findsNothing,
    );
    expect(
      find.descendant(of: exitCard, matching: find.text('洛杉矶 专线')),
      findsNothing,
    );
  });

  testWidgets(
    'rule mode skips auxiliary groups via MATCH target or builtin-only filter',
    (tester) async {
      const auxFirst = [
        Group(
          name: '🛑 广告过滤',
          type: GroupType.Selector,
          hidden: false,
          now: 'REJECT',
          all: [
            Proxy(name: 'REJECT', type: 'Reject'),
            Proxy(name: 'DIRECT', type: 'Direct'),
          ],
        ),
        Group(
          name: '🇯🇵 日本分流',
          type: GroupType.URLTest,
          hidden: false,
          now: '🇯🇵 东京 01',
          all: [Proxy(name: '🇯🇵 东京 01', type: 'AnyTLS')],
        ),
        Group(
          name: '🚀 主代理组',
          type: GroupType.Selector,
          hidden: false,
          now: '🇸🇬 新加坡 主出口',
          all: [Proxy(name: '🇸🇬 新加坡 主出口', type: 'AnyTLS')],
        ),
      ];

      await pumpOverview(
        tester,
        mode: Mode.rule,
        groups: auxFirst,
        selectedMap: const {
          '🛑 广告过滤': 'REJECT',
          '🇯🇵 日本分流': '🇯🇵 东京 01',
          '🚀 主代理组': '🇸🇬 新加坡 主出口',
        },
        matchTarget: '🚀 主代理组',
        probedCountry: null,
      );
      final exitCard = find.byType(IrisPrimaryExitCard);
      expect(
        find.descendant(of: exitCard, matching: find.text('主代理组')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('新加坡 主出口')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('广告过滤')),
        findsNothing,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('东京 01')),
        findsNothing,
      );

      // Without MATCH target, builtin-only adblock group is still skipped.
      expect(
        resolveOverviewPrimaryGroup(Mode.rule, auxFirst)?.name,
        '🇯🇵 日本分流',
      );
    },
  );

  testWidgets(
    'continuous rule -> global -> direct -> rule switching stays isolated',
    (tester) async {
      final (_, setupAction) = await pumpOverview(
        tester,
        mode: Mode.rule,
        probedCountry: null,
      );
      final strings = currentAppLocalizations;
      final exitCard = find.byType(IrisPrimaryExitCard);

      expect(
        find.descendant(of: exitCard, matching: find.text('日常使用')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('新加坡 aws 1Gbps')),
        findsOneWidget,
      );

      await tester.tap(find.text(strings.global));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: exitCard, matching: find.text('GLOBAL')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('洛杉矶 专线')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('新加坡 aws 1Gbps')),
        findsNothing,
      );

      await tester.tap(find.text(strings.direct));
      await tester.pumpAndSettle();
      expect(find.text('DIRECT · LOCAL'), findsOneWidget);
      expect(
        find.descendant(of: exitCard, matching: find.text(strings.direct)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('洛杉矶 专线')),
        findsNothing,
      );

      await tester.tap(find.text(strings.rule));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: exitCard, matching: find.text('日常使用')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: exitCard, matching: find.text('新加坡 aws 1Gbps')),
        findsOneWidget,
      );
      expect(setupAction.changedModes, [Mode.global, Mode.direct, Mode.rule]);
    },
  );

  for (final (size, inset) in [
    (const Size(390, 844), 174.0),
    (const Size(360, 640), 96.0),
  ]) {
    testWidgets('phone shell fits default modules above navigation at $size', (
      tester,
    ) async {
      await pumpOverview(tester, size: size, inset: inset);
      final frames = find.byType(IrisFrame);
      expect(frames, findsNWidgets(6));
      final last = tester.getRect(find.byType(IrisGroupQuickStrip));
      expect(last.bottom, lessThanOrEqualTo(size.height - inset));
      final first = tester.getRect(frames.first);
      expect(first.height, 248);
      expect(last.bottom - first.top, lessThanOrEqualTo(670));
      expect(
        tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(IrisOverview),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position
            .maxScrollExtent,
        0,
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'stopped overview stays readable and edit cancellation is local',
    (tester) async {
      final (container, _) = await pumpOverview(tester, running: false);
      final s = currentAppLocalizations;
      expect(find.text(s.disconnected), findsOneWidget);
      expect(find.byKey(const ValueKey('iris-muted')), findsNWidgets(6));
      await tester.tap(find.byTooltip(s.edit));
      await tester.pumpAndSettle();
      expect(find.text('M01'), findsOneWidget);
      expect(find.byType(IrisHandle), findsNWidgets(5));
      await tester.tap(find.byTooltip(s.remove).first);
      await tester.pumpAndSettle();
      expect(find.byType(IrisSpeed), findsNothing);
      await tester.tap(find.byTooltip(s.cancel));
      await tester.pumpAndSettle();
      expect(container.read(appSettingProvider).irisOverviewModules, isNull);
      expect(find.byType(IrisSpeed), findsOneWidget);
    },
  );
  testWidgets('handle menu reorders, resizes and saves a draft once', (
    tester,
  ) async {
    final (container, _) = await pumpOverview(
      tester,
      size: const Size(390, 670),
    );
    final s = currentAppLocalizations;
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip(s.edit));
    await tap(find.textContaining('M02 ·'));
    await tap(find.text(s.irisDown));
    await tap(find.textContaining('M02 ·'));
    await tap(find.text('184 dp'));
    expect(find.textContaining(s.irisOverflow), findsOneWidget);
    expect(container.read(appSettingProvider).irisOverviewModules, isNull);
    await tap(find.text(s.done));
    final saved = readSlots(
      container.read(appSettingProvider).irisOverviewModules,
    );
    expect(saved.first.module, IrisModule.connections);
    expect(saved[1], (module: IrisModule.speed, tier: IrisTier.large));
    await tap(find.byTooltip(s.edit));
    expect(find.byTooltip(s.irisImport), findsNothing);
    await tap(find.byTooltip(s.reset));
    await tap(find.text(s.done));
    expect(
      readSlots(container.read(appSettingProvider).irisOverviewModules),
      readSlots(null),
    );
  });

  testWidgets('remove all, reopen and add a module with reduced motion', (
    tester,
  ) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    final (container, _) = await pumpOverview(tester);
    final s = currentAppLocalizations;
    Future<void> tap(Finder target) async {
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip(s.edit));
    for (var i = 0; i < 5; i++) {
      await tap(find.byTooltip(s.remove).first);
    }
    expect(find.byTooltip(s.remove), findsNothing);
    await tap(find.text(s.done));
    expect(container.read(appSettingProvider).irisOverviewModules, isEmpty);
    expect(find.byType(IrisPrimaryExitCard), findsOneWidget);
    await tap(find.byTooltip(s.edit));
    await tap(find.byTooltip(s.add));
    await tap(find.textContaining('M02  ·'));
    await tap(find.text(s.done));
    expect(container.read(appSettingProvider).irisOverviewModules, [
      'M02:medium',
    ]);
    expect(find.byType(IrisHalftoneWave), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
  testWidgets('drag a grip to another slot and keep the fixed controls', (
    tester,
  ) async {
    final (container, _) = await pumpOverview(tester);
    final s = currentAppLocalizations;
    await tester.longPressAt(tester.getCenter(find.byType(IrisSpeed)));
    await tester.pumpAndSettle();
    final from = tester.getCenter(find.textContaining('M02 ·'));
    final to = tester.getCenter(find.textContaining('M09 ·'));
    await tester.dragFrom(from, to - from);
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.done));
    await tester.pumpAndSettle();
    expect(
      readSlots(
        container.read(appSettingProvider).irisOverviewModules,
      ).first.module,
      IrisModule.connections,
    );
    expect(find.byType(IrisPrimaryExitCard), findsOneWidget);
  });
}
