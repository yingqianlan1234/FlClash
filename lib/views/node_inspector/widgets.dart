import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/custom/custom_background.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/labels.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/views/dashboard/widgets/card.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

const _ipMask = '*****';

class InspectorCard extends ConsumerWidget {
  const InspectorCard({super.key, this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = context.colorScheme;
    final fill = SurfaceLevel.card.colorOf(colorScheme);
    const shape = AppShape.xl;
    final body = SurfaceScope(
      level: SurfaceLevel.card,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
    final card = Container(
      decoration: ShapeDecoration(color: fill, shape: shape),
      child: onTap == null
          ? body
          : PressSurface(
              fill: Colors.transparent,
              shape: shape,
              onPressed: onTap,
              childFills: true,
              child: body,
            ),
    );
    final bg = ref.watch(
      customBackgroundProvider.select(
        (s) => (active: s.isActive, glass: s.cardGlass),
      ),
    );
    return wrapGlassCard(
      context: context,
      shape: shape,
      active: bg.active,
      glass: bg.glass,
      child: card,
    );
  }
}

class InspectorSectionHeader extends StatelessWidget {
  const InspectorSectionHeader({
    super.key,
    required this.glyph,
    required this.title,
    this.chips = const [],
    this.trailing,
  });

  final Glyph glyph;
  final String title;
  final List<Widget> chips;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Row(
      spacing: 8,
      children: [
        GlyphIcon(glyph, size: 18, color: colorScheme.onSurfaceVariant),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                title,
                style: AppTextStyle.headline.of(context, emphasized: true),
              ),
              ...chips,
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class InspectorTargetCard extends StatelessWidget {
  const InspectorTargetCard({
    super.key,
    required this.target,
    required this.resolvedLeafName,
    required this.routeTags,
    required this.onPickTarget,
  });

  final String target;
  final String? resolvedLeafName;
  final RouteTags routeTags;
  final VoidCallback onPickTarget;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final isRouted = target == routedOutbound;
    final title = isRouted
        ? localizations.nodeInspectorCurrentOutbound
        : target;
    final chips = _routeTagChips(context, routeTags);

    return InspectorCard(
      onTap: onPickTarget,
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: ShapeDecoration(
              color: SurfaceLevel.block.colorOf(colorScheme),
              shape: AppShape.md,
            ),
            child: Center(
              child: GlyphIcon(
                AppGlyphs.radar,
                size: 20,
                color: colorScheme.primary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  localizations.nodeInspectorSelectTarget,
                  style: DashboardText.label(context),
                ),
                EmojiText(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.headline.of(context, emphasized: true),
                ),
                if (resolvedLeafName case final leaf?
                    when leaf.isNotEmpty && leaf != title)
                  EmojiText(
                    leaf,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                if (chips.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(spacing: 6, runSpacing: 6, children: chips),
                  ),
              ],
            ),
          ),
          GlyphIcon(
            AppGlyphs.chevronDown,
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

List<Widget> _routeTagChips(BuildContext context, RouteTags tags) {
  final localizations = context.appLocalizations;
  return [
    if (tags.isRelay)
      DashboardChip(
        label: localizations.nodeInspectorRelay,
        tone: DashboardChipTone.warn,
      ),
    if (tags.exitType case final type?)
      DashboardChip(
        label: switch (type) {
          IpType.hosting => localizations.ipTypeHosting,
          IpType.residential => localizations.nodeInspectorResidential,
          IpType.mobile => localizations.ipTypeMobile,
          IpType.business => localizations.ipTypeBusiness,
        },
        tone: switch (type) {
          IpType.residential || IpType.mobile => DashboardChipTone.ok,
          IpType.hosting || IpType.business => DashboardChipTone.idle,
        },
      ),
  ];
}

class ChainSectionCard extends StatelessWidget {
  const ChainSectionCard({
    super.key,
    required this.chain,
    required this.loading,
  });

  final ResolvedChain? chain;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final resolved = chain;

    return InspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          InspectorSectionHeader(
            glyph: AppGlyphs.link,
            title: localizations.nodeInspectorChain,
            chips: [
              if (resolved != null && resolved.incomplete)
                DashboardChip(
                  label: localizations.nodeInspectorChainIncomplete,
                  tone: DashboardChipTone.warn,
                ),
            ],
          ),
          if (loading && resolved == null)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: ActivityIndicator(size: 20),
              ),
            )
          else if (resolved == null || resolved.hops.isEmpty)
            Text(
              localizations.nodeInspectorChainIncomplete,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (var i = 0; i < resolved.hops.length; i++)
                  _ChainHopTile(
                    index: i + 1,
                    hop: resolved.hops[i],
                    isLast: i == resolved.hops.length - 1,
                  ),
                if (resolved.incomplete)
                  _IncompleteBanner(reason: resolved.incompleteReason),
              ],
            ),
        ],
      ),
    );
  }
}

class _ChainHopTile extends StatelessWidget {
  const _ChainHopTile({
    required this.index,
    required this.hop,
    required this.isLast,
  });

  final int index;
  final ChainHop hop;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final blockColor = SurfaceLevel.block.colorOf(colorScheme);
    final insetColor = SurfaceLevel.inset.colorOf(colorScheme);
    final isTerminal = hop.kind == ChainHopKind.terminal;
    final badgeColor = switch (hop.kind) {
      ChainHopKind.terminal => colorScheme.errorContainer,
      ChainHopKind.leaf => colorScheme.successContainer,
      ChainHopKind.group => insetColor,
    };
    final badgeInk = switch (hop.kind) {
      ChainHopKind.terminal => colorScheme.onErrorContainer,
      ChainHopKind.leaf => colorScheme.onSuccessContainer,
      ChainHopKind.group => colorScheme.onSurfaceVariant,
    };

    return SurfaceScope(
      level: SurfaceLevel.block,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: ShapeDecoration(color: blockColor, shape: AppShape.lg),
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: ShapeDecoration(
                color: badgeColor,
                shape: AppShape.full,
              ),
              child: Center(
                child: Text(
                  '$index',
                  style: AppTextStyle.caption1
                      .of(context, emphasized: true)
                      .toTabular
                      .copyWith(color: badgeInk),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  EmojiText(
                    hop.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.subheadline.of(
                      context,
                      emphasized: true,
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (hop.type.isNotEmpty)
                        Text(
                          hop.type,
                          style: AppTextStyle.caption1
                              .of(context)
                              .copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      if (hop.groupName case final group? when group.isNotEmpty)
                        EmojiText(
                          '· $group',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.caption1
                              .of(context)
                              .copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      if (hop.viaDialerProxy)
                        DashboardChip(
                          label: localizations.nodeInspectorChainViaDialer,
                          tone: DashboardChipTone.warn,
                        ),
                      if (isTerminal)
                        DashboardChip(
                          label: localizations.nodeInspectorChainTerminal,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (!isLast)
              GlyphIcon(
                AppGlyphs.chevronDown,
                size: 14,
                color: colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class _IncompleteBanner extends StatelessWidget {
  const _IncompleteBanner({required this.reason});

  final ChainIncompleteReason? reason;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final detail = switch (reason) {
      ChainIncompleteReason.cycle => localizations.nodeInspectorChainLoop,
      ChainIncompleteReason.missingTarget =>
        localizations.nodeInspectorChainMissing,
      ChainIncompleteReason.emptySelection ||
      null => localizations.nodeInspectorChainIncomplete,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: ShapeDecoration(
        color: colorScheme.errorContainer,
        shape: AppShape.md,
      ),
      child: Row(
        spacing: 8,
        children: [
          GlyphIcon(
            AppGlyphs.warning,
            size: 16,
            color: colorScheme.onErrorContainer,
          ),
          Expanded(
            child: Text(
              '${localizations.nodeInspectorChainIncomplete} · $detail',
              style: AppTextStyle.footnote
                  .of(context, emphasized: true)
                  .copyWith(color: colorScheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class EntryExitSection extends ConsumerWidget {
  const EntryExitSection({
    super.key,
    required this.entryData,
    required this.entryLoading,
    required this.exitData,
    required this.exitLoading,
    required this.routeTags,
  });

  final EntryIpData? entryData;
  final bool entryLoading;
  final ExitIpData? exitData;
  final bool exitLoading;
  final RouteTags routeTags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    return WidthBuilder(
      builder: (context, width) {
        final entryCard = _EntryIpCard(
          data: entryData,
          loading: entryLoading,
          hideIp: hideIp,
        );
        final exitCard = _ExitIpCard(
          data: exitData,
          loading: exitLoading,
          hideIp: hideIp,
          routeTags: routeTags,
        );
        if (width >= 640) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(child: entryCard),
                Expanded(child: exitCard),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [entryCard, exitCard],
        );
      },
    );
  }
}

class _EntryIpCard extends StatelessWidget {
  const _EntryIpCard({
    required this.data,
    required this.loading,
    required this.hideIp,
  });

  final EntryIpData? data;
  final bool loading;
  final bool hideIp;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final entry = data;
    final quality = entry?.quality;
    final isUnknown = entry == null ? !loading : entry.unknown;

    return InspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          InspectorSectionHeader(
            glyph: AppGlyphs.proxies,
            title: localizations.nodeInspectorEntryIp,
            chips: [
              if (quality case final q?)
                DashboardChip(
                  label: q.type.label(context),
                  tone: q.type == IpType.hosting
                      ? DashboardChipTone.idle
                      : DashboardChipTone.ok,
                ),
            ],
          ),
          if (loading && entry == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: ActivityIndicator(size: 18),
            )
          else if (isUnknown)
            Text(
              localizations.nodeInspectorEntryUnknown,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            )
          else if (entry != null) ...[
            _CopyableIpTitle(
              ip: entry.displayIp,
              countryCode: entry.countryCode,
              hideIp: hideIp,
            ),
            if (!hideIp &&
                entry.server != entry.displayIp &&
                entry.server.isNotEmpty)
              _KeyValueLine(label: localizations.address, value: entry.server),
            _KeyValueLine(
              label: localizations.country,
              value: _countryDisplay(entry.countryCode),
            ),
            _KeyValueLine(
              label: localizations.nodeInspectorIsp,
              value: quality?.organization ?? '—',
            ),
            _KeyValueLine(
              label: localizations.ipAsn,
              value: quality?.asn != null ? 'AS${quality!.asn}' : '—',
            ),
          ],
        ],
      ),
    );
  }
}

class _ExitIpCard extends StatelessWidget {
  const _ExitIpCard({
    required this.data,
    required this.loading,
    required this.hideIp,
    required this.routeTags,
  });

  final ExitIpData? data;
  final bool loading;
  final bool hideIp;
  final RouteTags routeTags;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final exit = data;
    final info = exit?.info;
    final quality = exit?.quality;
    final latencyMs = exit?.latencyMs;

    return InspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          InspectorSectionHeader(
            glyph: AppGlyphs.status,
            title: localizations.nodeInspectorExitIp,
            trailing: latencyMs != null && info != null
                ? Text(
                    '$latencyMs ms',
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .toTabular
                        .copyWith(color: colorScheme.delayColor(latencyMs)),
                  )
                : null,
          ),
          if (loading && exit == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: ActivityIndicator(size: 18),
            )
          else if (exit == null || exit.failed || info == null)
            Text(
              localizations.serviceFailed,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: colorScheme.error),
            )
          else ...[
            _CopyableIpTitle(
              ip: info.ip,
              countryCode: info.countryCode,
              hideIp: hideIp,
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ..._routeTagChips(context, routeTags),
                if (quality != null) ...[
                  DashboardChip(
                    label:
                        '${localizations.ipQualityShort} ${quality.level.label(context)}',
                    tone: switch (quality.level) {
                      IpQualityLevel.good => DashboardChipTone.ok,
                      IpQualityLevel.normal => DashboardChipTone.idle,
                      IpQualityLevel.risky => DashboardChipTone.warn,
                    },
                  ),
                  if (quality.isProxy)
                    DashboardChip(
                      label: localizations.ipFlagProxy,
                      tone: DashboardChipTone.warn,
                    ),
                  if (quality.isVpn)
                    DashboardChip(
                      label: localizations.ipFlagVpn,
                      tone: DashboardChipTone.warn,
                    ),
                  if (quality.isTor)
                    DashboardChip(
                      label: localizations.ipFlagTor,
                      tone: DashboardChipTone.warn,
                    ),
                  if (quality.isAbuser)
                    DashboardChip(
                      label: localizations.ipFlagAbuser,
                      tone: DashboardChipTone.warn,
                    ),
                ] else
                  DashboardChip(label: localizations.ipTypeUnknown),
              ],
            ),
            _KeyValueLine(
              label: localizations.country,
              value: _countryDisplay(info.countryCode),
            ),
            _KeyValueLine(
              label: localizations.ipOrganization,
              value: quality?.organization ?? '—',
              maxLines: null,
            ),
            _KeyValueLine(
              label: localizations.nodeInspectorIsp,
              value: quality?.isp ?? '—',
              maxLines: null,
            ),
            _KeyValueLine(
              label: localizations.ipAsn,
              value: quality?.asn != null ? 'AS${quality!.asn}' : '—',
            ),
          ],
        ],
      ),
    );
  }
}

class _CopyableIpTitle extends StatelessWidget {
  const _CopyableIpTitle({
    required this.ip,
    required this.countryCode,
    required this.hideIp,
  });

  final String ip;
  final String? countryCode;
  final bool hideIp;

  @override
  Widget build(BuildContext context) {
    final shown = hideIp ? _ipMask : ip;
    final code = countryCode;
    final flag = code != null && code.isNotEmpty ? code.countryFlagEmoji : null;
    final hasFlag = flag != null && flag != code;
    return PressRegion(
      onTap: () => Clipboard.setData(ClipboardData(text: ip)),
      shape: AppShape.xs,
      overlay: PressRegion.focusOverlay,
      child: Row(
        spacing: 8,
        children: [
          if (hasFlag)
            Text(
              flag,
              style: AppTextStyle.title3
                  .of(context)
                  .copyWith(fontFamily: FontFamily.twEmoji.value),
            ),
          Expanded(
            child: Text(
              shown,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.title3
                  .of(context, emphasized: true)
                  .toTabular,
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyValueLine extends StatelessWidget {
  const _KeyValueLine({
    required this.label,
    required this.value,
    this.maxLines = 1,
  });

  final String label;
  final String value;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Row(
      spacing: 12,
      children: [
        Text(
          label,
          style: AppTextStyle.footnote
              .of(context)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context, emphasized: true)
                .toTabular,
          ),
        ),
      ],
    );
  }
}

String _countryDisplay(String? code) {
  if (code == null || code.isEmpty) {
    return '—';
  }
  final upper = code.toUpperCase();
  final flag = upper.countryFlagEmoji;
  return flag != upper ? '$flag $upper' : upper;
}

class ConnectivitySectionCard extends StatelessWidget {
  const ConnectivitySectionCard({
    super.key,
    required this.results,
    required this.testingAll,
    required this.onTestAll,
    required this.onTestSingle,
    required this.cachedServices,
  });

  final Map<String, ConnectivityResult> results;
  final bool testingAll;
  final VoidCallback? onTestAll;
  final ValueChanged<ConnectivityTarget>? onTestSingle;
  final RoutedProbeState<ServiceTarget, ServiceCheck> cachedServices;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final onPressed = testingAll ? null : onTestAll;
    final availableCache = [
      for (final target in ServiceTarget.values)
        if (cachedServices.entryOf(target).value case final check?)
          (target: target, check: check),
    ];

    return InspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          InspectorSectionHeader(
            glyph: AppGlyphs.bolt,
            title: localizations.nodeInspectorConnectivity,
            trailing: IconButton(
              key: ValueKey(onPressed != null),
              tooltip: localizations.nodeInspectorConnectivityTestAll,
              onPressed: onPressed,
              icon: testingAll
                  ? const ActivityIndicator(size: 16)
                  : const GlyphIcon(AppGlyphs.bolt, size: 18),
            ),
          ),
          Column(
            spacing: 8,
            children: [
              for (final target in connectivityTargets)
                _ConnectivityRow(
                  target: target,
                  result: results[target.id] ?? const ConnectivityResult(),
                  onRetest: onTestSingle == null
                      ? null
                      : () => onTestSingle?.call(target),
                ),
            ],
          ),
          if (availableCache.isNotEmpty) ...[
            Text(
              localizations.nodeInspectorServiceCache,
              style: DashboardText.label(context),
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in availableCache)
                  DashboardChip(
                    label: item.check.region != null
                        ? '${item.target.label} · ${item.check.region}'
                        : item.target.label,
                    tone: switch (item.check.status) {
                      ServiceProbeStatus.available => DashboardChipTone.ok,
                      ServiceProbeStatus.timeout ||
                      ServiceProbeStatus.failed ||
                      ServiceProbeStatus.unavailable => DashboardChipTone.warn,
                      _ => DashboardChipTone.idle,
                    },
                  ),
              ],
            ),
          ],
          if (availableCache.isEmpty)
            Text(
              localizations.serviceStatus,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

class _ConnectivityRow extends StatelessWidget {
  const _ConnectivityRow({
    required this.target,
    required this.result,
    required this.onRetest,
  });

  final ConnectivityTarget target;
  final ConnectivityResult result;
  final VoidCallback? onRetest;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final testing = result.status == ConnectivityStatus.testing;
    final (statusText, statusColor) = switch (result.status) {
      ConnectivityStatus.ok => (
        '${result.delayMs} ms',
        colorScheme.delayColor(result.delayMs) ?? colorScheme.onSurface,
      ),
      ConnectivityStatus.timeout => (localizations.timeout, colorScheme.error),
      ConnectivityStatus.failed => (
        localizations.serviceFailed,
        colorScheme.error,
      ),
      ConnectivityStatus.testing => (
        localizations.loading,
        colorScheme.onSurfaceVariant,
      ),
      ConnectivityStatus.idle => ('—', colorScheme.onSurfaceVariant),
    };

    return SurfaceScope(
      level: SurfaceLevel.block,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: ShapeDecoration(
          color: SurfaceLevel.block.colorOf(colorScheme),
          shape: AppShape.lg,
        ),
        child: Row(
          spacing: 10,
          children: [
            Expanded(
              child: Text(
                target.label,
                style: AppTextStyle.subheadline.of(context, emphasized: true),
              ),
            ),
            if (testing)
              const ActivityIndicator(size: 16)
            else
              Text(
                statusText,
                style: AppTextStyle.footnote
                    .of(context, emphasized: true)
                    .toTabular
                    .copyWith(color: statusColor),
              ),
            IconButton(
              key: ValueKey(!testing && onRetest != null),
              tooltip: localizations.retry,
              onPressed: testing ? null : onRetest,
              icon: const GlyphIcon(AppGlyphs.refresh, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class SpeedTestSectionCard extends StatelessWidget {
  const SpeedTestSectionCard({
    super.key,
    required this.testing,
    required this.result,
    required this.error,
    required this.onStart,
  });

  final bool testing;
  final SpeedTestResult? result;
  final String? error;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final data = result;
    final hasBytes = data != null && data.bytes > 0;

    return InspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          InspectorSectionHeader(
            glyph: AppGlyphs.speed,
            title: localizations.nodeInspectorSpeedTest,
            chips: [
              if (data != null && data.incomplete)
                DashboardChip(
                  label: localizations.nodeInspectorSpeedTestIncomplete,
                  tone: DashboardChipTone.warn,
                ),
            ],
            trailing: FilledButton.icon(
              key: ValueKey(!testing && onStart != null),
              onPressed: testing ? null : onStart,
              icon: testing
                  ? const ActivityIndicator(size: 16)
                  : const GlyphIcon(AppGlyphs.speed, size: 16, fill: 1),
              label: Text(
                testing
                    ? localizations.nodeInspectorSpeedTestTesting
                    : localizations.nodeInspectorSpeedTestStart,
              ),
            ),
          ),
          if (hasBytes)
            SurfaceScope(
              level: SurfaceLevel.block,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: ShapeDecoration(
                  color: SurfaceLevel.block.colorOf(colorScheme),
                  shape: AppShape.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      spacing: 6,
                      children: [
                        Text(
                          data.mbps.toStringAsFixed(2),
                          style: DashboardText.figure(
                            context,
                            AppTextStyle.title1,
                          ),
                        ),
                        Text('Mbps', style: DashboardText.unit(context)),
                      ],
                    ),
                    Row(
                      spacing: 24,
                      children: [
                        _MetricCell(
                          label: localizations.nodeInspectorSpeedTestDownloaded,
                          value:
                              '${(data.bytes / (1024 * 1024)).toStringAsFixed(2)} MB',
                        ),
                        _MetricCell(
                          label: localizations.nodeInspectorSpeedTestDuration,
                          value:
                              '${(data.durationMs / 1000).toStringAsFixed(2)} s',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else if (error != null || (data != null && data.error != null))
            Text(
              (error == probeErrorTimeout || data?.error == probeErrorTimeout)
                  ? localizations.timeout
                  : localizations.nodeInspectorSpeedTestFailed,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: colorScheme.error),
            ),
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(label, style: DashboardText.label(context)),
        Text(
          value,
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .toTabular,
        ),
      ],
    );
  }
}

class MultiSourceIpSectionCard extends ConsumerWidget {
  const MultiSourceIpSectionCard({
    super.key,
    required this.results,
    required this.loading,
    required this.onCheckAll,
  });

  final List<MultiSourceIpResult> results;
  final bool loading;
  final VoidCallback? onCheckAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = context.appLocalizations;
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );

    return InspectorCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          InspectorSectionHeader(
            glyph: AppGlyphs.info,
            title: localizations.nodeInspectorMultiSourceIp,
            trailing: IconButton(
              key: ValueKey(!loading && onCheckAll != null),
              tooltip: localizations.nodeInspectorMultiSourceCheck,
              onPressed: loading ? null : onCheckAll,
              icon: loading
                  ? const ActivityIndicator(size: 16)
                  : const GlyphIcon(AppGlyphs.refresh, size: 18),
            ),
          ),
          Column(
            spacing: 8,
            children: [
              for (final item in results)
                _MultiSourceRow(item: item, hideIp: hideIp),
            ],
          ),
        ],
      ),
    );
  }
}

class _MultiSourceRow extends StatelessWidget {
  const _MultiSourceRow({required this.item, required this.hideIp});

  final MultiSourceIpResult item;
  final bool hideIp;

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final shownIp = switch (item.ip) {
      final ip? when ip.isNotEmpty => hideIp ? _ipMask : ip,
      _ => '—',
    };
    final statusChip = switch (item.status) {
      MultiSourceStatus.success => DashboardChip(
        label: localizations.nodeInspectorSourceSuccess,
        tone: DashboardChipTone.ok,
      ),
      MultiSourceStatus.timeout => DashboardChip(
        label: localizations.timeout,
        tone: DashboardChipTone.warn,
      ),
      MultiSourceStatus.failed => DashboardChip(
        label: localizations.serviceFailed,
        tone: DashboardChipTone.warn,
      ),
      MultiSourceStatus.loading => const ActivityIndicator(size: 16),
      MultiSourceStatus.idle => const DashboardChip(label: '—'),
    };

    return SurfaceScope(
      level: SurfaceLevel.block,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: ShapeDecoration(
          color: SurfaceLevel.block.colorOf(colorScheme),
          shape: AppShape.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    item.sourceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.subheadline.of(
                      context,
                      emphasized: true,
                    ),
                  ),
                ),
                statusChip,
              ],
            ),
            if (item.status == MultiSourceStatus.success)
              Row(
                spacing: 10,
                children: [
                  Flexible(
                    child: Text(
                      shownIp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.footnote.of(context).toTabular,
                    ),
                  ),
                  Text(
                    _countryDisplay(item.countryCode),
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  Expanded(
                    child: Text(
                      item.isp ?? '—',
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
