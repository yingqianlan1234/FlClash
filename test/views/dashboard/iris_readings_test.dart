import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/iris_readings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('empty readings show no data', (tester) async {
    await tester.pumpWidget(
      const TestApp(
        wrapInProviderScope: true,
        child: Column(
          children: [
            Expanded(child: IrisRuleHits()),
            Expanded(child: IrisDelays(group: null)),
          ],
        ),
      ),
    );
    expect(find.text('Recent rule hits · 0'), findsOneWidget);
    expect(find.text('Latency distribution · No data'), findsOneWidget);
    expect(find.text('No data'), findsNWidgets(2));
  });

  testWidgets('recent hits rank nonempty rules and fit the card', (
    tester,
  ) async {
    final rules = [
      ...List.filled(10, 'old'),
      ...List.filled(79, ''),
      for (var i = 1; i <= 6; i++) ...List.filled(i, 'rule$i'),
    ];
    final log = ConnectionLog(200).open([
      for (final (id, rule) in rules.indexed)
        TrackerInfo(
          id: id + 1,
          start: DateTime.utc(2026, 1, 1, 0, 0, id),
          metadata: const Metadata(network: 'tcp', host: 'example.com'),
          chains: const ['Proxy'],
          rule: rule,
          rulePayload: 'example.com',
        ),
    ]);
    Future<void> check(double height, int count) async {
      await tester.pumpWidget(
        TestApp(
          overrides: [requestsProvider.overrideWithBuild((_, _) => log)],
          child: Center(
            child: SizedBox(height: height, child: const IrisRuleHits()),
          ),
        ),
      );
      expect(find.text('Recent rule hits · 100'), findsOneWidget);
      final lines = find.descendant(
        of: find.byType(IrisRuleHits),
        matching: find.byType(Text),
      );
      expect(tester.widgetList<Text>(lines).skip(1).map((t) => t.data), [
        for (var i = 6; i > 6 - count; i--) 'rule$i   $i',
      ]);
    }

    await check(89, 1);
    await check(90, 3);
    await check(150, 5);
  });

  testWidgets('latency counts measured group members at each boundary', (
    tester,
  ) async {
    const url = 'https://example.com/probe';
    const delays = {
      'fast': 99,
      'low': 100,
      'high': 299,
      'slow': 300,
      'timeout': -1,
      'pending': 0,
      'outside': 1,
    };
    final group = Group(
      name: 'West',
      type: GroupType.Selector,
      testUrl: url,
      all: [
        for (final name in delays.keys.where((name) => name != 'outside'))
          Proxy(name: name, type: 'Vless'),
        const Proxy(name: 'missing', type: 'Vless'),
      ],
    );
    await tester.pumpWidget(
      TestApp(
        overrides: [
          delayDataSourceProvider.overrideWithBuild((_, _) => {url: delays}),
        ],
        child: IrisDelays(group: group),
      ),
    );
    expect(find.text('Latency distribution · West'), findsOneWidget);
    expect(
      find.text('<100 ms   1     100–299 ms   2     ≥300 ms   1     ×   1'),
      findsOneWidget,
    );
  });

  for (final (status, label) in [
    (CoreStatus.disconnected, 'Disconnected'),
    (CoreStatus.connecting, 'Connecting…'),
    (CoreStatus.connected, 'Connected'),
  ]) {
    testWidgets('version, $label and elapsed time', (tester) async {
      globalState.packageInfo = PackageInfo(
        appName: 'IrisClash',
        packageName: 'com.follow.clash',
        version: '0.9.3',
        buildNumber: '1',
      );
      await tester.pumpWidget(
        TestApp(
          overrides: [
            heldCoreStatusProvider.overrideWithBuild((_, _) => status),
            runTimeProvider.overrideWithBuild((_, _) => 3723000),
          ],
          child: const IrisSystem(),
        ),
      );
      expect(find.text('IrisClash  0.9.3'), findsOneWidget);
      expect(find.text('Core · Concord  $label     01:02:03'), findsOneWidget);
    });
  }
}
