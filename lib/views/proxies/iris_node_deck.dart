import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  String _health(WidgetRef ref) {
    final url = ref.watch(realTestUrlProvider(group.testUrl));
    return ref.watch(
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
    final health = _health(ref);
    final chain = _chain(member, exit);
    final large = MediaQuery.textScalerOf(context).scale(16) > 20;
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
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: large ? 3 : 9,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  spacing: 7,
                  children: [
                    if (!large)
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
