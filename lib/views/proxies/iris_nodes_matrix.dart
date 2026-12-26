import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/custom_proxy_names.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../iris_motion.dart';
import 'card.dart';
import 'iris_node_frame.dart';

bool _isAddableProxy(Proxy proxy, {required bool isCustomProfile}) {
  return (proxy.providerName != null || !isCustomProfile) &&
      !reservedCustomProxyNames.contains(proxy.name) &&
      GroupTypeExtension.getGroupType(proxy.type) == null;
}

int nodeColumns(double width) => width >= 820
    ? 3
    : width >= 480
    ? 2
    : 1;

class IrisNodesHairlineMatrix extends StatefulWidget {
  const IrisNodesHairlineMatrix({
    super.key,
    required this.group,
    required this.proxies,
    required this.controller,
    required this.labelCatalog,
  });

  final Group group;
  final List<Proxy> proxies;
  final ListController controller;
  final IrisLabelCatalog labelCatalog;

  @override
  State<IrisNodesHairlineMatrix> createState() => _MatrixState();
}

class _MatrixState extends State<IrisNodesHairlineMatrix>
    with SingleTickerProviderStateMixin {
  late final _arrival = AnimationController(
    vsync: this,
    duration: IrisMotion.arrival,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.disableAnimations) {
      _arrival.value = 1;
    } else if (_arrival.isDismissed) {
      _arrival.forward();
    }
  }

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  Map<String, int> _before = {};
  @override
  void didUpdateWidget(IrisNodesHairlineMatrix oldWidget) {
    super.didUpdateWidget(oldWidget);
    _before = oldWidget.proxies.length == widget.proxies.length
        ? {for (final (i, p) in oldWidget.proxies.indexed) p.name: i}
        : {};
  }

  Widget _cell(int index, int columns) {
    final p = widget.proxies[index];
    final from = _before[p.name] ?? index;
    return TweenAnimationBuilder<Offset>(
      key: ValueKey(p.name),
      duration: context.motionDuration(IrisMotion.peer),
      curve: IrisMotion.shift,
      tween: Tween(
        begin: Offset(
          (from % columns - index % columns).toDouble(),
          (from ~/ columns - index ~/ columns).toDouble(),
        ),
        end: Offset.zero,
      ),
      builder: (_, offset, body) =>
          FractionalTranslation(translation: offset, child: body),
      child: _NodeMatrixCell(
        key: ValueKey('${widget.group.name}.${p.name}'),
        group: widget.group,
        proxy: p,
        labelCatalog: widget.labelCatalog,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final proxies = widget.proxies;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = nodeColumns(constraints.crossAxisExtent);
        final rowCount = (proxies.length + columns - 1) ~/ columns;
        return SliverPrismList(
          listController: widget.controller,
          itemCount: rowCount,
          itemBuilder: (_, row) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _RowEntrance(
              index: row,
              arrival: _arrival,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var col = 0; col < columns; col++) ...[
                      if (col > 0) const SizedBox(width: 6),
                      Expanded(
                        child: row * columns + col < proxies.length
                            ? _cell(row * columns + col, columns)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NodeMatrixCell extends ConsumerStatefulWidget {
  const _NodeMatrixCell({
    super.key,
    required this.group,
    required this.proxy,
    required this.labelCatalog,
  });

  final Group group;
  final Proxy proxy;
  final IrisLabelCatalog labelCatalog;

  @override
  ConsumerState<_NodeMatrixCell> createState() => _NodeMatrixCellState();
}

class _NodeMatrixCellState extends ConsumerState<_NodeMatrixCell> {
  bool _hovered = false;
  bool _pressed = false;

  void _select() {
    selectGroupProxy(
      ref,
      groupName: widget.group.name,
      groupType: widget.group.type,
      proxyName: widget.proxy.name,
    );
  }

  void _testSingle() {
    ref
        .read(proxiesActionProvider.notifier)
        .proxyDelayTest(widget.proxy, widget.group.testUrl);
  }

  List<PopupMenuItem> _menuItems(
    BuildContext context, {
    required bool inUse,
    required bool pinned,
    required bool addable,
  }) {
    final strings = context.appLocalizations;
    final group = widget.group;
    final proxy = widget.proxy;
    return [
      if (group.type == GroupType.Selector)
        PopupMenuItem(
          glyph: AppGlyphs.checkCircle,
          label: strings.select,
          checked: inUse,
          onPressed: _select,
        )
      else if (group.type.isComputedSelected)
        PopupMenuItem(
          glyph: AppGlyphs.pin,
          label: strings.preferred,
          checked: pinned,
          onPressed: _select,
        ),
      PopupMenuItem(
        glyph: AppGlyphs.speed,
        label: strings.delayTest,
        onPressed: _testSingle,
      ),
      if (addable)
        PopupMenuItem(
          glyph: AppGlyphs.listAdd,
          label: strings.addToLocalProxies,
          onPressed: () {
            final actions = ref.read(proxiesActionProvider.notifier);
            globalState.safeRun(() => actions.addToLocalProxies(proxy.name));
          },
        ),
    ];
  }

  Widget _buildBody(
    BuildContext context, {
    required bool inUse,
    required bool pinned,
    required String subtitle,
    required int? delay,
    required DelayTestPhase? phase,
  }) {
    final scheme = context.colorScheme;
    final fg = scheme.onSurface;
    final subFg = scheme.onSurfaceVariant;
    return NodeFrame(
      active: inUse,
      hover: _hovered,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 6,
              children: [
                Expanded(
                  child: IrisNameText(
                    widget.proxy.name,
                    resolved: widget.labelCatalog.nodeOf(
                      widget.proxy.name,
                      groupName: widget.group.name,
                    ),
                    inverted: false,
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: true)
                        .copyWith(color: fg),
                  ),
                ),
                if (pinned)
                  GlyphIcon(
                    AppGlyphs.pin,
                    size: 14,
                    color: inUse ? fg : scheme.onSurfaceVariant,
                    fill: inUse ? 1 : 0,
                  )
                else if (inUse)
                  TweenAnimationBuilder<double>(
                    duration: context.motionDuration(IrisMotion.feedback),
                    curve: IrisMotion.enter,
                    tween: Tween(begin: 0, end: 1),
                    builder: (_, t, child) =>
                        Transform.scale(scale: t, child: child),
                    child: GlyphIcon(
                      AppGlyphs.check,
                      size: 15,
                      color: fg,
                      fill: 1,
                    ),
                  ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 8,
              children: [
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: subFg),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 56),
                  child: Align(
                    widthFactor: 1,
                    alignment: AlignmentDirectional.centerEnd,
                    child: IrisSwitcher(
                      duration: IrisMotion.feedback,
                      reverseDuration: IrisMotion.feedback,
                      switchInCurve: IrisMotion.enter,
                      child: _MatrixDelayChip(
                        key: ValueKey((delay, phase)),
                        delay: delay,
                        phase: phase,
                        inverted: false,
                        tooltip: context.appLocalizations.delayTest,
                        onTap: _testSingle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final proxy = widget.proxy;
    final inUse = ref.watch(
      selectedProxyNameProvider(group.name)
          .select((name) => name == proxy.name),
    );
    final pinned =
        group.type.isComputedSelected &&
        ref.watch(
          proxyNameProvider(group.name).select((name) => name == proxy.name),
        );
    final delay = ref.watch(
      delayProvider(proxyName: proxy.name, testUrl: group.testUrl),
    );
    final phase = ref.watch(
      delayTestPhaseProvider(proxyName: proxy.name, testUrl: group.testUrl),
    );
    final isCustomProfile = ref.watch(
      currentProfileProvider.select(
        (profile) => profile?.type == ProfileType.custom,
      ),
    );
    final subtitle = proxy.type;
    final labelData = widget.labelCatalog.nodeOf(
      proxy.name,
      groupName: group.name,
    );
    return ContextMenuRegion(
      menuItems: _menuItems(
        context,
        inUse: inUse,
        pinned: pinned,
        addable: _isAddableProxy(proxy, isCustomProfile: isCustomProfile),
      ),
      child: Semantics(
        button: true,
        selected: inUse,
        label: '${labelData.text}, $subtitle',
        child: PressRegion(
          onTap: _select,
          onHover: (value) => setState(() => _hovered = value),
          onPressChange: (value) => setState(() => _pressed = value),
          child: AnimatedScale(
            scale: _pressed ? 0.985 : 1,
            duration: context.motionDuration(IrisMotion.press),
            curve: IrisMotion.enter,
            child: _buildBody(
              context,
              inUse: inUse,
              pinned: pinned,
              subtitle: subtitle,
              delay: delay,
              phase: phase,
            ),
          ),
        ),
      ),
    );
  }
}

class _MatrixDelayChip extends StatelessWidget {
  const _MatrixDelayChip({
    super.key,
    required this.delay,
    required this.phase,
    required this.inverted,
    required this.tooltip,
    required this.onTap,
  });

  final int? delay;
  final DelayTestPhase? phase;
  final bool inverted;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final strings = context.appLocalizations;
    final subFg = inverted
        ? scheme.irisSelectedSecondaryFg
        : scheme.onSurfaceVariant;
    final fg = inverted ? scheme.irisSelectedFg : scheme.onSurface;
    if (phase == DelayTestPhase.running) {
      return SizedBox(
        width: 24,
        height: 16,
        child: context.disableAnimations
            ? Semantics(
                label: strings.testingDelay,
                child: NeonIcon(AppGlyphs.speed, size: 14, color: fg),
              )
            : ProbePulse(inverted: inverted),
      );
    }
    if (phase == DelayTestPhase.queued) {
      return GlyphIcon(AppGlyphs.clock, size: 14, color: subFg);
    }
    final label = delay == null || delay == 0
        ? '—'
        : delay! < 0
        ? delayFailureText(delay!, strings)
        : '$delay ms';
    return HoverTooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                label,
                maxLines: 1,
                style: AppTextStyle.caption1
                    .of(context, emphasized: scheme.isFastOrErrorDelay(delay))
                    .toJetBrainsMono
                    .toTabular
                    .copyWith(
                      color:
                          scheme.delayColor(delay, inverted: inverted) ?? subFg,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RowEntrance extends StatelessWidget {
  const _RowEntrance({
    required this.index,
    required this.arrival,
    required this.child,
  });
  final int index;
  final Animation<double> arrival;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (index >= 5 || context.disableAnimations || arrival.isCompleted)
      return child;
    final curve = IrisMotion.row(index);
    return AnimatedBuilder(
      animation: arrival,
      builder: (_, body) {
        final t = curve.transform(arrival.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, IrisMotion.lift * (1 - t)),
            child: body,
          ),
        );
      },
      child: child,
    );
  }
}
