import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/iris_map.dart';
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
    String? currentGroupName = '📨 Telegram',
    String? probedCountry = 'SG',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final setupAction = _StubSetupAction();
    final profile = Profile.normal(url: 'https://example.com/sub.yaml')
        .copyWith(
          label: '汇流',
          lastUpdateDate: DateTime.now().subtract(const Duration(hours: 2)),
          currentGroupName: currentGroupName,
          selectedMap: {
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
    final visibleGroups = switch (mode) {
      Mode.direct => const <Group>[],
      Mode.global => sampleGroups,
      Mode.rule => sampleGroups.where((g) => g.name != 'GLOBAL').toList(),
    };
    final container = ProviderContainer(
      overrides: [
        viewSizeProvider.overrideWithBuild((_, _) => size),
        runTimeProvider.overrideWithBuild((_, _) => running ? 35000 : null),
        patchClashConfigProvider.overrideWithBuild(
          (_, _) => PatchClashConfig(mode: mode),
        ),
        profilesProvider.overrideWith(() => TestProfiles([profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
        groupsProvider.overrideWithValue(sampleGroups),
        currentGroupsStateProvider.overrideWithValue(
          GroupsState(value: visibleGroups),
        ),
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
          child: const DashboardView(overview: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (container, setupAction);
  }

  testWidgets('removes OutboundModeBar and LiveStatusButton, binds rule exit '
      'to primary rule group rather than last browsed group', (tester) async {
    final (_, setupAction) = await pumpOverview(tester);
    final strings = currentAppLocalizations;

    expect(find.byType(OutboundModeBar), findsNothing);
    expect(find.byType(LiveStatusButton), findsNothing);
    expect(find.byType(IrisHalftoneWave), findsNWidgets(2));
    expect(find.byType(IrisMap), findsOneWidget);
    expect(find.text('LOCAL -> SG·SIN'), findsOneWidget);
    expect(find.text('SG·SIN'), findsOneWidget);
    expect(find.text('新加坡 aws 1Gbps'), findsWidgets);
    expect(find.text(strings.nodesSummary(5, 5)), findsOneWidget);
    expect(find.text(strings.sync), findsOneWidget);

    final statusText = tester.widget<Text>(find.text(strings.connected));
    expect(statusText.style?.fontSize, inInclusiveRange(44.0, 50.0));

    await tester.tap(find.text(strings.global));
    await tester.pumpAndSettle();
    expect(setupAction.changedModes, [Mode.global]);
  });

  testWidgets('direct mode hides proxy exit and renders DIRECT HUD', (
    tester,
  ) async {
    await pumpOverview(tester, mode: Mode.direct);

    expect(find.text('DIRECT · LOCAL'), findsOneWidget);
    expect(find.text('新加坡 aws 1Gbps'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('global mode binds primary exit to GLOBAL group', (tester) async {
    await pumpOverview(tester, mode: Mode.global, probedCountry: null);

    expect(find.text('GLOBAL'), findsWidgets);
    expect(find.text('洛杉矶 专线'), findsWidgets);
  });

  for (final size in const [Size(1280, 900), Size(1440, 900)]) {
    testWidgets('no-quota subscription keeps bottom whitespace <= 20% at '
        '${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      await pumpOverview(tester, size: size);

      final lastGroupText = find.text('Telegram');
      expect(lastGroupText, findsOneWidget);
      final bottomEdge = tester.getRect(lastGroupText).bottom + 24;
      final remainingShare = (size.height - bottomEdge) / size.height;
      expect(
        remainingShare,
        lessThanOrEqualTo(0.20),
        reason:
            'bottom whitespace share ${(remainingShare * 100).toStringAsFixed(1)}% exceeded 20%',
      );
    });
  }
}
