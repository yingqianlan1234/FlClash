import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../iris_motion.dart';
import 'iris_modules.dart';
import 'iris_blueprint.dart';

class _ReorderCurve extends Curve {
  const _ReorderCurve();
  static final _spring = SpringSimulation(
    const SpringDescription(mass: 1, stiffness: 220, damping: 26),
    0,
    1,
    0,
  );
  @override
  double transformInternal(double t) => _spring.x(t * .52);
}

class IrisGrid {
  IrisGrid(
    List<IrisSlot> slots,
    Size size, {
    required bool warning,
    required double scale,
  }) {
    final wide = size.width >= 780;
    final columns = wide ? 4 : 2;
    final gap = wide ? 10.0 : 8.0;
    final unit = (size.width + gap) / columns;
    final offset = warning ? 36.0 : 0.0;
    hero = Rect.fromLTWH(0, offset, size.width, 248 * scale);
    var y = hero.bottom + gap;
    var column = 0;
    var row = 0.0;
    var last = hero.bottom;
    if (last > size.height) first = 'M01';
    for (final slot in slots) {
      final span =
          wide &&
              (slot.module == IrisModule.groups ||
                  slot.module == IrisModule.subscription)
          ? 4
          : slot.module.columns;
      if (column + span > columns) {
        y += row + gap;
        column = 0;
        row = 0;
      }
      final h = slot.tier.height * scale;
      final rect = Rect.fromLTWH(column * unit, y, unit * span - gap, h);
      rects[slot.module] = rect;
      if (rect.bottom > size.height) first ??= slot.module.id;
      last = math.max(last, rect.bottom);
      row = math.max(row, h);
      column += span;
    }
    height = last;
    excess = math.max(0, (last - size.height).ceil());
  }
  late final Rect hero;
  late final double height;
  late final int excess;
  String? first;
  final rects = <IrisModule, Rect>{};
}

class IrisBoard extends ConsumerStatefulWidget {
  const IrisBoard({
    super.key,
    required this.controller,
    required this.active,
    required this.alert,
    required this.hero,
    required this.tile,
  });
  final ScrollController controller;
  final bool active;
  final Widget? alert;
  final Widget hero;
  final Widget Function(IrisSlot slot) tile;
  @override
  ConsumerState<IrisBoard> createState() => _IrisBoardState();
}

class _IrisBoardState extends ConsumerState<IrisBoard> {
  List<IrisSlot>? draft;
  bool reset = false;
  bool adding = false;
  bool get editing => draft != null;
  void move(IrisModule module, int to) {
    setState(() {
      final slots = draft!;
      final from = slots.indexWhere((e) => e.module == module);
      final item = from < 0
          ? (module: module, tier: module.initial)
          : slots.removeAt(from);
      slots.insert(to.clamp(0, slots.length), item);
    });
  }

  void add(IrisModule m) {
    move(m, draft!.length);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.controller.hasClients) return;
      final end = widget.controller.position.maxScrollExtent;
      if (context.disableAnimations) {
        widget.controller.jumpTo(end);
      } else {
        widget.controller.animateTo(
          end,
          duration: IrisMotion.expand,
          curve: IrisMotion.reveal,
        );
      }
    });
  }

  void save() {
    ref
        .read(appSettingProvider.notifier)
        .update(
          (state) => state.copyWith(
            irisOverviewModules: writeSlots(
              draft!,
              reset ? null : state.irisOverviewModules,
            ),
          ),
        );
    setState(() => draft = null);
  }

  List<IrisSlot> _defaults(Size size, bool wide) {
    final roomy = wide && size.height >= (widget.alert == null ? 686 : 722);
    return [
      for (final slot in readSlots(null))
        if (roomy && slot.module == IrisModule.groups)
          (module: slot.module, tier: IrisTier.large)
        else if (roomy && slot.module.initial == IrisTier.small)
          (module: slot.module, tier: IrisTier.medium)
        else if (!wide &&
            size.height < (widget.alert == null ? 616 : 652) &&
            (slot.module == IrisModule.groups ||
                slot.module == IrisModule.speed))
          (module: slot.module, tier: IrisTier.small)
        else
          slot,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final mobile = ViewScope.isMobileOf(context);
    final saved = ref.watch(
      appSettingProvider.select((s) => s.irisOverviewModules),
    );
    final top = MediaQuery.paddingOf(context).top;
    final bottom = context.bottomInset;
    final scale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(16) / 16,
    );
    return IrisDotCanvas(
      spacing: editing ? 10 : 18,
      child: LayoutBuilder(
        builder: (context, box) {
          final margin =
              (box.maxHeight - top - bottom - 540).clamp(0.0, 16.0) / 2;
          final insets = EdgeInsets.fromLTRB(
            mobile ? 12 : 24,
            top + margin,
            mobile ? 12 : 24,
            bottom + margin,
          );
          final size = Size(
            math.min(1220, box.maxWidth - insets.horizontal),
            box.maxHeight - insets.vertical,
          );
          final wide = size.width >= 780;
          final slots =
              draft ??
              (saved == null ? _defaults(size, wide) : readSlots(saved));
          final missing = [
            for (final m in IrisModule.values)
              if (m.legacy == null &&
                  m != IrisModule.alerts &&
                  !slots.any((e) => e.module == m))
                m,
          ];
          final grid = IrisGrid(
            slots,
            size,
            warning: widget.alert != null,
            scale: scale,
          );
          void edit() {
            setState(() {
              reset = false;
              adding = false;
              draft = [...slots];
            });
          }

          final strings = context.appLocalizations;
          final message = grid.first == null
              ? strings.irisFits
              : '${grid.first} · ${strings.irisOverflow} +${grid.excess} dp';
          return Padding(
            padding: insets,
            child: Column(
              children: [
                if (editing)
                  IrisEditBar(
                    message: message,
                    onCancel: () => setState(() => draft = null),
                    onReset: () => setState(() {
                      reset = true;
                      draft = _defaults(size, wide);
                    }),
                    onSave: save,
                    onAdd: missing.isEmpty
                        ? null
                        : () => setState(() => adding = !adding),
                    onImport: saved != null
                        ? null
                        : () {
                            final settings = ref.read(appSettingProvider);
                            setState(
                              () => draft = importSlots(
                                wide
                                    ? settings.dashboardSlots
                                    : settings.dashboardWidgets,
                              ),
                            );
                          },
                  ),
                Expanded(
                  key: const ValueKey('iris-scroll'),
                  child: Scrollbar(
                    controller: widget.controller,
                    thumbVisibility: !mobile,
                    child: SingleChildScrollView(
                      controller: widget.controller,
                      child: Center(
                        child: SizedBox(
                          width: size.width,
                          height: grid.height,
                          child: Stack(
                            children: [..._frames(grid, slots, edit)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (editing)
                  IrisTray(missing: missing, open: adding, onAdd: add),
              ],
            ),
          );
        },
      ),
    );
  }

  Iterable<Widget> _frames(
    IrisGrid grid,
    List<IrisSlot> slots,
    VoidCallback edit,
  ) {
    final strings = context.appLocalizations;
    return [
      if (widget.alert case final alert?)
        Positioned(top: 0, left: 0, right: 0, height: 36, child: alert),
      Positioned.fromRect(
        key: const ValueKey('M01'),
        rect: grid.hero,
        child: IrisFrame(
          index: 0,
          muted: !widget.active || editing,
          editing: editing,
          onEdit: edit,
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.hero,
              if (!editing)
                Positioned(
                  right: 2,
                  top: 0,
                  child: IrisTool(
                    label: strings.edit,
                    glyph: AppGlyphs.edit,
                    onTap: edit,
                  ),
                ),
              if (editing)
                Positioned(
                  right: 12,
                  top: 10,
                  child: Text('M01', style: AppTextStyle.caption1.of(context)),
                ),
            ],
          ),
        ),
      ),
      for (final (i, slot) in slots.indexed)
        AnimatedPositioned(
          key: ValueKey(slot.module),
          top: grid.rects[slot.module]!.top,
          left: grid.rects[slot.module]!.left,
          duration: context.motionDuration(const Duration(milliseconds: 520)),
          curve: const _ReorderCurve(),
          child: SizedBox.fromSize(
            size: grid.rects[slot.module]!.size,
            child: IrisFrame(
              index: i + 1,
              muted: !widget.active || editing,
              editing: editing,
              onEdit: edit,
              controls: !editing
                  ? null
                  : IrisHandle(
                      slot: slot,
                      index: i,
                      length: slots.length,
                      onMove: move,
                      onRemove: () => setState(() => draft!.remove(slot)),
                      onResize: (tier) => setState(
                        () => draft![i] = (module: slot.module, tier: tier),
                      ),
                    ),
              child: widget.tile(slot),
            ),
          ),
        ),
    ];
  }
}
