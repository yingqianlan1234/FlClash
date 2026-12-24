part of 'list.dart';

class ListHeader extends ConsumerWidget {
  final Group group;

  final Function(String groupName) onChange;
  final ValueChanged<Group> onScrollToSelected;
  final bool isExpand;

  /// Whether the rows have settled under the header, squaring its bottom.
  final bool unfolded;

  final bool enterAnimated;

  /// How far the group's own rows have scrolled under the pinned header, as a
  /// fraction of the distance that rounds its bottom corners.
  final double floating;

  /// The shadow that lifts the header off the rows under it.
  final double lift;

  final Animation<double> unfold;

  const ListHeader({
    super.key,
    this.enterAnimated = true,
    this.floating = 0,
    this.lift = 0,
    required this.group,
    required this.onChange,
    required this.onScrollToSelected,
    required this.isExpand,
    required this.unfolded,
    required this.unfold,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupName = group.name;
    final isDelayTesting = ref.watch(
      delayTestingGroupsProvider.select((state) => state.contains(groupName)),
    );
    final colorScheme = context.colorScheme;
    final level = floating > 0
        ? SurfaceLevel.floatingOf(colorScheme)
        : context.raisedSurfaceLevel;
    final radius = AppCorner.xl.ap(context);
    final card = Card(
      enterActionsOnRight: true,
      enterAnimated: enterAnimated,
      key: key,
      radius: radius - _headerButtonInset,
      fill: const Color(0x00000000),
      child: Padding(
        padding: const EdgeInsets.all(_headerInset - _headerButtonInset),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                children: [
                  _GroupIcon(src: group.icon, name: groupName),
                  Flexible(child: _GroupSummary(group: group)),
                ],
              ),
            ),
            _GroupActions(
              isExpand: isExpand,
              unfold: unfold,
              isDelayTesting: isDelayTesting,
              group: group,
              onScrollToSelected: () => onScrollToSelected(group),
              onDelayTest: () {
                ref
                    .read(proxiesActionProvider.notifier)
                    .delayTestPageGroup(groupName);
              },
              onToggle: () {
                onChange(groupName);
              },
            ),
          ],
        ),
      ),
      onPressed: () {
        onChange(groupName);
      },
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: level.colorOf(colorScheme),
        shape: AppShape.vertical(
          top: radius,
          bottom: unfolded ? radius * floating : radius,
        ),
        shadows: lift == 0 ? null : _floatingShadows(colorScheme, lift),
      ),
      child: Padding(
        padding: const EdgeInsets.all(_headerButtonInset),
        child: SurfaceScope(
          // Card fills one level above its scope.
          level: SurfaceLevel.values[level.index - 1],
          child: Semantics(expanded: isExpand, child: card),
        ),
      ),
    );
  }
}

List<BoxShadow> _floatingShadows(ColorScheme colorScheme, double lift) {
  final strength = colorScheme.brightness == Brightness.dark ? 3.0 : 1.0;
  return [
    BoxShadow(
      color: colorScheme.shadow.withValues(alpha: 0.08 * strength * lift),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: colorScheme.shadow.withValues(alpha: 0.04 * strength * lift),
      blurRadius: 3,
      offset: const Offset(0, 1),
    ),
  ];
}

class _GroupIcon extends ConsumerWidget {
  const _GroupIcon({required this.src, required this.name});

  final String src;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iconStyle = ref.watch(
      proxiesStyleSettingProvider.select((state) => state.iconStyle),
    );
    return switch (iconStyle) {
      ProxiesIconStyle.filled => LayoutBuilder(
        builder: (_, constraints) {
          return Container(
            margin: const EdgeInsets.only(right: 12),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                height: constraints.maxHeight,
                width: constraints.maxWidth,
                alignment: Alignment.center,
                padding: EdgeInsets.all(6.ap(context)),
                decoration: ShapeDecoration(
                  color: context.raisedSurfaceLevel.colorOf(
                    context.colorScheme,
                  ),
                  shape: AppShape.all(AppCorner.xl.ap(context) - _headerInset),
                ),
                clipBehavior: Clip.antiAlias,
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: constraints.maxHeight - 12.ap(context),
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  child: CommonTargetIcon(
                    src: src,
                    fallback: GroupMonogram(name),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      ProxiesIconStyle.plain => Container(
        margin: const EdgeInsets.only(left: 2, right: 10),
        child: LayoutBuilder(
          builder: (_, constraints) {
            return IconTheme.merge(
              data: IconThemeData(
                size: constraints.maxHeight,
                color: context.colorScheme.primary,
              ),
              child: CommonTargetIcon(src: src, fallback: GroupMonogram(name)),
            );
          },
        ),
      ),
      // Lines the title up with the proxy card names below, which sit at the
      // row inset plus the card padding.
      ProxiesIconStyle.hidden => const SizedBox(width: 4),
    };
  }
}

class _GroupSummary extends StatelessWidget {
  const _GroupSummary({required this.group, this.inverted = false});

  final Group group;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IrisNameText(
          group.name,
          maxLines: 1,
          inverted: inverted,
          style: AppTextStyle.callout
              .of(context, emphasized: true)
              .copyWith(
                color: inverted ? scheme.irisSelectedFg : scheme.onSurface,
              ),
        ),
        const SizedBox(height: 2),
        Flexible(
          flex: 1,
          child: _SelectedProxyName(group: group, inverted: inverted),
        ),
      ],
    );
  }
}

class _SelectedProxyName extends ConsumerWidget {
  const _SelectedProxyName({required this.group, this.inverted = false});

  final Group group;
  final bool inverted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = ref.watch(selectedProxyNameProvider(group.name));
    final node = ref
        .watch(realSelectedProxyStateProvider(group.name))
        .proxyName;
    if (member == null || member.isEmpty) return const SizedBox.shrink();
    final name = node.isEmpty || node == member ? member : '$member → $node';
    final delay = ref.watch(
      delayProvider(proxyName: node, testUrl: group.testUrl),
    );
    final result = delay == null || delay == 0
        ? '—'
        : delay < 0
        ? delayFailureText(delay, context.appLocalizations)
        : '$delay ms';
    final scheme = context.colorScheme;
    final subColor = inverted
        ? scheme.irisSelectedSecondaryFg
        : scheme.onSurfaceVariant;
    return Row(
      children: [
        Flexible(
          child: IrisNameText(
            name,
            maxLines: 1,
            inverted: inverted,
            style: AppTextStyle.caption1
                .of(context, emphasized: true)
                .copyWith(color: subColor),
          ),
        ),
        if (node.isNotEmpty)
          Flexible(
            child: Text(
              '  $result',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context, emphasized: scheme.isFastOrErrorDelay(delay))
                  .toJetBrainsMono
                  .toTabular
                  .copyWith(
                    color:
                        scheme.delayColor(delay, inverted: inverted) ??
                        subColor,
                  ),
            ),
          ),
      ],
    );
  }
}

class _GroupActions extends ConsumerWidget {
  const _GroupActions({
    required this.isExpand,
    required this.unfold,
    required this.isDelayTesting,
    required this.group,
    required this.onScrollToSelected,
    required this.onDelayTest,
    required this.onToggle,
  });

  final bool isExpand;
  final Animation<double> unfold;
  final bool isDelayTesting;
  final Group group;
  final VoidCallback onScrollToSelected;
  final VoidCallback onDelayTest;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferred = group.type.isComputedSelected
        ? ref.watch(proxyNameProvider(group.name))
        : null;
    final fixed = preferred != null && preferred.isNotEmpty;
    final searching = ref.watch(
      queryProvider(
        QueryTag.proxies,
      ).select((value) => SearchQuery(value).isNotEmpty),
    );
    final strings = context.appLocalizations;
    return TonalButtonTheme(
      size: TonalButtonSize.compact,
      child: Row(
        children: [
          if (isExpand)
            TonalButtonGroup(
              size: TonalButtonSize.compact,
              children: [
                if (fixed)
                  IconButton(
                    tooltip: strings.auto,
                    onPressed: () {
                      final actions = ref.read(proxiesActionProvider.notifier);
                      actions.updateCurrentGroupName(group.name);
                      actions.changeProxyDebounce(group.name, '');
                    },
                    icon: const NeonIcon(AppGlyphs.refresh),
                  ),
                IconButton(
                  tooltip: context.appLocalizations.scrollToSelected,
                  onPressed: onScrollToSelected,
                  iconSize: 19,
                  icon: const GlyphIcon(AppGlyphs.locate),
                ),
                IconButton(
                  tooltip: searching
                      ? '${strings.delayTest} (${group.all.length})'
                      : strings.delayTest,
                  onPressed: isDelayTesting ? null : onDelayTest,
                  icon: isDelayTesting
                      ? const ActivityIndicator(size: 24)
                      : const NeonIcon(AppGlyphs.speed),
                ),
              ],
            )
          else
            Text(
              group.type.isComputedSelected
                  ? (fixed ? strings.preferred : strings.auto)
                  : group.type.name,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .toLight,
            ),
          const SizedBox(width: 6),
          ElasticPress(
            child: IconButton(
              tooltip: isExpand
                  ? context.appLocalizations.showLess
                  : context.appLocalizations.showMore,
              onPressed: onToggle,
              icon: RotationTransition(
                turns: unfold.drive(UnfoldMotion.chevronTurns),
                child: const GlyphIcon(Glyphs.caretDown, fill: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
