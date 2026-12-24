import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/views/navigation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('no navigation view carries a global key of its own', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (value) {
          context = value;
          return const SizedBox();
        },
      ),
    );

    final items = navigation.getItems(openLogs: true, hasProxies: true);

    for (final item in items) {
      expect(item.builder(context).key, isNot(isA<GlobalKey>()));
    }
  });

  List<PageLabel> labelsFor(
    NavigationItemMode mode, {
    bool capturing = false,
    bool trafficStatistics = true,
  }) => [
    for (final item in navigation.getItems(
      openLogs: true,
      hasProxies: true,
      capturing: capturing,
      trafficStatistics: trafficStatistics,
    ))
      if (item.modes.contains(mode)) item.label,
  ];

  const primary = [
    PageLabel.dashboard,
    PageLabel.proxies,
    PageLabel.requests,
    PageLabel.tools,
  ];

  test('desktop order stays fixed across HTTP capture changes', () {
    expect(labelsFor(NavigationItemMode.desktop), primary);
    expect(labelsFor(NavigationItemMode.desktop, capturing: true), primary);
  });

  test('logs and profiles live in settings on both layouts', () {
    for (final mode in NavigationItemMode.values) {
      for (final label in [PageLabel.logs, PageLabel.profiles]) {
        expect(
          labelsFor(mode).contains(label),
          mode == NavigationItemMode.more,
          reason: '$mode / $label',
        );
      }
    }
  });

  test('usage stays inside connections with recording on or off', () {
    for (final mode in NavigationItemMode.values) {
      expect(
        labelsFor(mode),
        isNot(contains(PageLabel.usage)),
        reason: 'recording, $mode',
      );
      expect(
        labelsFor(mode, trafficStatistics: false),
        isNot(contains(PageLabel.usage)),
        reason: 'not recording, $mode',
      );
    }
  });

  test('connections remains third on mobile regardless of capture', () {
    expect(labelsFor(NavigationItemMode.mobile), primary);
    expect(
      labelsFor(NavigationItemMode.moreFull),
      isNot(contains(PageLabel.requests)),
    );
    expect(labelsFor(NavigationItemMode.mobile, capturing: true), primary);
    expect(
      labelsFor(NavigationItemMode.moreFull, capturing: true),
      isNot(contains(PageLabel.requests)),
    );
  });
}
