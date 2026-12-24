import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/widgets/current_outbound.dart' show isBuiltinOutbound;
import 'card.dart' show ProbePulse;
import 'iris_nodes_matrix.dart';

bool _matchesGroupQuery(Proxy proxy, IrisLabelData? label, String rawQuery) {
  final needle = rawQuery.trim().toLowerCase();
  if (needle.isEmpty) return true;
  if (proxy.name.toLowerCase().contains(needle)) return true;
  if (proxy.type.toLowerCase().contains(needle)) return true;
  if (label != null) {
    if (label.text.toLowerCase().contains(needle)) return true;
    for (final code in label.regions) {
      if (code.toLowerCase().contains(needle)) {
        return true;
      }
    }
  }
  return false;
}

class IrisNodesExpandedPanel extends ConsumerStatefulWidget {
  const IrisNodesExpandedPanel({
    super.key,
    required this.group,
    required this.visibleGroup,
    required this.labelCatalog,
    required this.query,
    required this.isPinned,
    required this.memberName,
    required this.effectiveNode,
    required this.onQueryChanged,
  });

  final Group group;
  final Group visibleGroup;
  final IrisLabelCatalog labelCatalog;
  final String query;
  final bool isPinned;
  final String? memberName;
  final String effectiveNode;
  final ValueChanged<String> onQueryChanged;

  @override
  ConsumerState<IrisNodesExpandedPanel> createState() =>
      _IrisNodesExpandedPanelState();
}

class _IrisNodesExpandedPanelState
    extends ConsumerState<IrisNodesExpandedPanel> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.query);
  }

  @override
  void didUpdateWidget(covariant IrisNodesExpandedPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query != _searchController.text) {
      _searchController.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _testTargets(List<Proxy> targets, bool hasQuery) async {
    if (targets.isEmpty) return;
    final groupName = widget.group.name;
    final actions = ref.read(proxiesActionProvider.notifier);
    if (!hasQuery) {
      await actions.delayTestPageGroup(groupName, matchSearch: false);
      return;
    }
    final testing = ref.read(delayTestingGroupsProvider.notifier);
    if (!testing.start(groupName)) return;
    try {
      await actions.delayTest(targets, widget.group.testUrl);
    } finally {
      testing.stop(groupName);
    }
  }

  void _restoreAuto() {
    ref
        .read(proxiesActionProvider.notifier)
        .changeProxyDebounce(widget.group.name, '');
  }

  List<Proxy> _resolveDisplayedProxies(
    Group group,
    Group visibleGroup,
    IrisLabelCatalog catalog,
    bool hasQuery,
  ) {
    if (!hasQuery) {
      return visibleGroup.all;
    }
    final rawMatched = [
      for (final proxy in group.all)
        if (_matchesGroupQuery(
          proxy,
          catalog.nodeOf(proxy.name, groupName: group.name),
          widget.query,
        ))
          proxy,
    ];
    if (rawMatched.isEmpty) {
      return rawMatched;
    }
    final hideTimeout = ref.watch(
      proxiesStyleSettingProvider.select((state) => state.hideTimeoutProxies),
    );
    if (!hideTimeout) {
      return rawMatched;
    }
    final filtered = computeHideTimeout(
      groups: [group.copyWith(all: rawMatched)],
      allGroups: ref.watch(groupsProvider),
      delayMap: ref.watch(delaysAtLastTestBatchProvider),
      selectedMap: ref.watch(selectedMapProvider),
      defaultTestUrl: ref.watch(realTestUrlProvider()),
    );
    return filtered.first.all;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    final group = widget.group;
    final catalog = widget.labelCatalog;
    final hasQuery = widget.query.trim().isNotEmpty;
    final matched = _resolveDisplayedProxies(
      group,
      widget.visibleGroup,
      catalog,
      hasQuery,
    );
    final isTesting = ref.watch(
      delayTestingGroupsProvider.select((state) => state.contains(group.name)),
    );
    final isAutoGroup = group.type.isComputedSelected;
    final showRelay =
        widget.memberName != null &&
        widget.memberName!.isNotEmpty &&
        widget.effectiveNode.isNotEmpty &&
        widget.memberName != widget.effectiveNode;
    final canVerifyExit =
        widget.effectiveNode.isNotEmpty &&
        !isBuiltinOutbound(widget.effectiveNode);
    return DecoratedBox(
      decoration: BoxDecoration(color: SurfaceLevel.page.colorOf(scheme)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: _PanelActionRow(
              controller: _searchController,
              hasQuery: hasQuery,
              matchedCount: matched.length,
              isTesting: isTesting,
              isAutoGroup: isAutoGroup,
              isPinned: widget.isPinned,
              onQueryChanged: widget.onQueryChanged,
              onTest: () => _testTargets(matched, hasQuery),
              onRestoreAuto: _restoreAuto,
            ),
          ),
          if (canVerifyExit || showRelay)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: _RoleContextBar(
                memberLabel: showRelay
                    ? (catalog.groups.containsKey(widget.memberName!)
                          ? catalog.groupOf(widget.memberName!).text
                          : catalog
                                .nodeOf(
                                  widget.memberName!,
                                  groupName: group.name,
                                )
                                .text)
                    : null,
                effectiveNode: canVerifyExit ? widget.effectiveNode : null,
                onOpenConnections: () => ref
                    .read(currentPageLabelProvider.notifier)
                    .toPage(PageLabel.requests),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _InlineTextAction(
                  label: strings.checkInConnections,
                  glyph: AppGlyphs.connections,
                  onTap: () => ref
                      .read(currentPageLabelProvider.notifier)
                      .toPage(PageLabel.requests),
                ),
              ),
            ),
          SizedBox(height: 1, child: ColoredBox(color: scheme.irisHairline)),
          if (matched.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  Text(
                    strings.noData,
                    style: AppTextStyle.subheadline
                        .of(context)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (hasQuery)
                    _PanelButton(
                      label: strings.clearFilter,
                      onPressed: () => widget.onQueryChanged(''),
                    ),
                ],
              ),
            )
          else
            IrisNodesHairlineMatrix(
              group: group,
              proxies: matched,
              labelCatalog: catalog,
            ),
        ],
      ),
    );
  }
}

class _PanelActionRow extends StatelessWidget {
  const _PanelActionRow({
    required this.controller,
    required this.hasQuery,
    required this.matchedCount,
    required this.isTesting,
    required this.isAutoGroup,
    required this.isPinned,
    required this.onQueryChanged,
    required this.onTest,
    required this.onRestoreAuto,
  });

  final TextEditingController controller;
  final bool hasQuery;
  final int matchedCount;
  final bool isTesting;
  final bool isAutoGroup;
  final bool isPinned;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onTest;
  final VoidCallback onRestoreAuto;

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    final testLabel = hasQuery
        ? strings.testMatched(matchedCount)
        : strings.testGroup;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 560;
        final searchBox = SizedBox(
          width: wide ? 240 : double.infinity,
          child: SearchField(
            controller: controller,
            height: 34,
            autocorrect: false,
            hintText: strings.search,
            fill: SurfaceLevel.card.colorOf(scheme),
            onChanged: onQueryChanged,
          ),
        );
        final buttons = Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _PanelButton(
              label: testLabel,
              glyph: AppGlyphs.speed,
              loading: isTesting,
              onPressed: isTesting || matchedCount == 0 ? null : onTest,
            ),
            if (isAutoGroup)
              _PanelButton(
                label: strings.restoreAuto,
                glyph: AppGlyphs.refresh,
                emphasized: isPinned,
                onPressed: isPinned ? onRestoreAuto : null,
              ),
          ],
        );
        if (wide) {
          return Row(
            spacing: 12,
            children: [
              searchBox,
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: buttons,
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [searchBox, buttons],
        );
      },
    );
  }
}

class _PanelButton extends StatelessWidget {
  const _PanelButton({
    required this.label,
    required this.onPressed,
    this.glyph,
    this.loading = false,
    this.emphasized = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Glyph? glyph;
  final bool loading;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final enabled = onPressed != null;
    final bg = emphasized && enabled
        ? scheme.irisSelectedBg
        : SurfaceLevel.card.colorOf(scheme);
    final fg = emphasized && enabled
        ? scheme.irisSelectedFg
        : enabled
        ? scheme.onSurface
        : scheme.onSurfaceVariant;
    final border = emphasized && enabled
        ? scheme.irisSelectedBg
        : scheme.irisHairline;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: PressRegion(
        onTap: onPressed,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: bg,
            shape: AppShape.xs.copyWith(
              side: BorderSide(color: border, width: 1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (loading &&
                    glyph == AppGlyphs.speed &&
                    !context.disableAnimations)
                  const SizedBox(width: 20, height: 15, child: ProbePulse())
                else if (loading && !context.disableAnimations)
                  ActivityIndicator(size: 14, color: fg)
                else if (glyph != null)
                  NeonIcon(glyph!, size: 15, color: fg),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyle.caption1
                        .of(context, emphasized: emphasized || enabled)
                        .copyWith(color: fg),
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

class _InlineTextAction extends StatelessWidget {
  const _InlineTextAction({
    required this.label,
    required this.glyph,
    required this.onTap,
  });

  final String label;
  final Glyph glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: PressRegion(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              NeonIcon(glyph, size: 14, color: scheme.irisSlate),
              Text(
                label,
                style: AppTextStyle.caption1
                    .of(context, emphasized: true)
                    .copyWith(color: scheme.irisSlate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleContextBar extends ConsumerWidget {
  const _RoleContextBar({
    required this.memberLabel,
    required this.effectiveNode,
    required this.onOpenConnections,
  });

  final String? memberLabel;
  final String? effectiveNode;
  final VoidCallback onOpenConnections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    final node = effectiveNode;
    final entry = node == null
        ? null
        : ref.watch(
            outboundIpProbeProvider.select((state) => state.entryOf(node)),
          );
    final ipInfo = entry?.phase == ProbePhase.fresh ? entry?.value : null;
    final quality = ipInfo == null
        ? null
        : ref.watch(ipQualityProvider(ipInfo.ip)).value;
    final org = switch (quality) {
      IpQuality(organization: final name?) when name.isNotEmpty => name,
      IpQuality(asn: final asn?) => 'AS$asn',
      _ => null,
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(scheme),
        shape: AppShape.xs.copyWith(
          side: BorderSide(color: scheme.irisSubtleHairline, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                if (memberLabel != null)
                  Text(
                    strings.viaRelay(memberLabel!),
                    style: AppTextStyle.caption1
                        .of(context, emphasized: true)
                        .copyWith(color: scheme.irisSlate),
                  ),
                if (node != null)
                  _PanelButton(
                    label: strings.verifyOutboundIp,
                    glyph: AppGlyphs.location,
                    loading: entry?.isLoading ?? false,
                    onPressed: (entry?.isLoading ?? false)
                        ? null
                        : () => ref
                              .read(outboundIpProbeProvider.notifier)
                              .refresh([node]),
                  ),
                if (ipInfo != null)
                  PressRegion(
                    onTap: () => showIpQualitySheet(context, ip: ipInfo.ip),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        if (ipInfo.countryCode.isNotEmpty)
                          IrisRegionBadge(ipInfo.countryCode.toUpperCase()),
                        Text(
                          ipInfo.ip,
                          style: AppTextStyle.caption1
                              .of(context, emphasized: true)
                              .toJetBrainsMono
                              .copyWith(color: scheme.onSurface),
                        ),
                        if (org != null)
                          Text(
                            org,
                            style: AppTextStyle.caption1
                                .of(context)
                                .copyWith(color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  )
                else if (entry?.phase == ProbePhase.failed)
                  Text(
                    strings.serviceFailed,
                    style: AppTextStyle.caption1
                        .of(context, emphasized: true)
                        .copyWith(color: scheme.error),
                  ),
              ],
            ),
            _InlineTextAction(
              label: strings.checkInConnections,
              glyph: AppGlyphs.connections,
              onTap: onOpenConnections,
            ),
          ],
        ),
      ),
    );
  }
}
