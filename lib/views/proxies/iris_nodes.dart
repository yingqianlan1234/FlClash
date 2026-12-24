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
import 'iris_nodes_panel.dart';

class IrisNodesView extends ConsumerStatefulWidget {
  const IrisNodesView({
    super.key,
    required this.isLoading,
    required this.isUnlisted,
  });

  final bool isLoading;
  final bool isUnlisted;

  @override
  ConsumerState<IrisNodesView> createState() => _IrisNodesViewState();
}

class _IrisNodesViewState extends ConsumerState<IrisNodesView> {
  late final ScrollController _scrollController;
  final Map<String, String> _groupQueries = {};

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleGroup(String groupName, bool isExpanded) {
    ref
        .read(proxiesActionProvider.notifier)
        .updateCurrentUnfoldSet(isExpanded ? <String>{} : {groupName});
  }

  void _updateQuery(String groupName, String query) {
    setState(() {
      if (query.isEmpty) {
        _groupQueries.remove(groupName);
      } else {
        _groupQueries[groupName] = query;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final rawGroups = ref.watch(
      currentGroupsStateProvider.select((state) => state.value),
    );
    final visibleGroups = ref.watch(
      visibleGroupsStateProvider.select((state) => state.value),
    );
    final visibleByName = {for (final item in visibleGroups) item.name: item};
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final expandedSet = ref.watch(unfoldSetProvider);
    final expandedName = rawGroups
        .where((group) => expandedSet.contains(group.name))
        .map((group) => group.name)
        .firstOrNull;
    final style = ref.watch(proxiesStyleSettingProvider);
    final allGroups = ref.watch(groupsProvider);
    final labelSourceGroups = allGroups.isNotEmpty ? allGroups : rawGroups;
    final labelCatalog = resolveIrisLabelCatalog(
      groupNames: [for (final group in labelSourceGroups) group.name],
      nodesByGroup: {
        for (final group in labelSourceGroups)
          group.name: [for (final proxy in group.all) proxy.name],
      },
    );
    final totalNodes = <String>{
      for (final group in rawGroups)
        for (final proxy in group.all) proxy.name,
    }.length;
    final isMobile = ViewScope.isMobileOf(context);
    final topPadding = MediaQuery.paddingOf(context).top + (isMobile ? 16 : 24);
    final bottomPadding = context.bottomInset + 28;
    return IrisDotCanvas(
      child: widget.isLoading
          ? const Center(child: ActivityIndicator(size: 28))
          : widget.isUnlisted
          ? const SizedBox.shrink()
          : NullStatusSwitcher(
              isEmpty: rawGroups.isEmpty,
              isSearching: false,
              nullStatus: NullStatus(
                illustration: NullStatusIllustration.proxies,
                label: mode == Mode.direct
                    ? strings.actionDirectMode
                    : strings.nullTip(strings.proxies),
              ),
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: !isMobile,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 14 : 24,
                    topPadding,
                    isMobile ? 14 : 24,
                    bottomPadding,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _NodesToolbarStrip(
                            groupCount: rawGroups.length,
                            nodeCount: totalNodes,
                            mode: mode,
                            style: style,
                            onSortSelected: (sortType) => ref
                                .read(proxiesStyleSettingProvider.notifier)
                                .update(
                                  (state) => state.copyWith(sortType: sortType),
                                ),
                            onToggleHideTimeout: () => ref
                                .read(proxiesStyleSettingProvider.notifier)
                                .update(
                                  (state) => state.copyWith(
                                    hideTimeoutProxies:
                                        !state.hideTimeoutProxies,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 12),
                          _GroupAccordionList(
                            groups: rawGroups,
                            visibleByName: visibleByName,
                            expandedName: expandedName,
                            labelCatalog: labelCatalog,
                            groupQueries: _groupQueries,
                            onToggle: _toggleGroup,
                            onQueryChanged: _updateQuery,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _NodesToolbarStrip extends StatelessWidget {
  const _NodesToolbarStrip({
    required this.groupCount,
    required this.nodeCount,
    required this.mode,
    required this.style,
    required this.onSortSelected,
    required this.onToggleHideTimeout,
  });

  final int groupCount;
  final int nodeCount;
  final Mode mode;
  final ProxiesStyleProps style;
  final ValueChanged<ProxiesSortType> onSortSelected;
  final VoidCallback onToggleHideTimeout;

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.nodes,
              style: AppTextStyle.title3
                  .of(context, emphasized: true)
                  .copyWith(color: scheme.onSurface),
            ),
            const SizedBox(width: 12),
            Text(
              strings.nodesSummary(groupCount, nodeCount),
              style: AppTextStyle.caption1
                  .of(context)
                  .toJetBrainsMono
                  .toTabular
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: scheme.surfaceContainerHigh,
                shape: AppShape.xs.copyWith(
                  side: BorderSide(color: scheme.irisHairline, width: 1),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  mode.label,
                  style: AppTextStyle.caption2
                      .of(context, emphasized: true)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _SortSegment(value: style.sortType, onSelected: onSortSelected),
            _CompactTogglePill(
              label: strings.hideTimeoutProxies,
              active: style.hideTimeoutProxies,
              onTap: onToggleHideTimeout,
            ),
          ],
        ),
      ],
    );
  }
}

class _SortSegment extends StatelessWidget {
  const _SortSegment({required this.value, required this.onSelected});

  final ProxiesSortType value;
  final ValueChanged<ProxiesSortType> onSelected;

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    String labelOf(ProxiesSortType type) => switch (type) {
      ProxiesSortType.none => strings.defaultText,
      ProxiesSortType.delay => strings.delay,
      ProxiesSortType.name => strings.name,
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(scheme),
        shape: AppShape.xs.copyWith(
          side: BorderSide(color: scheme.irisHairline, width: 1),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final type in ProxiesSortType.values)
            Semantics(
              button: true,
              selected: type == value,
              label: labelOf(type),
              child: PressRegion(
                onTap: () => onSelected(type),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: type == value
                        ? scheme.irisSelectedBg
                        : Colors.transparent,
                    shape: AppShape.xs,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: Text(
                      labelOf(type),
                      style: AppTextStyle.caption1
                          .of(context, emphasized: type == value)
                          .copyWith(
                            color: type == value
                                ? scheme.irisSelectedFg
                                : scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CompactTogglePill extends StatelessWidget {
  const _CompactTogglePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: PressRegion(
        onTap: onTap,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: active
                ? scheme.irisSelectedBg
                : SurfaceLevel.card.colorOf(scheme),
            shape: AppShape.xs.copyWith(
              side: BorderSide(
                color: active ? scheme.irisSelectedBg : scheme.irisHairline,
                width: 1,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            child: Text(
              label,
              style: AppTextStyle.caption1
                  .of(context, emphasized: active)
                  .copyWith(
                    color: active
                        ? scheme.irisSelectedFg
                        : scheme.onSurfaceVariant,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupAccordionList extends StatelessWidget {
  const _GroupAccordionList({
    required this.groups,
    required this.visibleByName,
    required this.expandedName,
    required this.labelCatalog,
    required this.groupQueries,
    required this.onToggle,
    required this.onQueryChanged,
  });

  final List<Group> groups;
  final Map<String, Group> visibleByName;
  final String? expandedName;
  final IrisLabelCatalog labelCatalog;
  final Map<String, String> groupQueries;
  final void Function(String groupName, bool isExpanded) onToggle;
  final void Function(String groupName, String query) onQueryChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, group) in groups.indexed) ...[
              if (index > 0)
                SizedBox(
                  height: 1,
                  child: ColoredBox(color: scheme.irisHairline),
                ),
              _NodeGroupSection(
                key: ValueKey('node-group-${group.name}'),
                group: group,
                visibleGroup: visibleByName[group.name] ?? group,
                labelCatalog: labelCatalog,
                expanded: group.name == expandedName,
                query: groupQueries[group.name] ?? '',
                onToggle: () =>
                    onToggle(group.name, group.name == expandedName),
                onQueryChanged: (value) => onQueryChanged(group.name, value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NodeGroupSection extends ConsumerWidget {
  const _NodeGroupSection({
    super.key,
    required this.group,
    required this.visibleGroup,
    required this.labelCatalog,
    required this.expanded,
    required this.query,
    required this.onToggle,
    required this.onQueryChanged,
  });

  final Group group;
  final Group visibleGroup;
  final IrisLabelCatalog labelCatalog;
  final bool expanded;
  final String query;
  final VoidCallback onToggle;
  final ValueChanged<String> onQueryChanged;

  Widget _buildHeaderContent(
    BuildContext context, {
    required bool narrow,
    required IrisLabelData groupLabel,
    required String roleTag,
    required bool isPinned,
    required int timeoutCount,
    required IrisLabelData? effectiveSummary,
    required int? delay,
    required String delayText,
    required Color primaryFg,
    required Color secondaryFg,
  }) {
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    final titleRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: IrisNameText(
            group.name,
            resolved: groupLabel,
            inverted: expanded,
            style: AppTextStyle.callout
                .of(context, emphasized: true)
                .copyWith(color: primaryFg),
          ),
        ),
        const SizedBox(width: 8),
        _RolePill(label: roleTag, inverted: expanded, emphasized: isPinned),
        const SizedBox(width: 6),
        Text(
          '${group.all.length}',
          style: AppTextStyle.caption2
              .of(context)
              .toJetBrainsMono
              .toTabular
              .copyWith(color: secondaryFg),
        ),
        if (timeoutCount > 0) ...[
          const SizedBox(width: 8),
          Text(
            '${strings.timeout} $timeoutCount',
            style: AppTextStyle.caption2
                .of(context, emphasized: true)
                .toJetBrainsMono
                .copyWith(
                  color: expanded ? scheme.irisSelectedErrorFg : scheme.error,
                ),
          ),
        ],
      ],
    );
    final exitRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (effectiveSummary != null)
          Flexible(
            child: IrisNameText(
              effectiveSummary.raw,
              resolved: effectiveSummary,
              inverted: expanded,
              style: AppTextStyle.footnote
                  .of(context, emphasized: true)
                  .copyWith(color: secondaryFg),
            ),
          ),
        const SizedBox(width: 12),
        Text(
          delayText,
          maxLines: 1,
          style: AppTextStyle.caption1
              .of(context, emphasized: scheme.isFastOrErrorDelay(delay))
              .toJetBrainsMono
              .toTabular
              .copyWith(
                color:
                    scheme.delayColor(delay, inverted: expanded) ?? secondaryFg,
              ),
        ),
        const SizedBox(width: 10),
        AnimatedRotation(
          turns: expanded ? 0.5 : 0.0,
          duration: context.motionDuration(IrisMotion.fast),
          curve: IrisMotion.enter,
          child: GlyphIcon(
            Glyphs.caretDown,
            size: 14,
            color: primaryFg,
            fill: 1,
          ),
        ),
      ],
    );
    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          titleRow,
          Row(children: [Expanded(child: exitRow)]),
        ],
      );
    }
    return Row(
      spacing: 16,
      children: [
        Expanded(flex: 5, child: titleRow),
        Expanded(
          flex: 6,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: exitRow,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    final member = ref.watch(selectedProxyNameProvider(group.name));
    final real = ref.watch(realSelectedProxyStateProvider(group.name));
    final effectiveNode = real.proxyName;
    final preferred = group.type.isComputedSelected
        ? ref.watch(proxyNameProvider(group.name))
        : null;
    final isPinned = preferred != null && preferred.isNotEmpty;
    final delay = effectiveNode.isEmpty
        ? null
        : ref.watch(
            delayProvider(proxyName: effectiveNode, testUrl: group.testUrl),
          );
    final timeoutCount = _countTimedOut(ref, group);
    final roleTag = group.type.isComputedSelected
        ? (isPinned ? strings.preferred : strings.auto)
        : group.type.name;
    final groupLabel = labelCatalog.groupOf(group.name);
    final IrisLabelData? effectiveSummary;
    if (member == null || member.isEmpty) {
      effectiveSummary = null;
    } else if (effectiveNode.isEmpty || effectiveNode == member) {
      effectiveSummary = labelCatalog.nodeOf(member, groupName: group.name);
    } else {
      final memberLabel = labelCatalog.groups.containsKey(member)
          ? labelCatalog.groupOf(member)
          : labelCatalog.nodeOf(member, groupName: group.name);
      final exitLabel = labelCatalog.nodeOf(effectiveNode);
      effectiveSummary = IrisLabelData(
        raw: '$member → $effectiveNode',
        text: '${memberLabel.text} → ${exitLabel.text}',
        regions: exitLabel.regions,
        fallbackToRaw: exitLabel.fallbackToRaw,
      );
    }
    final headerBg = expanded
        ? scheme.irisSelectedBg
        : SurfaceLevel.card.colorOf(scheme);
    final primaryFg = expanded ? scheme.irisSelectedFg : scheme.onSurface;
    final secondaryFg = expanded
        ? scheme.irisSelectedSecondaryFg
        : scheme.onSurfaceVariant;
    final delayText = delay == null || delay == 0
        ? '—'
        : delay < 0
        ? delayFailureText(delay, strings)
        : '$delay ms';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          label: groupLabel.text,
          child: PressRegion(
            onTap: onToggle,
            child: ColoredBox(
              color: headerBg,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => _buildHeaderContent(
                    context,
                    narrow: constraints.maxWidth < 620,
                    groupLabel: groupLabel,
                    roleTag: roleTag,
                    isPinned: isPinned,
                    timeoutCount: timeoutCount,
                    effectiveSummary: effectiveSummary,
                    delay: delay,
                    delayText: delayText,
                    primaryFg: primaryFg,
                    secondaryFg: secondaryFg,
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: context.motionDuration(
            expanded ? IrisMotion.expand : IrisMotion.fast,
          ),
          curve: expanded ? IrisMotion.enter : IrisMotion.exit,
          alignment: Alignment.topCenter,
          child: expanded
              ? IrisNodesExpandedPanel(
                  group: group,
                  visibleGroup: visibleGroup,
                  labelCatalog: labelCatalog,
                  query: query,
                  isPinned: isPinned,
                  memberName: member,
                  effectiveNode: effectiveNode,
                  onQueryChanged: onQueryChanged,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  int _countTimedOut(WidgetRef ref, Group group) {
    final testUrl = ref.watch(realTestUrlProvider(group.testUrl));
    final map = ref.watch(
      delayDataSourceProvider.select((state) => state[testUrl]),
    );
    if (map == null || map.isEmpty) return 0;
    var count = 0;
    for (final proxy in group.all) {
      final value = map[proxy.name];
      if (value != null && value < 0) count++;
    }
    return count;
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({
    required this.label,
    required this.inverted,
    required this.emphasized,
  });

  final String label;
  final bool inverted;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final border = inverted
        ? scheme.irisSelectedFg.withValues(alpha: emphasized ? 0.65 : 0.35)
        : emphasized
        ? scheme.onSurface
        : scheme.irisHairline;
    final fg = inverted
        ? scheme.irisSelectedFg
        : emphasized
        ? scheme.onSurface
        : scheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: inverted
            ? scheme.irisSelectedFg.withValues(alpha: 0.12)
            : scheme.surfaceContainerHigh,
        shape: AppShape.xs.copyWith(side: BorderSide(color: border, width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: AppTextStyle.caption2
              .of(context, emphasized: emphasized)
              .toJetBrainsMono
              .copyWith(color: fg),
        ),
      ),
    );
  }
}
