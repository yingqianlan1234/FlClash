import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'style.dart';

class IrisRuleHits extends ConsumerWidget {
  const IrisRuleHits({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.appLocalizations;
    final recent = ref.watch(requestsProvider).recentReversed(100);
    final counts = <String, int>{};
    for (final item in recent) {
      if (item.rule.isNotEmpty) {
        counts.update(item.rule, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final ranked = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return _Reading(
      title: '${s.irisHits} · ${recent.length}',
      lines: [
        for (final entry in ranked.take(5)) '${entry.key}   ${entry.value}',
      ],
    );
  }
}

class IrisDelays extends ConsumerWidget {
  const IrisDelays({super.key, required this.group});
  final Group? group;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(realTestUrlProvider(group?.testUrl));
    final values = ref.watch(delayDataSourceProvider)[url];
    final buckets = [0, 0, 0, 0];
    for (final proxy in group?.all ?? const <Proxy>[]) {
      final delay = values?[proxy.name];
      if (delay == null || delay == 0) continue;
      buckets[delay < 0
          ? 3
          : delay < 100
          ? 0
          : delay < 300
          ? 1
          : 2]++;
    }
    final s = context.appLocalizations;
    return _Reading(
      title:
          '${s.irisDistribution} · ${group == null ? s.noData : parseIrisLabel(group!.name).text}',
      lines: [
        if (buckets.any((v) => v > 0))
          '<100 ms   ${buckets[0]}     100–299 ms   ${buckets[1]}     ≥300 ms   ${buckets[2]}     ×   ${buckets[3]}',
      ],
    );
  }
}

class IrisSystem extends ConsumerWidget {
  const IrisSystem({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.appLocalizations;
    final status = switch (ref.watch(heldCoreStatusProvider)) {
      CoreStatus.connected => s.connected,
      CoreStatus.disconnected => s.disconnected,
      CoreStatus.connecting => s.connecting,
    };
    return _Reading(
      title: '$appDisplayName  ${globalState.packageInfo.version}',
      lines: [
        '${s.core} · Concord  $status     ${getTimeText(ref.watch(runTimeProvider))}',
      ],
    );
  }
}

class _Reading extends StatelessWidget {
  const _Reading({required this.title, required this.lines});
  final String title;
  final List<String> lines;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
          for (final line
              in lines.isEmpty
                  ? [context.appLocalizations.noData]
                  : lines.take(
                      box.maxHeight < 90
                          ? 1
                          : box.maxHeight < 150
                          ? 3
                          : 5,
                    ))
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  line,
                  style: AppTextStyle.callout
                      .of(context, emphasized: true)
                      .toTabular,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
