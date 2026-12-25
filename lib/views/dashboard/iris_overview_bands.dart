import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../iris_motion.dart';
import 'iris_telemetry.dart';
import 'style.dart';
import 'widgets/profile_detail.dart';

class IrisPrimaryExitCard extends StatelessWidget {
  const IrisPrimaryExitCard({
    super.key,
    required this.isDirect,
    required this.groupTitle,
    required this.groupLabel,
    required this.exit,
    required this.exitLabel,
    required this.delay,
    required this.onTap,
  });

  final bool isDirect;
  final String groupTitle;
  final IrisLabelData? groupLabel;
  final String exit;
  final IrisLabelData? exitLabel;
  final int? delay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(scheme),
        shape: AppShape.sm.copyWith(
          side: BorderSide(color: scheme.irisHairline, width: 1),
        ),
      ),
      child: PressRegion(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              NeonIcon(
                isDirect || delay == null || delay! <= 0
                    ? AppGlyphs.proxies
                    : AppGlyphs.signal,
                size: 18,
                color: scheme.onSurface,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    IrisNameText(
                      groupTitle,
                      resolved: groupLabel,
                      showBadge: false,
                      style: DashboardText.label(context),
                    ),
                    AnimatedSwitcher(
                      reverseDuration: context.motionDuration(IrisMotion.press),
                      switchInCurve: IrisMotion.enter,
                      switchOutCurve: IrisMotion.exit.flipped,
                      duration: context.motionDuration(IrisMotion.fast),
                      child: Align(
                        key: ValueKey(exit),
                        alignment: AlignmentDirectional.centerStart,
                        child: IrisNameText(
                          exit,
                          resolved: exitLabel,
                          style: AppTextStyle.headline
                              .of(context, emphasized: true)
                              .copyWith(color: scheme.onSurface),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isDirect)
                Text(
                  delay == null || delay == 0
                      ? '—'
                      : delay! < 0
                      ? delayFailureText(delay!, strings)
                      : '$delay ms',
                  style: AppTextStyle.caption1
                      .of(context, emphasized: scheme.isFastOrErrorDelay(delay))
                      .toJetBrainsMono
                      .toTabular
                      .copyWith(
                        color:
                            scheme.delayColor(delay) ?? scheme.onSurfaceVariant,
                      ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class IrisSubscriptionBand extends ConsumerStatefulWidget {
  const IrisSubscriptionBand({super.key, required this.groups});

  final List<Group> groups;

  @override
  ConsumerState<IrisSubscriptionBand> createState() =>
      _IrisSubscriptionBandState();
}

class _IrisSubscriptionBandState extends ConsumerState<IrisSubscriptionBand>
    with
        ConfigCountsWatch<IrisSubscriptionBand>,
        ProfileSyncFeedback<IrisSubscriptionBand> {
  @override
  Widget build(BuildContext context) {
    watchConfigCounts();
    final profile = ref.watch(currentProfileProvider);
    final providers = ref.watch(providersProvider);
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    final quota = profile?.subscriptionInfo;
    final hasQuota = quota != null && quota.total > 0;
    final stats = switch (configCounts) {
      final counts? => profileStatsOf(counts, providers),
      null => null,
    };
    final groupCount = stats?.groups ?? widget.groups.length;
    final nodeCount =
        stats?.proxies ??
        {
          for (final g in widget.groups)
            for (final p in g.all) p.name,
        }.length;
    final isSyncing =
        profile != null && ref.watch(isUpdatingProvider(profile.updatingKey));
    final retry = retryRow(profile);
    return LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxHeight >= 90;
        final summary = Text(
          strings.nodesSummary(groupCount, nodeCount),
          style: DashboardText.label(context).toTabular,
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: PressRegion(
                  onTap: () => profile == null
                      ? showProfilesSheet(context)
                      : showProfileDetailSheet(context),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: 6,
                        children: [
                          Expanded(
                            child: IrisNameText(
                              profile?.realLabel ?? strings.nullProfileDesc,
                              style: AppTextStyle.callout
                                  .of(context, emphasized: true)
                                  .copyWith(color: scheme.onSurface),
                            ),
                          ),
                          if (profile?.lastUpdateDate != null)
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: LastUpdateTimeText(
                                  lastUpdateDate: profile?.lastUpdateDate,
                                  compact: true,
                                  style: DashboardText.label(context),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (profile != null && (!hasQuota || roomy))
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: summary,
                          ),
                        ),
                      if (hasQuota)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: IrisQuotaRuler(
                              ratio:
                                  (quota.upload + quota.download) / quota.total,
                              usedLabel: dashboardTraffic(
                                quota.upload + quota.download,
                              ),
                              totalLabel: dashboardTraffic(quota.total),
                            ),
                          ),
                        ),
                      if (roomy && profile != null)
                        Flexible(
                          child: Text(
                            [
                              if (!hasQuota) strings.unknown,
                              if (quota?.expireDate case final date?)
                                date.toIso8601String().split('T').first,
                            ].join(' · '),
                            maxLines: 1,
                            style: DashboardText.label(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (retry != null)
                Flexible(child: retry)
              else if (profile != null && profile.type == ProfileType.url)
                _SyncActionButton(
                  label: strings.sync,
                  syncing: isSyncing,
                  onTap: () => sync(profile),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SyncActionButton extends StatelessWidget {
  const _SyncActionButton({
    required this.label,
    required this.syncing,
    required this.onTap,
  });

  final String label;
  final bool syncing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      enabled: !syncing,
      label: label,
      child: PressRegion(
        onTap: syncing ? null : onTap,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: SurfaceLevel.page.colorOf(scheme),
            shape: AppShape.xs.copyWith(
              side: BorderSide(color: scheme.irisHairline, width: 1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (syncing)
                  const SizedBox.square(
                    dimension: 14,
                    child: ActivityIndicator(size: 14),
                  )
                else
                  NeonIcon(
                    AppGlyphs.refresh,
                    size: 15,
                    color: scheme.onSurface,
                  ),
                Text(
                  label,
                  style: AppTextStyle.caption1
                      .of(context, emphasized: true)
                      .copyWith(color: scheme.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class IrisGroupQuickStrip extends ConsumerWidget {
  const IrisGroupQuickStrip({
    super.key,
    required this.groups,
    required this.wide,
    this.limit = 5,
    required this.onOpenGroup,
    required this.onAll,
    this.labelCatalog,
  });

  final List<Group> groups;
  final bool wide;
  final int limit;
  final ValueChanged<String> onOpenGroup;
  final VoidCallback onAll;
  final IrisLabelCatalog? labelCatalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final items = groups.take(limit).toList(growable: false);
    final catalog =
        labelCatalog ??
        resolveIrisLabelCatalog(
          groupNames: [for (final item in groups) item.name],
          nodesByGroup: {
            for (final item in groups)
              item.name: [for (final proxy in item.all) proxy.name],
          },
        );
    final columns = wide
        ? math.min(5, items.length)
        : math.min(2, items.length);
    final rows = (items.length + columns - 1) ~/ columns;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(scheme),
        shape: AppShape.sm.copyWith(
          side: BorderSide(color: scheme.irisHairline, width: 1),
        ),
      ),
      child: ClipRSuperellipse(
        borderRadius: AppRadius.sm,
        child: Column(
          children: [
            for (var r = 0; r < rows; r++) ...[
              if (r > 0)
                SizedBox(
                  height: 1,
                  child: ColoredBox(color: scheme.irisSubtleHairline),
                ),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < columns; c++) ...[
                      if (c > 0)
                        SizedBox(
                          width: 1,
                          child: ColoredBox(color: scheme.irisSubtleHairline),
                        ),
                      Expanded(
                        child: r * columns + c < items.length
                            ? _GroupQuickCell(
                                group: items[r * columns + c],
                                labelCatalog: catalog,
                                onTap: () =>
                                    onOpenGroup(items[r * columns + c].name),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                    if (r == rows - 1 && groups.length > items.length)
                      Semantics(
                        button: true,
                        label: context.appLocalizations.proxyGroupsShort,
                        child: PressRegion(
                          onTap: onAll,
                          child: SizedBox(
                            width: 44,
                            child: Center(
                              child: Text(
                                '+${groups.length - items.length}',
                                style: AppTextStyle.caption1.of(
                                  context,
                                  emphasized: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GroupQuickCell extends ConsumerWidget {
  const _GroupQuickCell({
    required this.group,
    required this.labelCatalog,
    required this.onTap,
  });

  final Group group;
  final IrisLabelCatalog labelCatalog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    final node = ref
        .watch(realSelectedProxyStateProvider(group.name))
        .proxyName;
    final delay = node.isEmpty
        ? null
        : ref.watch(delayProvider(proxyName: node, testUrl: group.testUrl));
    final delayText = delay == null || delay == 0
        ? '—'
        : delay < 0
        ? delayFailureText(delay, strings)
        : '$delay ms';
    return PressRegion(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 1,
          children: [
            Row(
              spacing: 6,
              children: [
                Expanded(
                  child: Tooltip(
                    message: group.name,
                    child: IrisNameText(
                      group.name,
                      resolved: labelCatalog.groupOf(group.name),
                      showBadge: false,
                      style: DashboardText.label(context),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 52),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      delayText,
                      maxLines: 1,
                      style: AppTextStyle.caption2
                          .of(
                            context,
                            emphasized: scheme.isFastOrErrorDelay(delay),
                          )
                          .toJetBrainsMono
                          .toTabular
                          .copyWith(
                            color:
                                scheme.delayColor(delay) ??
                                scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ),
              ],
            ),
            IrisNameText(
              node.isEmpty ? '—' : node,
              resolved: node.isEmpty
                  ? null
                  : labelCatalog.nodeOf(node, groupName: group.name),
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: scheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
