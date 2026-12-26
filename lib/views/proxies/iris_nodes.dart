import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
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
    final summary = Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 16),
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            strings.nodesSummary(groups.length, count),
            style: AppTextStyle.subheadline.of(context),
          ),
          Text('· ${mode.label}', style: AppTextStyle.subheadline.of(context)),
          _AppliedFilters(style: style),
        ],
      ),
    );
    return IrisDotCanvas(
      child: PageStorage(
        bucket: _bucket,
        child: LayoutBuilder(
          builder: (context, box) {
            return _layout(context, box, groups, visible, catalog, summary);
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
    Widget summary,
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

    final deck = Column(
      key: const ValueKey('deck'),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.appLocalizations.nodes,
                  style: AppTextStyle.title2.of(context, emphasized: true),
                ),
              ),
              _Filters(compact: wide || box.maxWidth < 350),
            ],
          ),
        ),
        Expanded(
          child: CustomScrollView(
            key: const PageStorageKey(('deck',)),
            slivers: [
              SliverToBoxAdapter(child: summary),
              SliverPrismList(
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
                                ancestor: context.findRenderObject(),
                              ) &
                              render.size;
                          _origin = _origin!.shift(
                            Offset(
                              -16,
                              -MediaQuery.paddingOf(context).top - 20,
                            ),
                          );
                        }
                        switchTo(i);
                      },
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: bottom)),
            ],
          ),
        ),
      ],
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
        16,
        MediaQuery.paddingOf(context).top + 20,
        16,
        0,
      ),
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
    );
  }

  Widget _morph(Widget child, Animation<double> a) {
    final isDeck = child.key == const ValueKey('deck');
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
    final g = groups[active];
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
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
                  child: PressRegion(
                    key: const ValueKey('group-picker'),
                    onTap: () async {
                      final name = await showNestedSheet<String>(
                        context,
                        builder: (ctx) => SelectionSheet<String>(
                          title: strings.proxyGroup,
                          sections: [
                            SelectionSection(
                              items: [for (final group in groups) group.name],
                            ),
                          ],
                          labelBuilder: (name) => catalog.groupOf(name).text,
                          selectedOf: (_) => g.name,
                          onSelected: Navigator.of(ctx).pop,
                        ),
                      );
                      if (!mounted ||
                          name == null ||
                          name == g.name ||
                          _current != g.name)
                        return;
                      final latest = ref.read(currentGroupsStateProvider).value;
                      if (latest.any((v) => v.name == name))
                        switchTo(groups.indexWhere((v) => v.name == name));
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              catalog.groupOf(g.name).text,
                              style: AppTextStyle.title3.of(
                                context,
                                emphasized: true,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const GlyphIcon(AppGlyphs.chevronDown, size: 16),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Expanded(
                  child: back
                      ? Text(catalog.groupOf(g.name).text)
                      : const SizedBox.shrink(),
                ),
              Tooltip(
                message: strings.search,
                child: PressRegion(
                  key: const ValueKey('node-search'),
                  onTap: _toggleSearch,
                  child: const SizedBox.square(
                    dimension: 44,
                    child: Center(child: GlyphIcon(Glyphs.search)),
                  ),
                ),
              ),
              if (!wide) const _Filters(compact: true),
            ],
          ),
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
            child: KeyedSubtree(key: ValueKey(g.name), child: panel),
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
      return IrisNodesExpandedPanel(
        group: g,
        visibleGroup: visible.where((v) => v.name == g.name).firstOrNull ?? g,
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
      );
    },
  );
}

String _sortLabel(BuildContext context, ProxiesSortType type) {
  final s = context.appLocalizations;
  return switch (type) {
    ProxiesSortType.none => s.defaultText,
    ProxiesSortType.delay => s.delay,
    ProxiesSortType.name => s.name,
  };
}

class _AppliedFilters extends ConsumerWidget {
  const _AppliedFilters({required this.style});
  final ProxiesStyleProps style;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(proxiesStyleSettingProvider.notifier);
    Widget undo(String label, VoidCallback clear) => PressRegion(
      onTap: clear,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Align(widthFactor: 1, child: Text('$label ×')),
      ),
    );
    return Wrap(
      spacing: 12,
      children: [
        if (style.sortType != ProxiesSortType.none)
          undo(
            _sortLabel(context, style.sortType),
            () => notifier.update(
              (s) => s.copyWith(sortType: ProxiesSortType.none),
            ),
          ),
        if (style.hideTimeoutProxies)
          undo(
            context.appLocalizations.hideTimeoutProxies,
            () => notifier.update((s) => s.copyWith(hideTimeoutProxies: false)),
          ),
      ],
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters({required this.compact});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.appLocalizations;
    final style = ref.watch(proxiesStyleSettingProvider);
    final n =
        (style.sortType == ProxiesSortType.none ? 0 : 1) +
        (style.hideTimeoutProxies ? 1 : 0);
    return Tooltip(
      message: s.nodeFilters,
      child: PressRegion(
        key: const ValueKey('node-filters'),
        onTap: () => showNestedSheet<void>(
          context,
          builder: (_) => Scaffold(
            title: s.nodeFilters,
            body: Consumer(
              builder: (context, ref, _) {
                final state = ref.watch(proxiesStyleSettingProvider);
                final notifier = ref.read(proxiesStyleSettingProvider.notifier);
                Widget choice(String label, bool selected, VoidCallback tap) =>
                    Semantics(
                      selected: selected,
                      button: true,
                      child: PressRegion(
                        onTap: tap,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Row(
                            children: [
                              Expanded(child: Text(label)),
                              if (selected) const GlyphIcon(AppGlyphs.check),
                            ],
                          ),
                        ),
                      ),
                    );
                return ListView(
                  padding: context.listInsets.page().copyWith(
                    top: context.contentTopPadding,
                  ),
                  children: [
                    Text(
                      s.sortMembers,
                      style: AppTextStyle.headline.of(context),
                    ),
                    for (final type in ProxiesSortType.values)
                      choice(
                        _sortLabel(context, type),
                        state.sortType == type,
                        () =>
                            notifier.update((v) => v.copyWith(sortType: type)),
                      ),
                    const SizedBox(height: 12),
                    choice(
                      s.hideTimeoutProxies,
                      state.hideTimeoutProxies,
                      () => notifier.update(
                        (v) => v.copyWith(
                          hideTimeoutProxies: !v.hideTimeoutProxies,
                        ),
                      ),
                    ),
                    choice(
                      s.reset,
                      false,
                      () => notifier.update(
                        (v) => v.copyWith(
                          sortType: ProxiesSortType.none,
                          hideTimeoutProxies: false,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              const GlyphIcon(AppGlyphs.filter, size: 18),
              if (!compact && MediaQuery.textScalerOf(context).scale(16) < 20)
                Text(
                  s.nodeFilters,
                  style: AppTextStyle.subheadline.of(context),
                ),
              if (n > 0) Text('$n'),
            ],
          ),
        ),
      ),
    );
  }
}
