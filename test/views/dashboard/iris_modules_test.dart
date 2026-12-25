import 'dart:convert';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/views/dashboard/iris_board.dart';
import 'package:fl_clash/views/dashboard/iris_modules.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'default and custom grids account for the fixed region, gaps and warning',
    () {
      final slots = readSlots(null);
      IrisGrid grid() =>
          IrisGrid(slots, const Size(366, 654), warning: true, scale: 1);
      expect(grid().hero.height, 248);
      expect(grid().height, 652);
      expect(grid().first, isNull);
      expect(grid().excess, 0);
      slots.add((module: IrisModule.map, tier: IrisTier.large));
      expect(grid().first, 'M07');
      expect(grid().excess, 190);
      expect(
        grid().rects[IrisModule.connections]!.top,
        grid().rects[IrisModule.traffic]!.top,
      );
    },
  );
  test('edits survive JSON reload with unknown and hidden IDs intact', () {
    final old = ['M01', 'M02', 'M02', 'future:s', 'M11', 'M09'];
    final slots = readSlots(old);
    expect(slots.length, 2);
    slots.removeAt(0);
    slots.insert(0, (module: IrisModule.groups, tier: IrisTier.large));
    final props = AppSettingProps(irisOverviewModules: writeSlots(slots, old));
    final restored = AppSettingProps.fromJson(
      jsonDecode(jsonEncode(props)) as Map<String, dynamic>,
    );
    expect(restored.irisOverviewModules, [
      'future:s',
      'M11',
      'M04:large',
      'M09:small',
    ]);
    expect(readSlots(restored.irisOverviewModules), slots);
    final backup = jsonEncode(
      Config(themeProps: defaultThemeProps, appSettingProps: props),
    );
    expect(
      Config.fromJson(
        jsonDecode(backup) as Map<String, dynamic>,
      ).appSettingProps.irisOverviewModules,
      props.irisOverviewModules,
    );
    expect(readSlots(const []), isEmpty);
    expect(readSlots(null).map((s) => s.module), irisDefaults);
  });
  test(
    'legacy import follows visible order and leaves the old fields untouched',
    () {
      final props = AppSettingProps.fromJson({
        'dashboardWidgets': [
          'currentOutbound',
          'profiles',
          'connectionStats',
          'outboundMode',
          'proxyGroups',
          'networkSpeed',
        ],
      });
      final slots = importSlots(props.dashboardWidgets);
      expect(slots.map((e) => e.module.id), [
        'M05',
        'M09',
        'M04',
        'M02',
        'M03',
      ]);
      final next = props.copyWith(irisOverviewModules: writeSlots(slots, null));
      expect(next.dashboardWidgets, props.dashboardWidgets);
      expect(next.dashboardSlots, props.dashboardSlots);
      expect(
        importSlots([
          DashboardWidget.currentOutbound,
          DashboardWidget.outboundMode,
        ]),
        isEmpty,
      );
    },
  );

  test(
    'legacy platform switches merge and optional cards keep their order',
    () {
      expect(
        importSlots([
          DashboardWidget.vpnButton,
          DashboardWidget.networkTakeover,
          DashboardWidget.memoryInfo,
          DashboardWidget.intranetIp,
          DashboardWidget.usageToday,
          DashboardWidget.serviceStatus,
        ]).map((slot) => slot.module.id),
        ['takeover', 'memory', 'lan', 'today', 'services'],
      );
    },
  );
}
