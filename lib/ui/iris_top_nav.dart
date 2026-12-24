import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

import 'fonts.dart';
import 'iris_theme.dart';

const irisTopNavHeight = 44.0;

class IrisTopNavDestination {
  const IrisTopNavDestination({
    required this.label,
    required this.glyph,
    this.badgeAlert = false,
  });

  final String label;
  final Glyph glyph;
  final bool badgeAlert;
}

class IrisTopNavScope extends InheritedWidget {
  const IrisTopNavScope({
    super.key,
    required this.provided,
    required super.child,
  });

  final bool provided;

  static bool isProvided(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<IrisTopNavScope>()?.provided ??
      false;

  @override
  bool updateShouldNotify(IrisTopNavScope oldWidget) =>
      provided != oldWidget.provided;
}

class IrisTopNavBrand extends StatelessWidget {
  const IrisTopNavBrand({
    super.key,
    required this.title,
    required this.running,
    required this.compact,
    this.onTap,
  });

  final String title;
  final bool running;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(
              color: running ? scheme.onSurface : Colors.transparent,
              shape: AppShape.full.copyWith(
                side: BorderSide(
                  color: running ? scheme.onSurface : scheme.onSurfaceVariant,
                  width: 1.5,
                ),
              ),
            ),
            child: const SizedBox.square(dimension: 8),
          ),
          if (!compact) ...[
            const SizedBox(width: 8),
            Text(
              title,
              maxLines: 1,
              softWrap: false,
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .toJetBrainsMono
                  .copyWith(color: scheme.onSurface, letterSpacing: 0.4),
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return PressRegion(onTap: onTap, child: content);
  }
}

class IrisTopNavStrip extends StatefulWidget {
  const IrisTopNavStrip({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    this.compact = false,
  });

  final List<IrisTopNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool compact;

  @override
  State<IrisTopNavStrip> createState() => _IrisTopNavStripState();
}

class _IrisTopNavStripState extends State<IrisTopNavStrip> {
  final _rowKey = GlobalKey();
  late List<GlobalKey> _itemKeys;
  double _indicatorLeft = 0;
  double _indicatorWidth = 0;
  bool _hasMetrics = false;

  @override
  void initState() {
    super.initState();
    _itemKeys = _buildKeys(widget.destinations.length);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(covariant IrisTopNavStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.destinations.length != widget.destinations.length) {
      _itemKeys = _buildKeys(widget.destinations.length);
      _hasMetrics = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  List<GlobalKey> _buildKeys(int count) =>
      List<GlobalKey>.generate(count, (_) => GlobalKey());

  void _measure() {
    if (!mounted || widget.destinations.isEmpty) return;
    final index = widget.selectedIndex.clamp(0, _itemKeys.length - 1);
    final rowBox = _rowKey.currentContext?.findRenderObject();
    final itemBox = _itemKeys[index].currentContext?.findRenderObject();
    if (rowBox is! RenderBox || itemBox is! RenderBox || !itemBox.hasSize) {
      return;
    }
    final offset = itemBox.localToGlobal(Offset.zero, ancestor: rowBox);
    const inset = 10.0;
    final left = offset.dx + inset;
    final width = (itemBox.size.width - inset * 2).clamp(
      16.0,
      itemBox.size.width,
    );
    if (!_hasMetrics ||
        (left - _indicatorLeft).abs() > 0.5 ||
        (width - _indicatorWidth).abs() > 0.5) {
      setState(() {
        _indicatorLeft = left;
        _indicatorWidth = width;
        _hasMetrics = true;
      });
    }
  }

  KeyEventResult _handleArrowKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
      LogicalKeyboardKey.arrowRight => TraversalDirection.right,
      _ => null,
    };
    if (direction == null) {
      return KeyEventResult.ignored;
    }
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary.focusInDirection(direction)) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.destinations.isEmpty) {
      return const SizedBox.shrink();
    }
    final scheme = context.colorScheme;
    final duration = context.motionDuration(const Duration(milliseconds: 220));
    return FocusTraversalGroup(
      policy: WidgetOrderTraversalPolicy(),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _handleArrowKey,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const ClampingScrollPhysics(),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Row(
                key: _rowKey,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, item) in widget.destinations.indexed)
                    _TopNavTab(
                      key: _itemKeys[index],
                      destination: item,
                      selected: index == widget.selectedIndex,
                      compact: widget.compact,
                      onTap: () => widget.onSelected(index),
                    ),
                ],
              ),
              if (_hasMetrics)
                AnimatedPositioned(
                  duration: duration,
                  curve: const Cubic(0.35, 0, 0.2, 1),
                  left: _indicatorLeft,
                  bottom: 0,
                  width: _indicatorWidth,
                  height: 2,
                  child: IgnorePointer(
                    child: ColoredBox(color: scheme.onSurface),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopNavTab extends StatefulWidget {
  const _TopNavTab({
    super.key,
    required this.destination,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final IrisTopNavDestination destination;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_TopNavTab> createState() => _TopNavTabState();
}

class _TopNavTabState extends State<_TopNavTab> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final fg = widget.selected
        ? scheme.onSurface
        : _hovered
        ? scheme.onSurface
        : scheme.onSurfaceVariant;
    final style = AppTextStyle.subheadline
        .of(context, emphasized: widget.selected)
        .copyWith(color: fg);
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.destination.label,
      child: PressRegion(
        onTap: widget.onTap,
        onHover: (value) => setState(() => _hovered = value),
        onFocusChange: (value) => setState(() => _focused = value),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: _hovered && !widget.selected
                ? scheme.onSurface.withValues(alpha: 0.045)
                : Colors.transparent,
            shape: AppShape.xs.copyWith(
              side: _focused ? focusRingSide(scheme) : BorderSide.none,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: widget.compact ? 10 : 14),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.destination.label,
                    maxLines: 1,
                    softWrap: false,
                    style: style,
                  ),
                  if (widget.destination.badgeAlert) ...[
                    const SizedBox(width: 5),
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: scheme.error,
                        shape: AppShape.full,
                      ),
                      child: const SizedBox.square(dimension: 5),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class IrisTopNavBar extends StatelessWidget {
  const IrisTopNavBar({
    super.key,
    required this.brandTitle,
    required this.running,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    this.leadingInset = 0,
    this.trailing,
    this.backgroundColor,
    this.height = irisTopNavHeight,
  });

  final String brandTitle;
  final bool running;
  final List<IrisTopNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double leadingInset;
  final Widget? trailing;
  final Color? backgroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Surface(
      color: backgroundColor ?? scheme.chromeSurface,
      shape: Border(bottom: BorderSide(color: scheme.irisHairline, width: 1)),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth - leadingInset;
            final compactNav = width < 760;
            final showBrand = width >= 540;
            final compactBrand = width < 700;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (leadingInset > 0) SizedBox(width: leadingInset),
                if (showBrand)
                  IrisTopNavBrand(
                    title: brandTitle,
                    running: running,
                    compact: compactBrand,
                    onTap: destinations.isEmpty ? null : () => onSelected(0),
                  ),
                Expanded(
                  child: Center(
                    child: IrisTopNavStrip(
                      destinations: destinations,
                      selectedIndex: selectedIndex,
                      onSelected: onSelected,
                      compact: compactNav,
                    ),
                  ),
                ),
                ?trailing,
              ],
            );
          },
        ),
      ),
    );
  }
}
