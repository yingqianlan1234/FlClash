import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../iris_motion.dart';
import 'grid.dart';
import 'layout.dart';
import 'iris_map.dart';
import 'iris_board.dart';
import 'iris_modules.dart';
import 'iris_readings.dart';
import 'iris_overview_bands.dart';
import 'iris_telemetry.dart';

export 'iris_overview_bands.dart' show IrisPrimaryExitCard;
import 'style.dart';
import 'widgets/config_warnings_status.dart';
import 'widgets/current_outbound.dart';
import 'widgets/current_outbound_toggle.dart';
import 'widgets/live_status.dart';
import 'widgets/live_status_builtin.dart';
import 'widgets/mitm_consent_status.dart';
import 'widgets/outbound_mode.dart' show changeOutboundMode;
import 'widgets/service_faults_status.dart';

bool _isBuiltinOnlyGroup(Group group) =>
    group.all.isNotEmpty &&
    group.all.every((proxy) => isBuiltinOutbound(proxy.name));

Group? resolveOverviewPrimaryGroup(
  Mode mode,
  List<Group> groups, {
  String? matchTarget,
}) {
  if (mode == Mode.direct || groups.isEmpty) return null;
  if (mode == Mode.global) {
    return groups
        .where((item) => item.name == GroupName.GLOBAL.name)
        .firstOrNull;
  }
  final ruleGroups = [
    for (final item in groups)
      if (item.name != GroupName.GLOBAL.name && item.hidden != true) item,
  ];
  if (ruleGroups.isEmpty) return null;
  if (matchTarget != null && matchTarget.isNotEmpty) {
    final matched = ruleGroups
        .where((item) => item.name == matchTarget)
        .firstOrNull;
    if (matched != null) return matched;
  }
  return ruleGroups.where((item) => !_isBuiltinOnlyGroup(item)).firstOrNull ??
      ruleGroups.first;
}

IrisLabelCatalog _overviewLabelCatalog(List<Group> groups) =>
    resolveIrisLabelCatalog(
      groupNames: [for (final item in groups) item.name],
      nodesByGroup: {
        for (final item in groups)
          item.name: [for (final proxy in item.all) proxy.name],
      },
    );

class IrisOverview extends ConsumerWidget {
  const IrisOverview({super.key, required this.controller});
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(isStartProvider);
    final paused = active && ref.watch(servicePausedProvider);
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final allGroups = ref.watch(groupsProvider);
    final groups = ref.watch(currentGroupsStateProvider).value;
    final displayGroups = mode == Mode.rule
        ? [
            for (final item in groups)
              if (item.name != GroupName.GLOBAL.name) item,
          ]
        : groups;
    final labelCatalog = _overviewLabelCatalog(
      allGroups.isNotEmpty ? allGroups : groups,
    );
    final profileId = ref.watch(currentProfileIdProvider);
    final matchTarget = mode == Mode.rule && profileId != null
        ? ref.watch(profileMatchTargetProvider(profileId)).asData?.value
        : null;
    final group = resolveOverviewPrimaryGroup(
      mode,
      groups,
      matchTarget: matchTarget,
    );
    final node = group == null
        ? null
        : ref.watch(realSelectedProxyStateProvider(group.name)).proxyName;
    final strings = context.appLocalizations;
    final isDirect = mode == Mode.direct;
    final hasExit = group != null && node != null && node.isNotEmpty;
    final target =
        active && !paused && !isDirect && hasExit && !isBuiltinOutbound(node)
        ? node
        : null;
    final delay = isDirect || !hasExit
        ? null
        : ref.watch(delayProvider(proxyName: node, testUrl: group.testUrl));
    final status = paused
        ? strings.suspended
        : active
        ? strings.connected
        : strings.disconnected;
    final exit = isDirect
        ? strings.direct
        : hasExit
        ? node
        : strings.noData;
    final groupTitle = isDirect
        ? strings.outboundMode
        : group?.name ??
              (mode == Mode.global
                  ? GroupName.GLOBAL.name
                  : strings.outboundExit);
    final wide = MediaQuery.sizeOf(context).width >= 828;
    final issue = _issue(ref);
    Widget map(bool embedded) => _ExitMap(
      key: ValueKey((target, mode, isDirect || hasExit)),
      embedded: embedded,
      node: target,
      mode: mode,
      active: active,
      paused: paused,
      available: isDirect || hasExit,
    );
    return IrisBoard(
      controller: controller,
      active: active && !paused,
      alert: issue == null ? null : _AnomalyStrip(issue),
      hero: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 26,
            bottom: 108,
            left: wide ? 180 : 8,
            right: wide ? 128 : 0,
            child: wide ? Center(child: map(true)) : map(true),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: _PrimaryControlAxis(
              wide: wide,
              active: active,
              paused: paused,
              mode: mode,
              status: status,
              groupTitle: groupTitle,
              groupLabel: isDirect || group == null
                  ? null
                  : labelCatalog.groupOf(group.name),
              exit: exit,
              exitLabel: isDirect || !hasExit
                  ? null
                  : labelCatalog.nodeOf(node, groupName: group.name),
              delay: delay,
              onOpenNodes: () => _openNodes(ref, group?.name),
            ),
          ),
        ],
      ),
      tile: (slot) => _tile(
        context,
        ref,
        slot,
        displayGroups,
        labelCatalog,
        wide,
        group,
        map,
      ),
    );
  }

  LiveStatus? _issue(WidgetRef ref) {
    return watchLiveStatuses(ref)
        .where(
          (item) =>
              item is CoreLiveStatus && item.phase == CoreStatus.disconnected ||
              item is ServiceFaultsStatus ||
              item is WarningsStatus ||
              item is MitmConsentStatus,
        )
        .firstOrNull;
  }

  Widget _tile(
    BuildContext context,
    WidgetRef ref,
    IrisSlot slot,
    List<Group> displayGroups,
    IrisLabelCatalog labelCatalog,
    bool wide,
    Group? group,
    Widget Function(bool) map,
  ) {
    final strings = context.appLocalizations;
    return switch (slot.module) {
      IrisModule.speed => const IrisSpeed(),
      IrisModule.traffic => const IrisTraffic(),
      IrisModule.connections => const IrisConnections(),
      IrisModule.subscription => IrisSubscriptionBand(groups: displayGroups),
      IrisModule.groups =>
        displayGroups.isEmpty
            ? Center(
                child: Text(
                  strings.proxyGroupsAfterStart,
                  style: DashboardText.label(context),
                ),
              )
            : IrisGroupQuickStrip(
                groups: displayGroups,
                labelCatalog: labelCatalog,
                wide: wide,
                limit: wide
                    ? 5
                    : switch (slot.tier) {
                        IrisTier.small => 2,
                        IrisTier.medium => 4,
                        IrisTier.large => 6,
                      },
                onAll: () => _openNodes(ref, null),
                onOpenGroup: (name) => _openNodes(ref, name),
              ),
      IrisModule.map => Center(child: map(false)),
      IrisModule.rules => const IrisRuleHits(),
      IrisModule.delays => IrisDelays(group: group),
      IrisModule.system => const IrisSystem(),
      IrisModule.alerts => const SizedBox.shrink(),
      IrisModule.takeover ||
      IrisModule.memory ||
      IrisModule.lan ||
      IrisModule.today ||
      IrisModule.services => DashboardDensityScope(
        density: DashboardDensity.compact,
        scale: MediaQuery.textScalerOf(context).scale(1),
        child: slot.module.legacy!.gridCard(gap: 8),
      ),
    };
  }

  void _openNodes(WidgetRef ref, String? name) {
    if (name != null) {
      ref.read(proxiesActionProvider.notifier).updateCurrentUnfoldSet({name});
    }
    ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.proxies);
  }
}

class _PrimaryControlAxis extends ConsumerWidget {
  const _PrimaryControlAxis({
    required this.wide,
    required this.active,
    required this.paused,
    required this.mode,
    required this.status,
    required this.groupTitle,
    required this.groupLabel,
    required this.exit,
    required this.exitLabel,
    required this.delay,
    required this.onOpenNodes,
  });

  final bool wide;
  final bool active;
  final bool paused;
  final Mode mode;
  final String status;
  final String groupTitle;
  final IrisLabelData? groupLabel;
  final String exit;
  final IrisLabelData? exitLabel;
  final int? delay;
  final VoidCallback onOpenNodes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final titleSize = wide ? 46.0 : 38.0;
    final isDirect = mode == Mode.direct;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 38),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _StatusMetaBar(active: active, paused: paused, mode: mode),
          ),
        ),
        const Spacer(),
        Row(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: FractionallySizedBox(
                widthFactor: wide ? 1 : .57,
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedSwitcher(
                    transitionBuilder: (child, animation) => ClipRect(
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, .65),
                          end: Offset.zero,
                        ).animate(animation),
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                    ),
                    reverseDuration: context.motionDuration(IrisMotion.press),
                    switchInCurve: IrisMotion.enter,
                    switchOutCurve: IrisMotion.exit.flipped,
                    duration: context.motionDuration(IrisMotion.fast),
                    child: Text(
                      status,
                      key: ValueKey(status),
                      style: AppTextStyle.custom(
                        context,
                        size: titleSize,
                        leading: titleSize * 1.12,
                        weight: AppTextStyle.title1.emphasizedWeight,
                      ).copyWith(letterSpacing: -1.0, color: scheme.onSurface),
                    ),
                  ),
                ),
              ),
            ),
            IrisPowerSwitch(running: active, suspended: paused),
          ],
        ),
        const Spacer(),
        _HairlineModeSwitcher(mode: mode),
        const SizedBox(height: 6),
        IrisPrimaryExitCard(
          isDirect: isDirect,
          groupTitle: groupTitle,
          groupLabel: groupLabel,
          exit: exit,
          exitLabel: exitLabel,
          delay: delay,
          onTap: onOpenNodes,
        ),
      ],
    );
  }
}

class _StatusMetaBar extends ConsumerWidget {
  const _StatusMetaBar({
    required this.active,
    required this.paused,
    required this.mode,
  });

  final bool active;
  final bool paused;
  final Mode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    final runTime = ref.watch(runTimeProvider);
    final systemProxy = ref.watch(
      networkSettingProvider.select((state) => state.systemProxy),
    );
    final tunEnabled = ref.watch(
      patchClashConfigProvider.select((state) => state.tun.enable),
    );
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    final vpnEnabled = ref.watch(
      vpnSettingProvider.select((state) => state.enable),
    );
    final takeoverParts = <String>[
      if (system.isDesktop) ...[
        if (tunEnabled) strings.tun,
        if (systemProxy) '${strings.systemProxy} :$mixedPort',
      ] else if (vpnEnabled)
        'VPN',
    ];
    final dotColor = paused
        ? scheme.warningFill
        : active
        ? scheme.onSurface
        : scheme.error;
    return Semantics(
      button: true,
      label: strings.liveStatus,
      child: PressRegion(
        onTap: () => showLiveStatus(context, watchLiveStatuses),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: active && !paused ? dotColor : Colors.transparent,
                  shape: AppShape.full.copyWith(
                    side: BorderSide(color: dotColor, width: 1.5),
                  ),
                ),
                child: const SizedBox.square(dimension: 8),
              ),
              Text(
                getTimeText(runTime),
                style: AppTextStyle.caption1
                    .of(context, emphasized: active)
                    .toJetBrainsMono
                    .toTabular
                    .copyWith(color: scheme.onSurface),
              ),
              Text('·', style: DashboardText.label(context)),
              Text(mode.label, style: DashboardText.label(context)),
              if (takeoverParts.isNotEmpty) ...[
                Text('·', style: DashboardText.label(context)),
                Text(
                  takeoverParts.join(' + '),
                  style: DashboardText.label(context).toTabular,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HairlineModeSwitcher extends ConsumerWidget {
  const _HairlineModeSwitcher({required this.mode});

  final Mode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    final noProfile = ref.watch(
      currentProfileProvider.select((profile) => profile == null),
    );
    if (noProfile) {
      return Text(
        strings.noProfileDirect,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: DashboardText.label(context),
      );
    }
    return Semantics(
      label: strings.outboundMode,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: SurfaceLevel.card.colorOf(scheme),
          shape: AppShape.sm.copyWith(
            side: BorderSide(color: scheme.irisHairline, width: 1),
          ),
        ),
        child: ClipRSuperellipse(
          borderRadius: AppRadius.sm,
          child: IrisRail(
            index: Mode.values.indexOf(mode),
            count: Mode.values.length,
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                children: [
                  for (final (index, item) in Mode.values.indexed) ...[
                    if (index > 0)
                      SizedBox(
                        width: 1,
                        height: 36,
                        child: ColoredBox(color: scheme.irisHairline),
                      ),
                    Expanded(
                      child: _ModeSegmentButton(
                        label: item.label,
                        selected: item == mode,
                        onTap: () => changeOutboundMode(ref, item),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSegmentButton extends StatefulWidget {
  const _ModeSegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ModeSegmentButton> createState() => _ModeSegmentButtonState();
}

class _ModeSegmentButtonState extends State<_ModeSegmentButton> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final bg = widget.selected
        ? scheme.irisSelectedBg
        : _hovered
        ? scheme.surfaceContainerHigh
        : Colors.transparent;
    final fg = widget.selected
        ? scheme.irisSelectedFg
        : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: PressRegion(
        onTap: widget.onTap,
        onHover: (value) => setState(() => _hovered = value),
        onFocusChange: (value) => setState(() => _focused = value),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: bg,
            shape: AppShape.none.copyWith(
              side: _focused
                  ? focusRingSide(
                      scheme,
                      fill: widget.selected ? scheme.irisSelectedBg : null,
                    )
                  : BorderSide.none,
            ),
          ),
          child: SizedBox(
            height: 36,
            child: Center(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.subheadline
                    .of(context, emphasized: widget.selected)
                    .copyWith(color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnomalyStrip extends ConsumerWidget {
  const _AnomalyStrip(this.issue);
  final LiveStatus issue;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: scheme.errorContainer,
          shape: AppShape.xs.copyWith(
            side: BorderSide(
              color: scheme.error.withValues(alpha: 0.4),
              width: 1,
            ),
          ),
        ),
        child: PressRegion(
          onTap: () => showLiveStatus(context, watchLiveStatuses),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: Row(
              spacing: 8,
              children: [
                NeonIcon(AppGlyphs.warning, size: 16, color: scheme.error),
                Expanded(
                  child: Text(
                    issue.pillOf(context).label,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: scheme.error),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExitMap extends ConsumerStatefulWidget {
  const _ExitMap({
    super.key,
    required this.node,
    required this.embedded,
    required this.mode,
    required this.active,
    required this.paused,
    required this.available,
  });

  final String? node;
  final bool embedded;
  final Mode mode;
  final bool active;
  final bool paused;
  final bool available;

  @override
  ConsumerState<_ExitMap> createState() => _ExitMapState();
}

class _ExitMapState extends ConsumerState<_ExitMap> {
  late final OutboundIpProbe _probe;

  @override
  void initState() {
    super.initState();
    _probe = ref.read(outboundIpProbeProvider.notifier);
    if (widget.node case final name?) _probe.watch(name);
  }

  @override
  void dispose() {
    if (widget.node case final name?) _probe.unwatch(name);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.node;
    final probedCode = name == null
        ? null
        : ref.watch(
            outboundIpProbeProvider.select(
              (state) => state.entryOf(name).value?.countryCode,
            ),
          );
    final upperProbed = probedCode?.toUpperCase();
    final hudText = switch ((widget.active, widget.paused, widget.mode)) {
      (false, _, _) => 'STANDBY',
      (true, true, _) => 'SUSPENDED',
      (true, false, Mode.direct) => 'DIRECT · LOCAL',
      (true, false, Mode.global) when !widget.available =>
        'GLOBAL · UNAVAILABLE',
      (true, false, _) when !widget.available => 'EXIT · UNAVAILABLE',
      _ when upperProbed != null && upperProbed.isNotEmpty =>
        'LOCAL -> ${irisDestinationLabelOf(upperProbed)}',
      _ => 'LOCAL · PROBING',
    };
    return IrisMap(
      embedded: widget.embedded,
      beat: name == null
          ? 0
          : ref.watch(runTimeProvider.select((time) => (time ?? 0) ~/ 1000)),
      ink: context.colorScheme.irisSlate,
      node: name,
      country: upperProbed,
      hudText: hudText,
    );
  }
}
