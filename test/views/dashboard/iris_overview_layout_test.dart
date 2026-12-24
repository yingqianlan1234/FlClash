import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/manager/app_manager.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/iris_overview.dart';
import 'package:fl_clash/views/dashboard/iris_overview_bands.dart';
import 'package:fl_clash/views/dashboard/iris_telemetry.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _SilentIpProbe extends OutboundIpProbe {
  @override
  RoutedProbeState<String, IpInfo> build() => const RoutedProbeState({
    '🇸🇬 新加坡 aws 1Gbps': ProbeEntry<IpInfo>(
      phase: ProbePhase.fresh,
      value: IpInfo(ip: '203.0.113.10', countryCode: 'SG'),
    ),
  });

  @override
  void watch(String target) {}

  @override
  void unwatch(String target) {}
}

void main() {
  const normalGroups = [
    Group(
      name: '🖥️ 日常使用',
      type: GroupType.Fallback,
      hidden: false,
      now: '🇸🇬 新加坡 aws 1Gbps',
      all: [
        Proxy(name: '🇸🇬 新加坡 aws 1Gbps', type: 'AnyTLS'),
        Proxy(name: '🇭🇰 香港 伪装住宅', type: 'Vless'),
      ],
    ),
    Group(
      name: '备用连接',
      type: GroupType.Smart,
      hidden: false,
      now: '🇵🇭 菲律宾 机房',
      all: [Proxy(name: '🇵🇭 菲律宾 机房', type: 'Vless')],
    ),
    Group(
      name: '🔗 静态住宅IP 前置',
      type: GroupType.Selector,
      hidden: false,
      now: '🇭🇰 香港 伪装住宅',
      all: [Proxy(name: '🇭🇰 香港 伪装住宅', type: 'Vless')],
    ),
    Group(
      name: '🏡 静态住宅IP',
      type: GroupType.Selector,
      hidden: false,
      now: '🇸🇬 原生住宅',
      all: [Proxy(name: '🇸🇬 原生住宅', type: 'Vless')],
    ),
    Group(
      name: '📨 Telegram',
      type: GroupType.Selector,
      hidden: false,
      now: '🇯🇵 东京 aws 1Gbps',
      all: [Proxy(name: '🇯🇵 东京 aws 1Gbps', type: 'AnyTLS')],
    ),
  ];

  final fewGroups = normalGroups.take(2).toList();

  for (final size in const [Size(1280, 900), Size(1440, 900)]) {
    for (final (caseLabel, groups) in [
      ('few groups', fewGroups),
      ('normal groups', normalGroups),
    ]) {
      testWidgets(
        'full shell keeps last content visible without overflow and 0-20% bottom whitespace '
        '($caseLabel at ${size.width.toInt()}x${size.height.toInt()})',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final profile = Profile.normal(url: 'https://example.com/sub.yaml')
              .copyWith(
                label: '汇流',
                lastUpdateDate: DateTime.now().subtract(
                  const Duration(hours: 2),
                ),
                selectedMap: const {
                  '🖥️ 日常使用': '🇸🇬 新加坡 aws 1Gbps',
                  '备用连接': '🇵🇭 菲律宾 机房',
                  '📨 Telegram': '🇯🇵 东京 aws 1Gbps',
                },
              );

          final container = ProviderContainer(
            overrides: [
              viewSizeProvider.overrideWithBuild((_, _) => size),
              runTimeProvider.overrideWithBuild((_, _) => 35000),
              patchClashConfigProvider.overrideWithBuild(
                (_, _) => const PatchClashConfig(mode: Mode.rule),
              ),
              profilesProvider.overrideWith(() => TestProfiles([profile])),
              currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
              profileMatchTargetProvider(
                profile.id,
              ).overrideWith((_) async => null),
              groupsProvider.overrideWithValue(groups),
              outboundIpProbeProvider.overrideWith(_SilentIpProbe.new),
              navigationItemsStateProvider.overrideWithValue(
                NavigationItemsState(
                  value: [
                    NavigationItem(
                      glyph: AppGlyphs.dashboard,
                      label: PageLabel.dashboard,
                      builder: (_) => const SizedBox.shrink(),
                    ),
                    NavigationItem(
                      glyph: AppGlyphs.proxies,
                      label: PageLabel.proxies,
                      builder: (_) => const SizedBox.shrink(),
                    ),
                    NavigationItem(
                      glyph: AppGlyphs.connections,
                      label: PageLabel.requests,
                      builder: (_) => const SizedBox.shrink(),
                    ),
                    NavigationItem(
                      glyph: AppGlyphs.settings,
                      label: PageLabel.tools,
                      builder: (_) => const SizedBox.shrink(),
                    ),
                  ],
                ),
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
                child: const AppSidebarContainer(
                  child: DashboardView(overview: true),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final strings = currentAppLocalizations;
          final navRect = tester.getRect(find.byType(IrisTopNavBar));
          final viewportRect = tester.getRect(find.byType(IrisOverview));
          expect(navRect.height, irisTopNavHeight);
          expect(viewportRect.top, greaterThanOrEqualTo(navRect.bottom - 0.5));
          expect(viewportRect.bottom, lessThanOrEqualTo(size.height + 0.5));

          final scrollable = tester.state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(IrisOverview),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          expect(
            scrollable.position.maxScrollExtent,
            equals(0.0),
            reason:
                'overview overflowed vertically at $size ($caseLabel): '
                'maxScrollExtent=${scrollable.position.maxScrollExtent}',
          );

          final subBand = find.byType(IrisSubscriptionBand);
          final subRect = tester.getRect(subBand);
          expect(subRect.top, greaterThanOrEqualTo(viewportRect.top));
          expect(subRect.bottom, lessThanOrEqualTo(viewportRect.bottom));
          expect(find.byType(IrisQuotaRuler), findsNothing);

          final uniqueNodes = {
            for (final g in groups)
              for (final p in g.all) p.name,
          }.length;
          for (final target in [
            find.descendant(
              of: subBand,
              matching: find.text(
                strings.nodesSummary(groups.length, uniqueNodes),
              ),
            ),
            find.descendant(
              of: subBand,
              matching: find.byType(LastUpdateTimeText),
            ),
            find.descendant(of: subBand, matching: find.text(strings.sync)),
          ]) {
            expect(target, findsOneWidget);
            final rect = tester.getRect(target);
            expect(rect.left, greaterThanOrEqualTo(viewportRect.left));
            expect(rect.right, lessThanOrEqualTo(viewportRect.right));
            expect(rect.top, greaterThanOrEqualTo(viewportRect.top));
            expect(rect.bottom, lessThanOrEqualTo(viewportRect.bottom));
          }

          final lastContainer = find.byType(IrisGroupQuickStrip);
          expect(lastContainer, findsOneWidget);
          final lastRect = tester.getRect(lastContainer);
          expect(lastRect.top, greaterThanOrEqualTo(viewportRect.top));
          expect(lastRect.bottom, lessThanOrEqualTo(viewportRect.bottom));

          final remainingShare =
              (viewportRect.bottom - lastRect.bottom) / viewportRect.height;
          expect(
            remainingShare,
            inInclusiveRange(0.0, 0.20),
            reason:
                'bottom whitespace share ${(remainingShare * 100).toStringAsFixed(1)}% '
                'outside [0%, 20%] at $size ($caseLabel)',
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
