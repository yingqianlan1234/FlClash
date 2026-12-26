import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/widgets/current_outbound.dart' show isBuiltinOutbound;
import '../iris_motion.dart';
import 'iris_node_deck.dart';
import 'iris_node_members.dart';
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
  final _path = <String>[];
  final _queries = <String, String>{};
  PageStorageBucket _bucket = PageStorageBucket();
  double _direction = 1;
  int _jump = 0;
  Rect? _origin;
  final _history = <LocalHistoryEntry>[];
  ModalRoute<dynamic>? _route;
  bool _active = true;
  bool _wide = false;
  String? _current;
  String? _search;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (_route != route) _trim(0);
    _route = route;
    _active = PageActivityScope.isActiveOf(context);
  }

  void _trim(int depth) {
    while (_history.length > depth) {
      _history.removeLast().remove();
    }
  }

  void _syncHistory() {
    if (!mounted) return;
    final route = _route;
    final depth = !_active || _current == null || route == null
        ? 0
        : (_wide ? (_path.length - 1).clamp(0, _path.length) : _path.length) +
              (_search == null ? 0 : 1);
    _trim(depth);
    while (_history.length < depth) {
      final expected = _history.length + 1;
      late final LocalHistoryEntry entry;
      entry = LocalHistoryEntry(
        impliesAppBarDismissal: false,
        onRemove: () {
          if (_history.lastOrNull != entry || _history.length != expected)
            return;
          _history.removeLast();
          if (mounted && _active && _current != null) _back();
        },
      );
      _history.add(entry);
      route!.addLocalHistoryEntry(entry);
    }
  }

  @override
  void dispose() {
    _trim(0);
    super.dispose();
  }

  void _reset() {
    _current = _search = null;
    _trim(0);
    _path.clear();
    _queries.clear();
    _bucket = PageStorageBucket();
  }

  void _browse(String name, {bool replace = false}) {
    setState(() {
      if (replace) _path.clear();
      final index = _path.indexOf(name);
      if (index < 0) {
        _path.add(name);
      } else {
        _path.removeRange(index + 1, _path.length);
      }
      _current = name;
      _search = (_queries[name] ?? '').isEmpty ? null : name;
    });
    _syncHistory();
  }

  void _toggleSearch() {
    setState(() {
      if (_search != null) _queries.remove(_search);
      _search = _search == null ? _current : null;
    });
    _syncHistory();
  }

  void _back() {
    if (_search != null) return _toggleSearch();
    if (_path.length <= (_wide ? 1 : 0)) return;
    setState(() {
      _direction = -1;
      _path.removeLast();
      _current = _path.lastOrNull;
      _search = (_queries[_current] ?? '').isEmpty ? null : _current;
    });
    _syncHistory();
  }

  @override
  Widget build(BuildContext context) {
    final profileId = ref.read(currentProfileIdProvider);
    ref.listen(currentProfileIdProvider, (_, _) => setState(_reset));
    ref.listen(currentPageLabelProvider, (_, page) {
      if (page != PageLabel.proxies) setState(_reset);
    });
    final strings = context.appLocalizations;
    final groups = ref.watch(currentGroupsStateProvider.select((s) => s.value));
    final visible = ref.watch(
      visibleGroupsStateProvider.select((s) => s.value),
    );
    final mode = ref.watch(patchClashConfigProvider.select((s) => s.mode));
    final byName = {for (final g in groups) g.name: g};
    ref.listen(unfoldSetProvider, (_, names) {
      if (ref.read(currentProfileIdProvider) != profileId) return;
      final name = names.where(byName.containsKey).firstOrNull;
      if (name != null) _browse(name, replace: true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncHistory());
    if (widget.isLoading || widget.isUnlisted || groups.isEmpty) {
      _current = _search = null;
    }
    if (widget.isLoading) {
      return const Center(child: ActivityIndicator(size: 28));
    }
    if (widget.isUnlisted) return const SizedBox.shrink();
    final stale = _path.indexWhere((name) => !byName.containsKey(name));
    if (stale >= 0) _path.removeRange(stale, _path.length);
    if (groups.isEmpty) {
      return Center(
        child: mode == Mode.direct
            ? PressRegion(
                onTap: () => ref
                    .read(setupActionProvider.notifier)
                    .changeMode(Mode.rule),
                child: Text(
                  '${strings.actionDirectMode}  →  ${Mode.rule.label}',
                ),
              )
            : Text(strings.nullTip(strings.proxies)),
      );
    }
    final all = ref.watch(groupsProvider);
    final source = all.isEmpty ? groups : all;
    final index = {for (final g in source) g.name};
    final catalog = resolveIrisLabelCatalog(
      groupNames: index.toList(),
      nodesByGroup: {
        for (final g in source) g.name: [for (final p in g.all) p.name],
      },
    );
    final count = {
      for (final g in groups)
        for (final p in classifyNodeMembers(
          g.all,
          index,
          isBuiltinOutbound,
        ).nodes)
          p.name,
    }.length;
    final style = ref.watch(proxiesStyleSettingProvider);
    final toolbar = _NodesToolbarStrip(
      groupCount: groups.length,
      nodeCount: count,
      mode: mode,
      style: style,
      onSortSelected: (v) => ref
          .read(proxiesStyleSettingProvider.notifier)
          .update((s) => s.copyWith(sortType: v)),
      onToggleHideTimeout: () => ref
          .read(proxiesStyleSettingProvider.notifier)
          .update((s) => s.copyWith(hideTimeoutProxies: !s.hideTimeoutProxies)),
    );
    return IrisDotCanvas(
      child: PageStorage(
        bucket: _bucket,
        child: LayoutBuilder(
          builder: (context, box) {
            return _layout(context, box, groups, visible, catalog, toolbar);
          },
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    BoxConstraints box,
    List<Group> groups,
    List<Group> visible,
    IrisLabelCatalog catalog,
    Widget toolbar,
  ) {
    final wide = box.maxWidth >= 840;
    final current = _path.lastOrNull ?? (wide ? groups.first.name : null);
    _wide = wide;
    _current = current;
    if (_search != current) _search = null;
    final active = groups.indexWhere((g) => g.name == current);
    final back = _path.length > (wide ? 1 : 0);
    final bottom = context.bottomInset + 24;
    void switchTo(int i) {
      _jump = wide ? active - i : 0;
      _direction = i < active ? -1 : 1;
      _browse(groups[i].name, replace: true);
    }

    final deck = PrismListView(
      key: const PageStorageKey(('deck',)),
      padding: EdgeInsets.only(bottom: bottom),
      itemExtent: 110,
      itemCount: groups.length,
      itemBuilder: (_, i) => Builder(
        builder: (ctx) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GroupSign(
            key: ValueKey('node-group-${groups[i].name}'),
            group: groups[i],
            catalog: catalog,
            number: i + 1,
            active: i == active,
            railOffset: _jump * 110.0,
            onTap: () {
              if (!wide) {
                final render = ctx.findRenderObject()! as RenderBox;
                _origin =
                    render.localToGlobal(
                      Offset.zero,
                      ancestor: Scrollable.of(ctx).context.findRenderObject(),
                    ) &
                    render.size;
              }
              switchTo(i);
            },
          ),
        ),
      ),
    );

    Widget workbench(Group g) => _bench(
      context,
      groups,
      active,
      wide,
      back,
      catalog,
      switchTo,
      _panel(g, catalog, visible, groups),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        MediaQuery.paddingOf(context).top + 12,
        14,
        0,
      ),
      child: Column(
        children: [
          SizedBox(width: double.infinity, child: toolbar),
          const SizedBox(height: 10),
          Expanded(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(width: 268, child: deck),
                      const SizedBox(width: 16),
                      Expanded(child: workbench(groups[active])),
                    ],
                  )
                : AnimatedSwitcher(
                    duration: Duration(
                      milliseconds: context.disableAnimations ? 100 : 260,
                    ),
                    reverseDuration: Duration(
                      milliseconds: context.disableAnimations ? 80 : 200,
                    ),
                    transitionBuilder: _morph,
                    child: current == null ? deck : workbench(groups[active]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _morph(Widget child, Animation<double> a) {
    final isDeck = child.key == const PageStorageKey(('deck',));
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (context, body) {
        final t =
            (a.status == AnimationStatus.reverse
                    ? IrisMotion.exit
                    : IrisMotion.enter)
                .transform(a.value);
        if (isDeck || context.disableAnimations) {
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, context.disableAnimations ? 0 : 12 * (1 - t)),
              child: body,
            ),
          );
        }
        return LayoutBuilder(
          builder: (_, bounds) {
            final full = Offset.zero & bounds.biggest;
            final rect = Rect.lerp(_origin ?? full, full, t)!;
            return ClipRect(
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: rect,
                    child: Opacity(
                      opacity: t,
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          minHeight: full.height,
                          maxHeight: full.height,
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _bench(
    BuildContext context,
    List<Group> groups,
    int active,
    bool wide,
    bool back,
    IrisLabelCatalog catalog,
    ValueChanged<int> switchTo,
    Widget panel,
  ) {
    final strings = context.appLocalizations;
    final bottom = context.bottomInset + 24;
    final g = groups[active];
    return Column(
      children: [
        Row(
          children: [
            if (back)
              Semantics(
                button: true,
                label: strings.back,
                child: PressRegion(
                  key: const ValueKey('group-back'),
                  onTap: _back,
                  child: const SizedBox.square(
                    dimension: 44,
                    child: Center(child: GlyphIcon(AppGlyphs.chevronBack)),
                  ),
                ),
              ),
            if (!wide)
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: GroupTabs(
                    groups: groups,
                    catalog: catalog,
                    index: active,
                    onTap: switchTo,
                  ),
                ),
              )
            else if (back)
              Expanded(
                child: Text(
                  catalog.groupOf(_path[_path.length - 2]).text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: context.motionDuration(const Duration(milliseconds: 180)),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              fit: StackFit.expand,
              children: [...previous, ?current],
            ),
            switchInCurve: IrisMotion.shift,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: AnimatedBuilder(
                animation: a,
                builder: (_, body) => Transform.translate(
                  offset: Offset(
                    context.disableAnimations
                        ? 0
                        : 12 * _direction * (1 - a.value),
                    0,
                  ),
                  child: body,
                ),
                child: child,
              ),
            ),
            child: SingleChildScrollView(
              key: PageStorageKey(g.name),
              padding: EdgeInsets.only(bottom: bottom),
              child: panel,
            ),
          ),
        ),
      ],
    );
  }

  Widget _panel(
    Group g,
    IrisLabelCatalog catalog,
    List<Group> visible,
    List<Group> groups,
  ) => Consumer(
    builder: (context, ref, _) {
      final member = ref.watch(selectedProxyNameProvider(g.name));
      final exit = ref.watch(realSelectedProxyStateProvider(g.name)).proxyName;
      final pinned =
          g.type.isComputedSelected &&
          (ref.watch(proxyNameProvider(g.name))?.isNotEmpty ?? false);
      String label(String name) => catalog.groups.containsKey(name)
          ? catalog.groupOf(name).text
          : catalog.nodeOf(name, groupName: g.name).text;
      final chain = [
        catalog.groupOf(g.name).text,
        if (member != null && member.isNotEmpty) label(member),
        if (exit.isNotEmpty && exit != member) label(exit),
      ].join('  ›  ');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ClipRect(
              child: AnimatedSwitcher(
                duration: context.motionDuration(IrisMotion.fast),
                transitionBuilder: (child, a) => SlideTransition(
                  position: Tween(
                    begin: const Offset(0, .6),
                    end: Offset.zero,
                  ).animate(a),
                  child: FadeTransition(opacity: a, child: child),
                ),
                child: Text(
                  chain,
                  key: ValueKey(chain),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline.of(context, emphasized: true),
                ),
              ),
            ),
          ),
          IrisNodesExpandedPanel(
            group: g,
            visibleGroup:
                visible.where((v) => v.name == g.name).firstOrNull ?? g,
            labelCatalog: catalog,
            searching: _search == g.name,
            toggleSearch: _toggleSearch,
            query: _queries[g.name] ?? '',
            isPinned: pinned,
            memberName: member,
            effectiveNode: exit,
            onQueryChanged: (q) => setState(() => _queries[g.name] = q),
            targets: groups.map((g) => g.name).toSet(),
            onEnter: (name) {
              if (_path.isEmpty) _path.add(g.name);
              _browse(name);
            },
          ),
        ],
      );
    },
  );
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
            Flexible(
              child: Text(
                strings.nodesSummary(groupCount, nodeCount),
                style: AppTextStyle.caption1
                    .of(context)
                    .toTabular
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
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
      child: Wrap(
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
