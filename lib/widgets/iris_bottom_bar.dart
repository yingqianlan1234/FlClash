import 'dart:math' as math;

import 'package:fl_clash/common/app_update.dart';
import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/common/l10n_labels.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/fonts.dart';
import 'package:fl_clash/ui/iris_motion.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:prism_ui/prism_ui.dart';

class IrisBottomBar extends ConsumerStatefulWidget {
  const IrisBottomBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.floating,
  });

  final List<NavigationItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool floating;

  static double heightOf(BuildContext context) =>
      48 +
      MediaQuery.textScalerOf(context).scale(AppTextStyle.caption1.leading);

  static double marginOf(BuildContext context) =>
      math.max(12.0, MediaQuery.paddingOf(context).bottom);

  static double insetOf(BuildContext context) =>
      heightOf(context) + marginOf(context);

  @override
  ConsumerState<IrisBottomBar> createState() => _IrisBottomBarState();
}

class _IrisBottomBarState extends ConsumerState<IrisBottomBar> {
  int? _drag;

  @override
  void didUpdateWidget(IrisBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) _drag = null;
  }

  void _track(double dx, double width) {
    if (width <= 0) return;
    final count = widget.items.length;
    final fraction = dx / width;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final index = ((rtl ? 1 - fraction : fraction) * count).floor().clamp(
      0,
      count - 1,
    );
    if (_drag != index) setState(() => _drag = index);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.items.length;
    if (count == 0) return const SizedBox.shrink();
    final colors = context.colorScheme;
    final active = _drag ?? widget.selectedIndex;
    final sensitive = ref.watch(
      patchClashConfigProvider.select(
        (s) =>
            s.allowLan ||
            s.mitm.enable ||
            s.externalController != ExternalControllerStatus.close,
      ),
    );
    final update = ref.watch(
      appUpdateStateProvider.select((s) => s is UpdateReady),
    );
    final strings = context.appLocalizations;
    final alerts = [
      if (sensitive) strings.irisBoundary,
      if (update) strings.update,
    ].join(' · ');
    return SizedBox(
      height: IrisBottomBar.heightOf(context),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: SurfaceLevel.floatingOf(colors).colorOf(colors),
          shape: widget.floating ? AppShape.md : AppShape.none,
        ),
        child: LayoutBuilder(
          builder: (_, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              excludeFromSemantics: true,
              onHorizontalDragStart: (e) => _track(e.localPosition.dx, width),
              onHorizontalDragUpdate: (e) => _track(e.localPosition.dx, width),
              onHorizontalDragCancel: () => setState(() => _drag = null),
              onHorizontalDragEnd: (e) {
                final target = _drag;
                setState(() => _drag = null);
                if (target != null) widget.onSelected(target);
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PositionedDirectional(
                    top: 0,
                    start: 16,
                    end: 16,
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          size: const Size(double.infinity, 8),
                          painter: _RegistrationDots(colors.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, item) in widget.items.indexed)
                        Expanded(
                          child: _destination(
                            item,
                            index,
                            item.label == PageLabel.tools ? alerts : '',
                          ),
                        ),
                    ],
                  ),
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: AnimatedAlign(
                        alignment: AlignmentDirectional(
                          count == 1 ? 0 : 2 * active / (count - 1) - 1,
                          -1,
                        ),
                        duration: context.motionDuration(IrisMotion.power),
                        curve: IrisMotion.spring,
                        child: SizedBox(
                          width: width / count,
                          height: 8,
                          child: Center(
                            child: ColoredBox(
                              key: const ValueKey('iris-navigation-ink'),
                              color: colors.onSurface,
                              child: const SizedBox(width: 30, height: 4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _destination(NavigationItem item, int index, String alert) {
    final selected = index == widget.selectedIndex;
    final colors = context.colorScheme;
    final ink = selected ? colors.onSurface : colors.onSurfaceVariant;
    final label = item.label.label;
    void activate() => widget.onSelected(index);
    return Semantics(
      key: ValueKey('iris-nav-${item.label.name}'),
      container: true,
      selected: selected,
      button: true,
      label: label,
      hint: alert.isEmpty ? null : alert,
      onTap: activate,
      excludeSemantics: true,
      child: PressRegion(
        onTap: activate,
        overlay: PressRegion.pressOverlay,
        shape: AppShape.sm,
        child: Tooltip(
          message: label,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 8),
              SizedBox(
                height: 28,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      Text(
                        (index + 1).toString().padLeft(2, '0'),
                        style: AppTextStyle.caption2
                            .of(context, emphasized: selected)
                            .toJetBrainsMono
                            .copyWith(color: ink),
                      ),
                      GlyphIcon(
                        item.glyph,
                        size: 21,
                        fill: selected ? 1 : 0,
                        color: ink,
                      ),
                      if (alert.isNotEmpty)
                        ColoredBox(
                          key: const ValueKey('iris-navigation-alert'),
                          color: colors.error,
                          child: const SizedBox(width: 5, height: 9),
                        ),
                    ],
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.caption1
                    .of(context, emphasized: selected)
                    .copyWith(color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegistrationDots extends CustomPainter {
  const _RegistrationDots(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ink;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawCircle(Offset(x, 4), .75, paint);
    }
  }

  @override
  bool shouldRepaint(_RegistrationDots oldDelegate) => ink != oldDelegate.ink;
}
