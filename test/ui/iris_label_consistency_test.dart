import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/iris_overview.dart';
import 'package:fl_clash/views/dashboard/iris_overview_bands.dart';
import 'package:fl_clash/views/proxies/iris_nodes_matrix.dart';
import 'package:fl_clash/views/proxies/proxies.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class _SilentIpProbe extends OutboundIpProbe {
  @override
  RoutedProbeState<String, IpInfo> build() => const RoutedProbeState();

  @override
  void watch(String target) {}

  @override
  void unwatch(String target) {}
}

void main() {
  testWidgets(
    'colliding node names stay consistent across nodes header, matrix, overview exit and quick strip',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const groups = [
        Group(
          name: '🖥️ 日常使用',
          type: GroupType.Selector,
          hidden: false,
          now: '🚀 香港 01',
          all: [
            Proxy(name: '🚀 香港 01', type: 'AnyTLS'),
            Proxy(name: '🏠 香港 01', type: 'Vless'),
            Proxy(name: '🇭🇰🇺🇸 港美专线', type: 'AnyTLS'),
          ],
        ),
        Group(
          name: '📨 Telegram',
          type: GroupType.Selector,
          hidden: false,
          now: '🇭🇰🇺🇸 港美专线',
          all: [
            Proxy(name: '🇭🇰🇺🇸 港美专线', type: 'AnyTLS'),
            Proxy(name: '🚀 香港 01', type: 'AnyTLS'),
          ],
        ),
      ];

      final profile = Profile.normal().copyWith(
        label: 'Consistency',
        currentGroupName: '🖥️ 日常使用',
        selectedMap: const {
          '🖥️ 日常使用': '🚀 香港 01',
          '📨 Telegram': '🇭🇰🇺🇸 港美专线',
        },
        unfoldSet: const {'🖥️ 日常使用'},
      );

      ProviderContainer makeContainer() => ProviderContainer(
        overrides: [
          initProvider.overrideWithBuild((_, _) => true),
          viewSizeProvider.overrideWithBuild((_, _) => const Size(1280, 900)),
          runTimeProvider.overrideWithBuild((_, _) => 12000),
          patchClashConfigProvider.overrideWithBuild(
            (_, _) => const PatchClashConfig(mode: Mode.rule),
          ),
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
          groupsProvider.overrideWithValue(groups),
          currentGroupsStateProvider.overrideWithValue(
            const GroupsState(value: groups),
          ),
          outboundIpProbeProvider.overrideWith(_SilentIpProbe.new),
        ],
      );

      final theme = ThemeData(
        colorScheme: irisScheme(
          seededColorScheme(
            seedColor: const Color(0xFF03A9F4),
            brightness: Brightness.light,
          ),
        ),
      );

      final nodesContainer = makeContainer();
      addTearDown(nodesContainer.dispose);
      globalState.container = nodesContainer;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: nodesContainer,
          child: TestApp(theme: theme, child: const ProxiesView(nodes: true)),
        ),
      );
      await tester.pumpAndSettle();

      final matrix = find.byType(IrisNodesHairlineMatrix);
      expect(
        find.descendant(of: matrix, matching: find.text('🚀 香港 01')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: matrix, matching: find.text('🏠 香港 01')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: matrix, matching: find.text('香港 01')),
        findsNothing,
      );
      expect(
        find.descendant(of: matrix, matching: find.text('港美专线')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: matrix, matching: find.text('HK')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: matrix, matching: find.text('US')),
        findsOneWidget,
      );
      // Group header + matrix cell both keep the raw colliding label.
      expect(find.text('🚀 香港 01'), findsNWidgets(2));

      final overviewContainer = makeContainer();
      addTearDown(overviewContainer.dispose);
      globalState.container = overviewContainer;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: overviewContainer,
          child: TestApp(
            theme: theme,
            child: const DashboardView(overview: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final primaryExit = find.byType(IrisPrimaryExitCard);
      expect(
        find.descendant(of: primaryExit, matching: find.text('🚀 香港 01')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: primaryExit, matching: find.text('香港 01')),
        findsNothing,
      );
      final quickStrip = find.byType(IrisGroupQuickStrip);
      expect(
        find.descendant(of: quickStrip, matching: find.text('🚀 香港 01')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: quickStrip, matching: find.text('港美专线')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: quickStrip, matching: find.text('HK')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: quickStrip, matching: find.text('US')),
        findsOneWidget,
      );
      expect(find.text('香港 01'), findsNothing);
    },
  );
}
