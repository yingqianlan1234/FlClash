import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/views/dashboard/dashboard.dart';
import 'package:fl_clash/views/dashboard/iris_map.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_profiles.dart';

class _FixedOutboundIpProbe extends OutboundIpProbe {
  _FixedOutboundIpProbe(this._state);

  final RoutedProbeState<String, IpInfo> _state;

  @override
  RoutedProbeState<String, IpInfo> build() => _state;

  @override
  void watch(String target) {}

  @override
  void unwatch(String target) {}
}

void main() {
  test('irisDestinationLabelOf never invents city codes from country only', () {
    for (final code in const ['US', 'JP', 'SG', 'CA', 'DE', 'SE']) {
      expect(irisDestinationLabelOf(code), code);
      expect(irisDestinationLabelOf(code.toLowerCase()), code);
    }
    expect(irisDestinationLabelOf('US', city: 'NYC'), 'US·NYC');
    expect(irisDestinationLabelOf('US', city: 'SJC'), 'US·SJC');
    expect(irisDestinationLabelOf('US', city: '  '), 'US');
    expect(irisDestinationLabelOf(null, city: 'NYC'), isNull);
  });

  testWidgets(
    'IrisMap renders country code only when city is absent and shows verified cities when provided',
    (tester) async {
      Future<void> pumpMap({required String country, String? city}) async {
        await tester.pumpWidget(
          TestApp(
            child: Center(
              child: SizedBox(
                width: 640,
                child: IrisMap(
                  ink: const Color(0xFF111214),
                  node: 'exit-node',
                  country: country,
                  city: city,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpMap(country: 'US');
      expect(find.text('LOCAL -> US'), findsOneWidget);
      expect(find.text('US'), findsOneWidget);
      expect(find.textContaining('LAX'), findsNothing);

      await pumpMap(country: 'US', city: 'NYC');
      expect(find.text('LOCAL -> US·NYC'), findsOneWidget);
      expect(find.text('US·NYC'), findsOneWidget);
      expect(find.textContaining('LAX'), findsNothing);

      await pumpMap(country: 'US', city: 'SJC');
      expect(find.text('LOCAL -> US·SJC'), findsOneWidget);
      expect(find.text('US·SJC'), findsOneWidget);
      expect(find.textContaining('NYC'), findsNothing);

      await pumpMap(country: 'JP');
      expect(find.text('LOCAL -> JP'), findsOneWidget);
      expect(find.text('JP'), findsOneWidget);
      expect(find.textContaining('NRT'), findsNothing);

      await pumpMap(country: 'SE');
      expect(find.text('LOCAL -> SE'), findsOneWidget);
    },
  );

  testWidgets(
    'overview exit map displays country code without fabricated city from IpInfo',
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
          now: '🇺🇸 美东 住宅',
          all: [Proxy(name: '🇺🇸 美东 住宅', type: 'Vless')],
        ),
      ];
      final profile = Profile.normal().copyWith(
        label: 'Test',
        selectedMap: const {'🖥️ 日常使用': '🇺🇸 美东 住宅'},
      );
      final container = ProviderContainer(
        overrides: [
          viewSizeProvider.overrideWithBuild((_, _) => const Size(1280, 900)),
          runTimeProvider.overrideWithBuild((_, _) => 15000),
          patchClashConfigProvider.overrideWithBuild(
            (_, _) => const PatchClashConfig(mode: Mode.rule),
          ),
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
          profileMatchTargetProvider(
            profile.id,
          ).overrideWith((_) async => null),
          groupsProvider.overrideWithValue(groups),
          outboundIpProbeProvider.overrideWith(
            () => _FixedOutboundIpProbe(
              const RoutedProbeState<String, IpInfo>({
                '🇺🇸 美东 住宅': ProbeEntry<IpInfo>(
                  phase: ProbePhase.fresh,
                  value: IpInfo(ip: '198.51.100.7', countryCode: 'US'),
                ),
              }),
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
            child: const DashboardView(overview: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final map = find.byType(IrisMap);
      expect(
        find.descendant(of: map, matching: find.text('LOCAL -> US')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: map, matching: find.text('US')),
        findsOneWidget,
      );
      expect(find.textContaining('US·LAX'), findsNothing);
      expect(find.textContaining('LAX'), findsNothing);
    },
  );
}
