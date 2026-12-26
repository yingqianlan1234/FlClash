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
import '../iris_motion.dart';
import 'card.dart' show ProbePulse, selectGroupProxy;
import 'iris_node_members.dart';
import 'iris_node_frame.dart';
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
    required this.targets,
    required this.onEnter,
    required this.visibleGroup,
    required this.labelCatalog,
    required this.searching,
    required this.toggleSearch,
    required this.query,
    required this.isPinned,
    required this.memberName,
    required this.effectiveNode,
    required this.onQueryChanged,
  });

  final Group group;
  final Set<String> targets;
  final ValueChanged<String> onEnter;
  final Group visibleGroup;
  final IrisLabelCatalog labelCatalog;
  final bool searching;
  final VoidCallback toggleSearch;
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
  final _scroll = ScrollController();
  final _lists = List.generate(3, (_) => ListController());
  bool _expanded = false;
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
    _scroll.dispose();
    for (final list in _lists) {
      list.dispose();
    }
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
    final parts = classifyNodeMembers(
      matched,
      catalog.groups.keys.toSet(),
      isBuiltinOutbound,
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
    final node = widget.effectiveNode;
    final delay = canVerifyExit
        ? ref.watch(delayProvider(proxyName: node, testUrl: group.testUrl))
        : null;
    final member = widget.memberName;
    final sections = [
      (strings.nodes, parts.nodes, 0),
      (strings.relayGroups, parts.relays, 1),
      (strings.strategy, parts.policies, 2),
    ];
    final selected = sections.indexWhere(
      (section) => section.$2.any((p) => p.name == member),
    );
    if (selected > 0) sections.insert(0, sections.removeAt(selected));
    final current = sections.first;
    void locate() {
      final list = _lists[current.$3];
      if (!list.isAttached) return;
      final columns = current.$3 == 0 ? nodeColumns(context.size!.width) : 1;
      list.jumpToItem(
        index: current.$2.indexWhere((p) => p.name == member) ~/ columns,
        scrollController: _scroll,
        alignment: .5,
      );
    }

    return CustomScrollView(
      key: PageStorageKey(group.name),
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (canVerifyExit || showRelay)
                Row(
                  children: [
                    Expanded(
                      child: PressRegion(
                        key: const ValueKey('exit-summary'),
                        onTap: () => setState(() => _expanded = !_expanded),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            spacing: 6,
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    IrisSwitcher(
                                      duration: IrisMotion.feedback,
                                      reverseDuration: IrisMotion.feedback,
                                      switchInCurve: IrisMotion.enter,
                                      child: Text(
                                        '${strings.tailnetCurrentExit}  ${catalog.nodeOf(node, groupName: group.name).text}',
                                        key: ValueKey(node),
                                        style: AppTextStyle.subheadline.of(
                                          context,
                                          emphasized: true,
                                        ),
                                      ),
                                    ),
                                    if (showRelay)
                                      Text(
                                        strings.viaRelay(
                                          catalog.groupOf(member!).text,
                                        ),
                                        style: AppTextStyle.caption1.of(
                                          context,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (delay != null && delay > 0)
                                Text(
                                  '$delay ms',
                                  style: AppTextStyle.caption1
                                      .of(context)
                                      .toTabular,
                                ),
                              if (canVerifyExit)
                                Text(
                                  strings.verifyExit,
                                  style: AppTextStyle.caption1.of(context),
                                ),
                              GlyphIcon(
                                _expanded
                                    ? AppGlyphs.chevronDown
                                    : AppGlyphs.chevronForward,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (selected >= 0 && matched.length > 6)
                      Tooltip(
                        message: strings.locateMember,
                        child: PressRegion(
                          onTap: locate,
                          child: const SizedBox.square(
                            dimension: 44,
                            child: Center(child: GlyphIcon(AppGlyphs.location)),
                          ),
                        ),
                      ),
                  ],
                ),
              IrisDisclosure(
                open: _expanded || !canVerifyExit && !showRelay,
                child: _RoleContextBar(
                  key: ValueKey(node),
                  effectiveNode: canVerifyExit ? node : null,
                  onOpenConnections: () => ref
                      .read(currentPageLabelProvider.notifier)
                      .toPage(PageLabel.requests),
                ),
              ),
              _PanelActionRow(
                opened: widget.searching,
                toggle: widget.toggleSearch,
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
              if (matched.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    spacing: 10,
                    children: [
                      Text(
                        hasQuery
                            ? strings.noNodeMatch
                            : group.all.isEmpty
                            ? strings.proxyGroupEmpty
                            : strings.allMembersHidden,
                        style: AppTextStyle.subheadline
                            .of(context)
                            .copyWith(color: scheme.onSurfaceVariant),
                      ),
                      if (hasQuery)
                        _PanelButton(
                          label: strings.clearFilter,
                          onPressed: widget.toggleSearch,
                        )
                      else if (group.all.isNotEmpty)
                        _PanelButton(
                          label: strings.showTimeouts,
                          onPressed: () => ref
                              .read(proxiesStyleSettingProvider.notifier)
                              .update(
                                (s) => s.copyWith(hideTimeoutProxies: false),
                              ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        for (final section in sections)
          if (section.$2.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '${section.$1}  ${section.$2.length}',
                  style: AppTextStyle.caption1.of(context, emphasized: true),
                ),
              ),
            ),
            if (section.$3 == 0)
              IrisNodesHairlineMatrix(
                group: group,
                proxies: parts.nodes,
                controller: _lists[0],
                labelCatalog: catalog,
              )
            else
              SliverPrismList(
                key: ValueKey(section.$3),
                listController: _lists[section.$3],
                itemCount: section.$2.length,
                itemBuilder: (_, i) => Consumer(
                  builder: (context, ref, _) =>
                      _targetRow(context, ref, section.$2[i], section.$3 == 1),
                ),
              ),
          ],
        SliverToBoxAdapter(child: SizedBox(height: context.bottomInset + 24)),
      ],
    );
  }

  Widget _targetRow(
    BuildContext context,
    WidgetRef ref,
    Proxy proxy,
    bool relay,
  ) {
    final s = context.appLocalizations;
    final name = proxy.name;
    final available = relay && widget.targets.contains(name);
    final exit = available
        ? ref.watch(realSelectedProxyStateProvider(name)).proxyName
        : null;
    final title = relay ? widget.labelCatalog.groupOf(name).text : name;
    final selected = widget.memberName == name;
    final computed = widget.group.type.isComputedSelected;
    final pinned =
        computed && ref.watch(proxyNameProvider(widget.group.name)) == name;
    void choose() => selectGroupProxy(
      ref,
      groupName: widget.group.name,
      groupType: widget.group.type,
      proxyName: name,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: NodeFrame(
        key: ValueKey('target-$name'),
        active: selected,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                enabled: !relay || available,
                label: '${relay ? s.enterGroup : s.useAsExit} $title',
                child: PressRegion(
                  onTap: !relay
                      ? choose
                      : available
                      ? () => widget.onEnter(name)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.subheadline.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                        if (relay)
                          Row(
                            spacing: 5,
                            children: [
                              const GlyphIcon(AppGlyphs.split, size: 14),
                              Expanded(
                                child: Text(
                                  available
                                      ? exit == null || exit.isEmpty
                                            ? '—'
                                            : widget.labelCatalog
                                                  .nodeOf(exit)
                                                  .text
                                      : s.serviceUnavailable,
                                  style: AppTextStyle.footnote.of(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (available)
                                const GlyphIcon(
                                  AppGlyphs.chevronForward,
                                  size: 12,
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Semantics(
                label: '${s.useAsExit} $title',
                selected: selected,
                child: _PanelButton(
                  label: relay
                      ? (computed ? s.pinGroup : s.useGroup)
                      : s.select,
                  glyph: pinned ? AppGlyphs.pin : null,
                  onPressed: choose,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelActionRow extends StatelessWidget {
  const _PanelActionRow({
    required this.opened,
    required this.toggle,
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

  final bool opened;
  final VoidCallback toggle;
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
    return Row(
      spacing: 6,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: IrisSwitcher(
            duration: opened ? IrisMotion.expand : IrisMotion.leave,
            switchInCurve: opened ? IrisMotion.reveal : IrisMotion.exit,
            child: opened
                ? Row(
                    children: [
                      Expanded(
                        child: SearchField(
                          controller: controller,
                          height: 44,
                          autofocus: true,
                          autocorrect: false,
                          hintText: strings.search,
                          fill: SurfaceLevel.card.colorOf(scheme),
                          onChanged: onQueryChanged,
                        ),
                      ),
                      Tooltip(
                        message: strings.clearFilter,
                        child: PressRegion(
                          onTap: toggle,
                          child: const SizedBox.square(
                            dimension: 44,
                            child: Center(
                              child: GlyphIcon(AppGlyphs.chevronBack),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isAutoGroup
                              ? (isPinned ? strings.pinnedGroup : strings.auto)
                              : strings.manualGroup,
                          style: AppTextStyle.footnote.of(context),
                        ),
                        if (isAutoGroup && isPinned)
                          _PanelButton(
                            label: strings.restoreAuto,
                            glyph: AppGlyphs.refresh,
                            emphasized: true,
                            onPressed: onRestoreAuto,
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        Flexible(
          fit: FlexFit.loose,
          child: _PanelButton(
            label: testLabel,
            glyph: AppGlyphs.speed,
            loading: isTesting,
            onPressed: isTesting || matchedCount == 0 ? null : onTest,
          ),
        ),
      ],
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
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
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 15),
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
    super.key,
    required this.effectiveNode,
    required this.onOpenConnections,
  });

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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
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
                    child: Wrap(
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
