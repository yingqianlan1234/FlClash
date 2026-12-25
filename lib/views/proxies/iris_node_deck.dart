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
import 'iris_node_frame.dart';

class GroupSign extends ConsumerWidget {
  const GroupSign({
    super.key,
    required this.group,
    required this.catalog,
    required this.number,
    required this.active,
    required this.railOffset,
    required this.onTap,
  });
  final Group group;
  final IrisLabelCatalog catalog;
  final int number;
  final bool active;
  final double railOffset;
  final VoidCallback onTap;
  String _chain(String? member, String exit) => [
    if (member != null && member != exit && member.isNotEmpty)
      catalog.groupOf(member).text,
    if (exit.isNotEmpty) catalog.nodeOf(exit).text,
  ].join(' › ');

  Widget _exitLine(
    BuildContext context,
    String chain,
    String exit,
    int? delay,
    TextStyle small,
  ) {
    final code = catalog.nodeOf(exit).regions.firstOrNull;
    return Row(
      spacing: 6,
      children: [
        if (code != null) IrisRegionBadge(code),
        Expanded(
          child: Text(
            chain.isEmpty ? '—' : chain,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption1
                .of(context)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
        ),
        if (delay != null && delay != 0)
          Text(
            delay < 0
                ? delayFailureText(delay, context.appLocalizations)
                : '$delay ms',
            style: small,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.appLocalizations;
    final scheme = context.colorScheme;
    final member = ref.watch(selectedProxyNameProvider(group.name));
    final exit = ref
        .watch(realSelectedProxyStateProvider(group.name))
        .proxyName;
    final pinned =
        group.type.isComputedSelected &&
        (ref.watch(proxyNameProvider(group.name))?.isNotEmpty ?? false);
    final title = catalog.groupOf(group.name).text;
    final delay = ref.watch(
      delayProvider(proxyName: exit, testUrl: group.testUrl),
    );
    final url = ref.watch(realTestUrlProvider(group.testUrl));
    final health = ref.watch(
      delayDataSourceProvider.select(
        (m) => group.all
            .map(
              (p) => switch (m[url]?[p.name]) {
                null || 0 => '?',
                < 0 => '-',
                _ => '+',
              },
            )
            .join(),
      ),
    );
    final chain = _chain(member, exit);
    final small = AppTextStyle.caption1
        .of(context)
        .toJetBrainsMono
        .copyWith(color: scheme.onSurfaceVariant);
    return Semantics(
      button: true,
      selected: active,
      label: '${s.enterGroup} $title',
      child: PressRegion(
        onTap: onTap,
        child: NodeFrame(
          active: active,
          railOffset: railOffset,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  spacing: 7,
                  children: [
                    Text(number.toString().padLeft(2, '0'), style: small),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTextStyle.subheadline
                            .of(context, emphasized: true)
                            .copyWith(color: scheme.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: AppShape.xs,
                        color: pinned
                            ? scheme.onSurface
                            : scheme.surfaceContainerHigh,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        child: Text(
                          group.type.isComputedSelected
                              ? (pinned ? s.pinnedGroup : s.auto)
                              : s.manualGroup,
                          style: AppTextStyle.caption1
                              .of(context)
                              .toTabular
                              .copyWith(
                                color: pinned
                                    ? scheme.surface
                                    : scheme.onSurface,
                              ),
                        ),
                      ),
                    ),
                    const GlyphIcon(AppGlyphs.chevronForward, size: 14),
                  ],
                ),
                Row(
                  spacing: 8,
                  children: [
                    Text(
                      '${group.type.name} · ${group.all.length}',
                      style: small,
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 9,
                        child: CustomPaint(
                          painter: _HealthRuler(
                            health,
                            scheme.irisSlate,
                            scheme.warningIcon,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                _exitLine(context, chain, exit, delay, small),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HealthRuler extends CustomPainter {
  _HealthRuler(this.values, this.ink, this.error);
  final String values;
  final Color ink, error;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < values.length; i++) {
      paint
        ..style = values[i] == '?' ? PaintingStyle.stroke : PaintingStyle.fill
        ..color = values[i] == '-' ? error : ink;
      final step = (size.width / values.length).clamp(0.0, 10.0);
      canvas.drawCircle(
        Offset((i + .5) * step, size.height / 2),
        (step * .32).clamp(.2, 3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_HealthRuler old) =>
      old.values != values || old.ink != ink || old.error != error;
}

class GroupTabs extends StatefulWidget {
  const GroupTabs({
    super.key,
    required this.groups,
    required this.catalog,
    required this.index,
    required this.onTap,
  });
  final List<Group> groups;
  final IrisLabelCatalog catalog;
  final int index;
  final ValueChanged<int> onTap;
  @override
  State<GroupTabs> createState() => _GroupTabsState();
}

class _GroupTabsState extends State<GroupTabs> {
  late final _controller = sheetScrollController(
    context,
    initialScrollOffset: widget.index * 116.0,
  );
  @override
  void didUpdateWidget(GroupTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index && _controller.hasClients) {
      final pos = _controller.position;
      final x = widget.index * 116.0;
      if (x < pos.pixels || x + 116 > pos.pixels + pos.viewportDimension) {
        final target = x.clamp(0.0, pos.maxScrollExtent);
        if (context.disableAnimations) {
          _controller.jumpTo(target);
        } else {
          _controller.animateTo(
            target,
            duration: const Duration(milliseconds: 180),
            curve: IrisMotion.shift,
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _controller,
    scrollDirection: Axis.horizontal,
    child: Stack(
      children: [
        Row(
          children: [
            for (final (i, g) in widget.groups.indexed)
              Semantics(
                selected: widget.index == i,
                button: true,
                child: PressRegion(
                  onTap: () => widget.onTap(i),
                  child: SizedBox(
                    width: 116,
                    height: 44,
                    child: Center(
                      child: Text(
                        widget.catalog.groupOf(g.name).text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.subheadline.of(
                          context,
                          emphasized: widget.index == i,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        AnimatedPositioned(
          duration: context.motionDuration(const Duration(milliseconds: 180)),
          curve: IrisMotion.shift,
          left: widget.index * 116.0 + 8,
          bottom: 0,
          width: 100,
          height: 3,
          child: ColoredBox(color: context.colorScheme.onSurface),
        ),
      ],
    ),
  );
}
