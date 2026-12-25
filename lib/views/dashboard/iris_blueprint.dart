import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../iris_motion.dart';
import 'iris_modules.dart';

class IrisTool extends StatelessWidget {
  const IrisTool({
    super.key,
    required this.label,
    required this.glyph,
    required this.onTap,
  });
  final String label;
  final Glyph glyph;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      child: PressRegion(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: NeonIcon(
              glyph,
              size: 18,
              color: context.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    ),
  );
}

class IrisEditBar extends StatelessWidget {
  const IrisEditBar({
    super.key,
    required this.message,

    required this.onCancel,
    required this.onReset,
    required this.onSave,
    required this.onAdd,
    required this.onImport,
  });
  final String message;

  final VoidCallback onCancel, onReset, onSave;
  final VoidCallback? onImport;
  final VoidCallback? onAdd;
  @override
  Widget build(BuildContext context) {
    final s = context.appLocalizations;
    return Column(
      children: [
        Row(
          children: [
            IrisTool(label: s.cancel, glyph: AppGlyphs.close, onTap: onCancel),
            IrisTool(label: s.reset, glyph: AppGlyphs.reset, onTap: onReset),
            if (onImport case final action?)
              IrisTool(
                label: s.irisImport,
                glyph: AppGlyphs.importFile,
                onTap: action,
              ),
            if (onAdd case final toggle?)
              IrisTool(label: s.add, glyph: AppGlyphs.add, onTap: toggle),
            const Spacer(),
            PressRegion(
              onTap: onSave,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: AppShape.sm,
                  color: context.colorScheme.onSurface,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Text(
                    s.done,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: context.colorScheme.surface),
                  ),
                ),
              ),
            ),
          ],
        ),
        Semantics(
          liveRegion: true,
          child: Text(message, style: AppTextStyle.footnote.of(context)),
        ),
        const SizedBox(height: 6),
      ],
    );
  }
}

class IrisTray extends StatelessWidget {
  const IrisTray({
    super.key,
    required this.missing,
    required this.open,
    required this.onAdd,
  });
  final List<IrisModule> missing;
  final bool open;
  final ValueChanged<IrisModule> onAdd;
  @override
  Widget build(BuildContext context) {
    final height = (MediaQuery.sizeOf(context).height * .26).clamp(
      104.0,
      220.0,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: open && missing.isNotEmpty ? 1 : 0),
      duration: context.motionDuration(IrisMotion.page),
      curve: IrisMotion.enter,
      builder: (_, t, child) => t == 0
          ? const SizedBox.shrink()
          : ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: t,
                child: child,
              ),
            ),
      child: SizedBox(
        height: height,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final m in missing)
              LongPressDraggable<IrisModule>(
                delay: const Duration(milliseconds: 350),
                data: m,
                feedback: _Badge(module: m),
                child: PressRegion(
                  onTap: () => onAdd(m),
                  child: _Badge(module: m, preview: true),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.module, this.tier, this.preview = false});
  final bool preview;
  final IrisTier? tier;
  final IrisModule module;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(4),
    padding: const EdgeInsets.all(10),
    alignment: Alignment.center,
    decoration: ShapeDecoration(
      shape: AppShape.sm.copyWith(
        side: BorderSide(width: 1.5, color: context.colorScheme.onSurface),
      ),
      color: context.colorScheme.surface,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (preview)
          Flexible(
            child: FractionallySizedBox(
              heightFactor: 1,
              child: Center(
                child: Container(
                  width: module.columns * 62,
                  height: module.initial.height * .55,
                  decoration: ShapeDecoration(
                    shape: AppShape.sm.copyWith(
                      side: BorderSide(color: context.colorScheme.outline),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(switch (module.initial) {
                    IrisTier.small => 'S',
                    IrisTier.medium => 'M',
                    IrisTier.large => 'L',
                  }, style: AppTextStyle.caption1.of(context)),
                ),
              ),
            ),
          ),
        Text(
          '${module.id}  ·  ${(tier ?? module.initial).height.toInt()} px\n${module.label(context)}',
          style: AppTextStyle.footnote.of(context, emphasized: true),
        ),
      ],
    ),
  );
}

class IrisHandle extends StatelessWidget {
  const IrisHandle({
    super.key,
    required this.slot,
    required this.index,
    required this.length,
    required this.onMove,
    required this.onRemove,
    required this.onResize,
  });
  final IrisSlot slot;
  final int index, length;
  final void Function(IrisModule, int) onMove;
  final VoidCallback onRemove;
  final ValueChanged<IrisTier> onResize;

  void menu(BuildContext context) {
    final s = context.appLocalizations;
    showSheet<void>(
      context: context,
      builder: (context) {
        Widget action(String name, VoidCallback run) => PressRegion(
          onTap: () {
            Navigator.of(context).pop();
            run();
          },
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(name, style: AppTextStyle.body.of(context)),
            ),
          ),
        );
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (index > 0)
                action(s.irisUp, () => onMove(slot.module, index - 1)),
              if (index + 1 < length)
                action(s.irisDown, () => onMove(slot.module, index + 1)),
              if (slot.module.legacy == null)
                for (final tier in IrisTier.values)
                  action(
                    '${tier.height.toInt()} px${tier == slot.tier ? " ✓" : ""}',
                    () => onResize(tier),
                  ),
              action(s.remove, onRemove),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final module = slot.module;
    return DragTarget<IrisModule>(
      onWillAcceptWithDetails: (d) => d.data != module,
      onAcceptWithDetails: (d) => onMove(d.data, index),
      builder: (context, candidates, _) => CustomPaint(
        foregroundPainter: _Blueprint(scheme.onSurface, candidates.isNotEmpty),
        child: ColoredBox(
          color: scheme.surface.withValues(
            alpha: slot.tier == IrisTier.small ? 1 : .18,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ColoredBox(
              color: scheme.surface,
              child: Row(
                children: [
                  Expanded(
                    child: Draggable<IrisModule>(
                      data: module,
                      feedback: Transform.scale(
                        scale: 1.02,
                        child: _Badge(module: module, tier: slot.tier),
                      ),
                      child: Semantics(
                        button: true,
                        label: module.label(context),
                        child: PressRegion(
                          onTap: () => menu(context),
                          child: SizedBox(
                            height: 48,
                            child: Row(
                              children: [
                                const SizedBox(width: 8),
                                NeonIcon(
                                  AppGlyphs.add,
                                  size: 16,
                                  color: scheme.onSurface,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${module.id} · ${slot.tier.height.toInt()}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyle.caption2
                                            .of(context)
                                            .toJetBrainsMono,
                                      ),
                                      Text(
                                        module.label(context),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyle.footnote.of(
                                          context,
                                          emphasized: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IrisTool(
                    label: context.appLocalizations.remove,
                    glyph: AppGlyphs.remove,
                    onTap: onRemove,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Blueprint extends CustomPainter {
  const _Blueprint(this.ink, this.target);
  final Color ink;
  final bool target;
  @override
  void paint(Canvas canvas, Size size) {
    final path = AppShape.sm.getOuterPath((Offset.zero & size).deflate(1));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = ink;
    for (final metric in path.computeMetrics()) {
      for (double x = 0; x < metric.length; x += 9) {
        canvas.drawPath(metric.extractPath(x, x + 5), paint);
      }
    }
    if (target) {
      canvas.save();
      canvas.clipPath(path);
      paint.color = ink.withValues(alpha: .35);
      for (double x = -size.height; x < size.width; x += 5) {
        canvas.drawLine(
          Offset(x, size.height),
          Offset(x + size.height, 0),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Blueprint old) => old.ink != ink || old.target != target;
}

class IrisFrame extends StatefulWidget {
  const IrisFrame({
    super.key,
    required this.index,
    required this.muted,
    required this.editing,
    required this.onEdit,
    this.controls,
    required this.child,
  });
  final int index;
  final bool muted, editing;
  final VoidCallback onEdit;
  final Widget? controls;
  final Widget child;
  @override
  State<IrisFrame> createState() => _IrisFrameState();
}

class _IrisFrameState extends State<IrisFrame> {
  final _contentKey = GlobalKey();
  late final delay = 40 * widget.index;
  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final duration = context.motionDuration(const Duration(milliseconds: 200));
    final content = DecoratedBox(
      key: _contentKey,
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(scheme),
        shape: AppShape.sm.copyWith(
          side: BorderSide(color: scheme.irisHairline),
        ),
      ),
      child: ClipRSuperellipse(borderRadius: AppRadius.sm, child: widget.child),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: context.motionDuration(Duration(milliseconds: delay + 240)),
      curve: Interval(delay / (delay + 240), 1, curve: IrisMotion.enter),
      builder: (_, t, child) => Transform.translate(
        offset: Offset(0, (1 - t) * IrisMotion.lift),
        child: Opacity(opacity: t, child: child),
      ),
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          if (!widget.editing)
            LongPressGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  LongPressGestureRecognizer
                >(
                  () => LongPressGestureRecognizer(
                    duration: const Duration(milliseconds: 350),
                  ),
                  (r) => r.onLongPress = widget.onEdit,
                ),
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedScale(
              alignment: Alignment.bottomCenter,
              scale: widget.controls != null
                  ? 0.50
                  : widget.editing
                  ? 0.985
                  : 1,
              duration: duration,
              curve: IrisMotion.enter,
              child: IgnorePointer(
                ignoring: widget.editing,
                child: RepaintBoundary(
                  child: widget.muted
                      ? ColorFiltered(
                          key: const ValueKey('iris-muted'),
                          colorFilter: const ColorFilter.matrix([
                            .213,
                            .715,
                            .072,
                            0,
                            0,
                            .213,
                            .715,
                            .072,
                            0,
                            0,
                            .213,
                            .715,
                            .072,
                            0,
                            0,
                            0,
                            0,
                            0,
                            1,
                            0,
                          ]),
                          child: content,
                        )
                      : content,
                ),
              ),
            ),
            if (widget.controls case final controls?)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: duration,
                curve: IrisMotion.enter,
                builder: (_, opacity, child) =>
                    Opacity(opacity: opacity, child: child),
                child: controls,
              )
            else if (widget.editing)
              IgnorePointer(
                child: CustomPaint(
                  painter: _Blueprint(scheme.onSurface, false),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
