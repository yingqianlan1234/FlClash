import 'dart:math';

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
import 'card.dart';
import 'common.dart';
import 'unfold.dart';

part 'list_header.dart';

const _headerInset = 10.0;
const _headerButtonInset = 4.0;
const _liftDistance = 16.0;
const _lastRowGrowth = _headerInset - proxyGridSpacing;

class ProxiesListView extends ConsumerWidget {
  const ProxiesListView({super.key, this.nodes = false});

  final bool nodes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final groups = ref.watch(
      proxiesListStateProvider.select((state) => state.groups),
    );
    final isSearching = ref.watch(
      queryProvider(QueryTag.proxies)
          .select((query) => SearchQuery(query).isNotEmpty),
    );
    return NullStatusSwitcher(
      isEmpty: groups.isEmpty,
      isSearching: isSearching,
      nullStatus: NullStatus(
        illustration: NullStatusIllustration.proxies,
        label:
            nodes &&
                ref.watch(
                      patchClashConfigProvider.select((state) => state.mode),
                    ) ==
                    Mode.direct
            ? appLocalizations.actionDirectMode
            : appLocalizations.nullTip(appLocalizations.proxies),
      ),
      child: nodes
          ? WidthBuilder(
              builder: (_, width) => width >= 960 && groups.length > 1
                  ? _GroupWorkspace(groups)
                  : _GroupList(groups, true),
            )
          : _GroupList(groups, false),
    );
  }
}

class _GroupWorkspace extends ConsumerWidget {
  const _GroupWorkspace(this.groups);

  final List<Group> groups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expanded = ref.watch(unfoldSetProvider);
    final active = groups
        .where((group) => expanded.contains(group.name))
        .firstOrNull;
    if (active == null) return _GroupList(groups, true);
    return Row(
      children: [
        SizedBox(
          width: 284,
          child: PrismListView(
            key: const PageStorageKey('node-groups'),
            padding: EdgeInsets.fromLTRB(
              16,
              context.contentTopPadding + 12,
              0,
              context.bottomInset,
            ),
            itemCount: groups.length,
            itemExtent: listHeaderHeight,
            itemBuilder: (context, index) {
              final group = groups[index];
              final selected = group.name == active.name;
              return Card(
                isSelected: selected,
                fillsSelection: true,
                fill: const Color(0x00000000),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                onPressed: () => ref
                    .read(proxiesActionProvider.notifier)
                    .updateCurrentUnfoldSet(
                      selected ? <String>{} : {group.name},
                    ),
                child: Row(
                  children: [
                    Expanded(
                      child: _GroupSummary(group: group, inverted: selected),
                    ),
                    if (selected) const SelectionBadge(),
                  ],
                ),
              );
            },
          ),
        ),
        Expanded(
          child: TweenAnimationBuilder<double>(
            key: ValueKey(active.name),
            duration: context.motionDuration(IrisMotion.arrival),
            curve: IrisMotion.enter,
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (_, value, child) => Opacity(opacity: value, child: child),
            child: _GroupList([active], true),
          ),
        ),
      ],
    );
  }
}

class _GroupList extends ConsumerStatefulWidget {
  final List<Group> groups;

  final bool nodes;

  const _GroupList(this.groups, this.nodes);

  @override
  ConsumerState<_GroupList> createState() => _GroupListState();
}

class _GroupListState extends ConsumerState<_GroupList> {
  late final ScrollController _controller;
  int _columns = 1;
  int _groupColumns = 1;
  double _gap = 0;
  double _selectionTarget = 0;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleChange(String groupName) {
    _autoScrollToGroup(groupName);
    final unfolded = <String>{
      if (!ref.read(unfoldSetProvider).contains(groupName)) groupName,
    };
    ref.read(proxiesActionProvider.notifier).updateCurrentUnfoldSet(unfolded);
  }

  double _getGroupOffset(String groupName) {
    if (!_controller.hasClients) {
      return 0;
    }
    final state = ref.read(proxiesListStateProvider);
    final rowExtent = getRowExtent(state.proxyCardType);
    final headerExtent = listHeaderHeight + _gap;
    return groupOffset(
      groups: widget.groups,
      groupName: groupName,
      groupColumns: _groupColumns,
      extentOf: (group) {
        if (!state.currentUnfoldSet.contains(group.name)) {
          return headerExtent;
        }
        final rowCount = (group.all.length + _columns - 1) ~/ _columns;
        return headerExtent + _rowsExtent(rowCount, rowExtent);
      },
    );
  }

  void _autoScrollToGroup(String groupName) {
    final pixels = _controller.position.pixels;
    final offset = _getGroupOffset(groupName);
    scrollToMakeVisible(
      _controller,
      containerHeight: max(
        _controller.position.viewportDimension - context.contentTopPadding,
        0,
      ),
      pixels: pixels,
      start: offset,
      end: offset + listHeaderHeight,
    );
  }

  void _scrollToGroupSelected(Group group) {
    final rowOffset = selectedRowOffset(
      proxies: group.all,
      selectedProxyName: ref.read(selectedProxyNameProvider(group.name)),
      columns: _columns,
      rowExtent: getRowExtent(ref.read(proxiesListStateProvider).proxyCardType),
    );
    if (rowOffset == null) {
      return;
    }
    final target = _getGroupOffset(group.name) + rowOffset;
    if (target <= _controller.position.maxScrollExtent) {
      animateScrollTo(_controller, target);
      return;
    }
    setState(() => _selectionTarget = target);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _selectionTarget == target) {
        animateScrollTo(_controller, target);
      }
    });
  }

  Widget _footer(BuildContext context) {
    final minimum = 16 + context.bottomInset;
    final target = _selectionTarget;
    if (target == 0)
      return SliverToBoxAdapter(child: SizedBox(height: minimum));
    return SliverLayoutBuilder(
      builder: (_, constraints) {
        final space =
            target +
            constraints.viewportMainAxisExtent -
            constraints.precedingScrollExtent;
        return SliverToBoxAdapter(child: SizedBox(height: max(minimum, space)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(unfoldSetProvider, (_, _) {
      if (_selectionTarget > 0) setState(() => _selectionTarget = 0);
    });
    final groups = widget.groups;
    final cardType = ref.watch(
      proxiesListStateProvider.select((state) => state.proxyCardType),
    );
    ref.watch(themeSettingProvider.select((state) => state.textScale));
    final viewMode = ref.watch(viewModeProvider);
    final proxiesLayout = ref.watch(
      proxiesStyleSettingProvider.select((state) => state.layout),
    );
    return WidthBuilder(
      builder: (_, maxWidth) {
        final gap = cardSpacingOf(context, viewMode);
        final margin = context.listInsets.margin;
        final width = max(maxWidth - margin * 2, 0.0);
        final groupColumns = widget.nodes
            ? 1
            : getGroupColumns(viewMode, width, gap);
        final groupWidth = (width - gap * (groupColumns - 1)) / groupColumns;
        final grid = getProxiesColumns(
          max(groupWidth - _headerInset * 2, 0),
          proxiesLayout,
        );
        final columns = !widget.nodes
            ? grid
            : viewMode == ViewMode.mobile
            ? 1
            : min(3, grid);
        _columns = columns;
        _groupColumns = groupColumns;
        _gap = gap;
        Widget buildGroup(Group group) => _GroupSliver(
          key: _GroupSliverKey(group.name),
          group: group,
          matrix: widget.nodes,
          columns: columns,
          cardType: cardType,
          gap: gap,
          onChange: _handleChange,
          onScrollToSelected: _scrollToGroupSelected,
        );
        Widget buildList({required List<Widget> slivers}) =>
            ArrivalCacheExtentBuilder(
              builder: (cacheExtent) => CustomScrollView(
                key: proxiesListStoreKey,
                controller: _controller,
                scrollCacheExtent: cacheExtent,
                slivers: slivers,
              ),
            );
        return Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          child: buildList(
            slivers: [
              PinnedHeaderSliver(
                child: SizedBox(height: context.contentTopPadding),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: margin),
                sliver: groupColumns == 1
                    ? SliverMainAxisGroup(
                        slivers: groups.map(buildGroup).toList(),
                      )
                    : SliverCrossAxisGroup(
                        slivers: [
                          for (
                            var column = 0;
                            column < groupColumns;
                            column++
                          ) ...[
                            if (column > 0)
                              SliverConstrainedCrossAxis(
                                maxExtent: gap,
                                sliver: const SliverToBoxAdapter(),
                              ),
                            SliverCrossAxisExpanded(
                              flex: 1,
                              sliver: SliverMainAxisGroup(
                                slivers: [
                                  for (
                                    var index = column;
                                    index < groups.length;
                                    index += groupColumns
                                  )
                                    buildGroup(groups[index]),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
              _footer(context),
            ],
          ),
        );
      },
    );
  }
}

double _rowsExtent(int rowCount, double rowExtent) =>
    rowCount == 0 ? 0 : rowCount * rowExtent + _lastRowGrowth;

class _GroupSliverKey extends ValueKey<String> {
  const _GroupSliverKey(super.value);
}

/// Watches only its own group's fold state, so folding one group leaves the
/// cards of every other group untouched, and keeps its rows sliver while the
/// inputs that shape it are equal.
class _GroupSliver extends ConsumerStatefulWidget {
  const _GroupSliver({
    super.key,
    required this.group,
    required this.matrix,
    required this.columns,
    required this.cardType,
    required this.gap,
    required this.onChange,
    required this.onScrollToSelected,
  });

  final Group group;
  final bool matrix;
  final int columns;
  final ProxyCardType cardType;
  final double gap;
  final void Function(String groupName) onChange;
  final ValueChanged<Group> onScrollToSelected;

  @override
  ConsumerState<_GroupSliver> createState() => _GroupSliverState();
}

class _GroupSliverState extends ConsumerState<_GroupSliver>
    with SingleTickerProviderStateMixin {
  Widget? _rows;
  (double, double)? _rowsShape;
  double _rowExtent = 0;
  late final _controller = AnimationController(
    vsync: this,
    value: ref.read(unfoldSetProvider).contains(widget.group.name) ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((_) => setState(() {}));
    ref.listenManual(
      unfoldSetProvider.select((state) => state.contains(widget.group.name)),
      (_, isExpand) => _handleUnfold(isExpand),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleUnfold(bool isExpand) {
    if (context.disableAnimations) {
      _controller.value = isExpand ? 1 : 0;
    } else if (isExpand) {
      _controller.animateTo(
        1,
        duration: const Duration(milliseconds: 240),
        curve: IrisMotion.trace,
      );
    } else {
      _controller.animateBack(
        0,
        duration: const Duration(milliseconds: 160),
        curve: IrisMotion.exit,
      );
    }
  }

  @override
  void didUpdateWidget(_GroupSliver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.group != oldWidget.group ||
        widget.columns != oldWidget.columns ||
        widget.cardType != oldWidget.cardType) {
      _rows = null;
    }
  }

  Widget _buildCard(Proxy proxy) {
    final group = widget.group;
    final cardType = widget.cardType;
    return MemoBuilder(
      inputs: [
        proxy,
        group.name,
        group.type,
        group.testUrl,
        cardType,
        widget.matrix,
      ],
      builder: (context) => SurfaceScope(
        level: context.raisedSurfaceLevel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ProxyCard(
                key: ValueKey('${group.name}.${proxy.name}'),
                matrix: widget.matrix,
                testUrl: group.testUrl,
                type: cardType,
                groupType: group.type,
                proxy: proxy,
                groupName: group.name,
              ),
            ),
            SizedBox(
              height: proxyGridSpacing,
              child: widget.matrix ? const Divider(height: 1) : null,
            ),
          ],
        ),
      ),
    );
  }

  /// Rows past the [count] the unfolding shows stay hidden until it settles,
  /// and build one after another behind the ones it shows.
  Widget _buildRows(double extent, double unfoldingExtent, int count) {
    final proxies = widget.group.all;
    final columns = widget.columns;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: _headerInset),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: proxyGridSpacing,
          mainAxisExtent: extent,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final row = index ~/ columns;
            final proxy = proxies[index];
            return UnfoldRow(
              key: ValueKey(proxy.name),
              motion: _controller,
              buildAfter: row < count
                  ? max(0.0, 1 - (row + 1) * extent / unfoldingExtent)
                  : min(0.6 + 0.1 * (row - count), 0.95),
              builder: (_) => _buildCard(proxy),
            );
          },
          childCount: proxies.length,
          addAutomaticKeepAlives: false,
          findChildIndexCallback: proxyIndexFinder(proxies),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupName = widget.group.name;
    final isExpand = ref.watch(
      unfoldSetProvider.select((state) => state.contains(groupName)),
    );
    final unfolded = _controller.isCompleted;
    Widget? rows;
    if (!_controller.isDismissed && widget.group.all.isNotEmpty) {
      final extent = getRowExtent(widget.cardType);
      final columns = widget.columns;
      final rowCount = (widget.group.all.length + columns - 1) ~/ columns;
      final visible = min(
        rowCount.toDouble(),
        MediaQuery.sizeOf(context).height / extent,
      );
      final count = min(rowCount, visible.floor() + 1);
      final unfoldingExtent =
          count * extent + (count == rowCount ? _lastRowGrowth : 0);
      if (_rows == null || _rowsShape != (extent, unfoldingExtent)) {
        _rows = _buildRows(extent, unfoldingExtent, count);
        _rowsShape = (extent, unfoldingExtent);
      }
      if (unfolded) {
        _rowExtent = extent;
      }
      rows = UnfoldSliver(
        motion: _controller,
        unfoldingExtent: unfoldingExtent,
        reach: AppCorner.xl.ap(context),
        decoration: ShapeDecoration(
          color: context.raisedSurfaceLevel.colorOf(context.colorScheme),
          shape: AppShape.vertical(
            top: AppCorner.none,
            bottom: AppCorner.xl.ap(context),
          ),
        ),
        sliver: SliverMainAxisGroup(
          slivers: [
            _rows!,
            const SliverToBoxAdapter(child: SizedBox(height: _lastRowGrowth)),
          ],
        ),
      );
    } else {
      _rows = null;
    }
    Widget buildHeader({double floating = 0, double lift = 0}) => SizedBox(
      height: listHeaderHeight,
      child: ListHeader(
        enterAnimated: false,
        floating: floating,
        lift: lift,
        onScrollToSelected: widget.onScrollToSelected,
        key: ValueKey(groupName),
        isExpand: isExpand,
        unfolded: unfolded,
        unfold: _controller,
        group: widget.group,
        onChange: widget.onChange,
      ),
    );
    return _buildGroup(isExpand, buildHeader, rows);
  }

  /// The cover keeps scrolled rows from showing around the pinned top corners.
  Widget _buildGroup(
    bool isExpand,
    Widget Function({double floating, double lift}) buildHeader,
    Widget? rows,
  ) {
    double fraction(double distance) =>
        (distance / _liftDistance).clamp(0.0, 1.0);
    Widget withHeader(Widget child) => SliverPadding(
      padding: EdgeInsets.only(bottom: widget.gap),
      sliver: SliverMainAxisGroup(
        slivers: [
          PinnedHeaderSliver(child: child),
          ?rows,
        ],
      ),
    );
    final columns = widget.columns;
    final rowCount = (widget.group.all.length + columns - 1) ~/ columns;
    final rowsExtent = isExpand ? _rowsExtent(rowCount, _rowExtent) : 0.0;
    final coversRows = !_controller.isDismissed;
    final groupExtent =
        listHeaderHeight +
        (coversRows ? _rowsExtent(rowCount, getRowExtent(widget.cardType)) : 0);
    (double, double, double, Color)? headerState;
    Widget? group;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final beyondCache =
            constraints.remainingCacheExtent <= 0 ||
            constraints.scrollOffset + constraints.cacheOrigin >= groupExtent;
        final under = isExpand
            ? constraints.scrollOffset + constraints.overlap
            : 0.0;
        final state = beyondCache
            ? null
            : (
                fraction(under),
                fraction(min(under, rowsExtent - under)),
                isExpand ? constraints.overlap : 0.0,
                context.surfaceLevel.colorOf(context.colorScheme),
              );
        if (group != null && state == headerState) {
          return group!;
        }
        headerState = state;
        if (state == null) {
          return group = coversRows
              ? withHeader(SizedBox(height: listHeaderHeight))
              : SliverPadding(
                  padding: EdgeInsets.only(bottom: groupExtent + widget.gap),
                );
        }
        final (floating, lift, cover, pageColor) = state;
        return group = withHeader(
          RepaintBoundary(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (coversRows)
                  Positioned(
                    top: -cover,
                    left: 0,
                    right: 0,
                    height: cover + listHeaderHeight / 2,
                    child: ColoredBox(color: pageColor),
                  ),
                buildHeader(floating: floating, lift: lift),
              ],
            ),
          ),
        );
      },
    );
  }
}
