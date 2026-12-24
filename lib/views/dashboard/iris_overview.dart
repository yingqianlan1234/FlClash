import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'iris_map.dart';
import 'style.dart';
import 'widgets/current_outbound.dart';
import 'widgets/current_outbound_toggle.dart';
import 'widgets/outbound_mode.dart';
import 'widgets/profile_detail.dart';
import '../profiles/profiles.dart';
import 'widgets/live_status.dart';
import 'widgets/live_status_builtin.dart';
import 'widgets/config_warnings_status.dart';
import 'widgets/mitm_consent_status.dart';
import 'widgets/service_faults_status.dart';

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
    final groups = ref.watch(currentGroupsStateProvider).value;
    final selected = ref.watch(
      currentProfileProvider.select((profile) => profile?.currentGroupName),
    );
    final group =
        groups
            .where(
              (item) =>
                  item.name == (mode == Mode.global ? 'GLOBAL' : selected),
            )
            .firstOrNull ??
        groups.firstOrNull;
    final node = group == null
        ? null
        : ref.watch(realSelectedProxyStateProvider(group.name)).proxyName;
    final strings = context.appLocalizations;
    final target =
        active &&
            !paused &&
            node != null &&
            node.isNotEmpty &&
            !isBuiltinOutbound(node)
        ? node
        : null;
    final delay = node == null || group == null
        ? null
        : ref.watch(delayProvider(proxyName: node, testUrl: group.testUrl));
    final status = paused
        ? strings.suspended
        : active
        ? strings.connected
        : strings.disconnected;
    final exit = mode == Mode.direct ? strings.direct : node ?? strings.proxies;
    return SingleChildScrollView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(
        20,
        context.contentTopPadding + 24,
        20,
        context.bottomInset + 24,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1260),
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 760;
              final identity = _identity(
                context,
                onNodes: () => _openNodes(ref, group?.name),
                wide: wide,
                active: active,
                paused: paused,
                status: status,
                groupName: group?.name,
                exit: exit,
                delay: delay,
              );
              final map = _ExitMap(key: ValueKey(target), node: target);
              const line = Divider(height: 1);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Anomaly(),
                  if (wide)
                    Row(
                      spacing: 32,
                      children: [
                        Expanded(flex: 4, child: identity),
                        Expanded(flex: 6, child: map),
                      ],
                    )
                  else ...[
                    identity,
                    const SizedBox(height: 14),
                    map,
                  ],
                  const SizedBox(height: 28),
                  line,
                  const _Telemetry(),
                  line,
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(child: _Subscription()),
                      if (wide)
                        const SizedBox(
                          width: 360,
                          height: 62,
                          child: OutboundModeBar(),
                        ),
                    ],
                  ),
                  if (!wide)
                    const SizedBox(height: 62, child: OutboundModeBar()),
                  if (groups.isNotEmpty) ...[
                    line,
                    Wrap(
                      children: [
                        for (final item in groups.take(5))
                          SizedBox(
                            width: box.maxWidth / (wide ? 5 : 2),
                            child: PressRegion(
                              onTap: () => _openNodes(ref, item.name),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 6,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.name,
                                      style: DashboardText.label(context),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      ref
                                          .watch(
                                            realSelectedProxyStateProvider(
                                              item.name,
                                            ),
                                          )
                                          .proxyName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _identity(
    BuildContext context, {
    required VoidCallback onNodes,
    required bool wide,
    required bool active,
    required bool paused,
    required String status,
    required String? groupName,
    required String exit,
    required int? delay,
  }) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    const display = AppTextStyle.display;
    final size = wide ? 64.0 : 48.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 16,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedSwitcher(
                  duration: context.motionDuration(
                    const Duration(milliseconds: 160),
                  ),
                  child: Text(
                    status,
                    key: ValueKey(status),
                    style: AppTextStyle.custom(
                      context,
                      size: size,
                      leading: size * (display.leading / display.size),
                      weight: display.emphasizedWeight,
                    ).copyWith(letterSpacing: -1.5),
                  ),
                ),
              ),
            ),
            IrisPowerSwitch(running: active, suspended: paused),
          ],
        ),
        const SizedBox(height: 24),
        PressRegion(
          onTap: onNodes,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                NeonIcon(
                  delay == null || delay <= 0
                      ? AppGlyphs.proxies
                      : AppGlyphs.signal,
                  size: 20,
                  color: scheme.onSurface,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        groupName ?? strings.outboundExit,
                        style: DashboardText.label(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      AnimatedSwitcher(
                        duration: context.motionDuration(
                          const Duration(milliseconds: 160),
                        ),
                        child: Text(
                          exit,
                          key: ValueKey(exit),
                          style: AppTextStyle.headline.of(context),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  delay == null || delay == 0
                      ? '—'
                      : delay < 0
                      ? delayFailureText(delay, strings)
                      : '$delay ms',
                  style: DashboardText.label(context),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _openNodes(WidgetRef ref, String? name) {
    if (name != null) {
      ref.read(proxiesActionProvider.notifier)
        ..updateCurrentGroupName(name)
        ..updateCurrentUnfoldSet({name});
    }
    ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.proxies);
  }
}

class _Anomaly extends ConsumerWidget {
  const _Anomaly();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final issue = watchLiveStatuses(ref)
        .where(
          (item) =>
              item is CoreLiveStatus && item.phase == CoreStatus.disconnected ||
              item is ServiceFaultsStatus ||
              item is WarningsStatus ||
              item is MitmConsentStatus,
        )
        .firstOrNull;
    if (issue == null) return const SizedBox.shrink();
    return PressRegion(
      onTap: () => showLiveStatus(context, watchLiveStatuses),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(
          issue.pillOf(context).label,
          style: AppTextStyle.callout
              .of(context)
              .copyWith(color: context.colorScheme.error),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _Subscription extends ConsumerWidget {
  const _Subscription();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final strings = context.appLocalizations;
    final quota = profile?.subscriptionInfo;
    return Row(
      children: [
        Expanded(
          child: PressRegion(
            onTap: () => profile == null
                ? showProfilesSheet(context)
                : showProfileDetailSheet(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile?.realLabel ?? strings.profiles,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.body.of(context),
                  ),
                  if (profile?.lastUpdateDate != null)
                    LastUpdateTimeText(
                      lastUpdateDate: profile?.lastUpdateDate,
                      compact: true,
                      style: DashboardText.label(context),
                    ),
                  if (quota != null && quota.total > 0)
                    Text(
                      '${dashboardTraffic(quota.upload + quota.download)} / ${dashboardTraffic(quota.total)}',
                      style: DashboardText.label(context),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (profile != null && profile.type == ProfileType.url)
          IconButton(
            tooltip: strings.sync,
            onPressed: ref.watch(isUpdatingProvider(profile.updatingKey))
                ? null
                : () => syncProfile(ref, profile),
            icon: const NeonIcon(AppGlyphs.refresh),
          ),
      ],
    );
  }
}

class _ExitMap extends ConsumerStatefulWidget {
  const _ExitMap({super.key, required this.node});
  final String? node;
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
    final code = name == null
        ? null
        : ref.watch(
            outboundIpProbeProvider.select(
              (state) => state.entryOf(name).value?.countryCode,
            ),
          );
    return IrisMap(
      ink: context.colorScheme.onSurface,
      node: name,
      country: code?.toUpperCase(),
    );
  }
}

class _Telemetry extends ConsumerWidget {
  const _Telemetry();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final traffic = ref.watch(
      trafficsProvider.select((s) => s.list.safeLast(const Traffic())),
    );
    final total = ref.watch(totalTrafficProvider);
    final strings = context.appLocalizations;
    final data = [
      (strings.download, '${dashboardTraffic(traffic.down)}/s'),
      (strings.upload, '${dashboardTraffic(traffic.up)}/s'),
      (strings.totalTraffic, dashboardTraffic(total.up + total.down)),
      (
        strings.connections,
        '${ref.watch(requestsProvider.select((log) => log.activeCount))}',
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Row(
        children: [
          for (final (index, (label, value)) in data.indexed) ...[
            if (index > 0)
              Container(
                width: 1,
                height: 44,
                color: context.colorScheme.outlineVariant,
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, style: DashboardText.label(context)),
                    ),
                    const SizedBox(height: 8),
                    if (label == strings.connections)
                      PressRegion(
                        onTap: () => ref
                            .read(currentPageLabelProvider.notifier)
                            .toPage(PageLabel.requests),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _Digits(value),
                        ),
                      )
                    else
                      FittedBox(fit: BoxFit.scaleDown, child: _Digits(value)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Digits extends StatelessWidget {
  const _Digits(this.value);
  final String value;
  @override
  Widget build(BuildContext context) {
    final parts = value.split(' ');
    final style = AppTextStyle.title2
        .of(context, emphasized: true)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      label: value,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, digit) in parts.first.split('').indexed)
            ClipRect(
              key: ValueKey(parts.first.length - i),
              child: AnimatedSwitcher(
                duration: context.motionDuration(
                  const Duration(milliseconds: 240),
                ),
                transitionBuilder: _roll,
                child: Text(digit, key: ValueKey(digit), style: style),
              ),
            ),
          if (parts.length > 1)
            Text(' ${parts.last}', style: DashboardText.label(context)),
        ],
      ),
    );
  }

  static Widget _roll(Widget child, Animation<double> animation) =>
      SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      );
}
