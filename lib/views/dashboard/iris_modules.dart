import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:flutter/widgets.dart';

enum IrisTier {
  small(56),
  medium(112),
  large(184);

  const IrisTier(this.height);
  final double height;
}

enum IrisModule {
  speed('M02'),
  traffic('M03'),
  groups('M04'),
  subscription('M05'),
  rules('M06'),
  map('M07'),
  delays('M08'),
  connections('M09'),
  system('M10'),
  alerts('M11'),
  takeover('takeover'),
  memory('memory'),
  lan('lan'),
  today('today'),
  services('services');

  const IrisModule(this.id);
  final String id;

  DashboardWidget? get legacy => switch (this) {
    takeover =>
      SupportPlatform.currentPlatform == SupportPlatform.Android
          ? DashboardWidget.vpnButton
          : DashboardWidget.networkTakeover,
    memory => DashboardWidget.memoryInfo,
    lan => DashboardWidget.intranetIp,
    today => DashboardWidget.usageToday,
    services => DashboardWidget.serviceStatus,
    _ => null,
  };

  String label(BuildContext context) {
    final s = context.appLocalizations;
    return switch (this) {
      speed => s.networkSpeed,
      traffic => s.totalTraffic,
      groups => s.proxyGroupsShort,
      subscription => s.profile,
      rules => s.irisHits,
      map => s.irisMap,
      delays => s.irisDistribution,
      connections => s.connections,
      system => s.system,
      alerts => s.liveStatus,
      takeover => s.networkTakeover,
      memory => s.memoryInfo,
      lan => s.intranetIP,
      today => s.trafficUsage,
      services => s.serviceStatus,
    };
  }

  IrisTier get initial => switch (this) {
    traffic || connections => IrisTier.small,
    map || takeover || memory || lan || today || services => IrisTier.large,
    subscription => IrisTier.small,
    _ => IrisTier.medium,
  };

  int get columns => this == traffic || this == connections ? 1 : 2;
}

typedef IrisSlot = ({IrisModule module, IrisTier tier});

const irisDefaults = [
  IrisModule.speed,
  IrisModule.connections,
  IrisModule.traffic,
  IrisModule.subscription,
  IrisModule.groups,
];

List<IrisSlot> defaultSlots(Iterable<IrisModule> modules) => [
  for (final module in modules) (module: module, tier: module.initial),
];

final _ids = {
  for (final m in IrisModule.values)
    if (m != IrisModule.alerts) m.id: m,
};

List<IrisSlot> readSlots(List<String>? saved) {
  if (saved == null) return defaultSlots(irisDefaults);
  final seen = <IrisModule>{};
  final result = <IrisSlot>[];
  for (final entry in saved) {
    final parts = entry.split(':');
    final module = _ids[parts.first];
    if (module == null || !seen.add(module)) continue;
    final tier = IrisTier.values.where((t) => t.name == parts.last).firstOrNull;
    result.add((
      module: module,
      tier: module.legacy == null ? tier ?? module.initial : module.initial,
    ));
  }
  return result;
}

List<String> writeSlots(List<IrisSlot> slots, List<String>? previous) {
  final result = [
    for (final slot in slots) '${slot.module.id}:${slot.tier.name}',
  ];
  var at = 0;
  for (final raw in previous ?? const <String>[]) {
    final id = raw.split(':').first;
    if (id == 'M01') continue;
    final module = _ids[id];
    if (module == null) {
      result.insert(at++, raw);
    } else {
      final index = result.indexWhere((item) => item.startsWith('$id:'));
      if (index >= at) at = index + 1;
    }
  }
  return result;
}

List<IrisSlot> importSlots(List<DashboardWidget> legacy) {
  final modules = <IrisModule>{};
  for (final item in legacy) {
    switch (item) {
      case DashboardWidget.networkSpeed:
        modules.addAll([IrisModule.speed, IrisModule.traffic]);
      case DashboardWidget.profiles:
        modules.add(IrisModule.subscription);
      case DashboardWidget.proxyGroups:
        modules.add(IrisModule.groups);
      case DashboardWidget.connectionStats:
        modules.add(IrisModule.connections);
      case DashboardWidget.serviceStatus:
        modules.add(IrisModule.services);
      case DashboardWidget.vpnButton || DashboardWidget.networkTakeover:
        modules.add(IrisModule.takeover);
      case DashboardWidget.memoryInfo:
        modules.add(IrisModule.memory);
      case DashboardWidget.intranetIp:
        modules.add(IrisModule.lan);
      case DashboardWidget.usageToday:
        modules.add(IrisModule.today);
      default:
        break;
    }
  }
  return defaultSlots(modules);
}
