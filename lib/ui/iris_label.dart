import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'emoji.dart';
import 'fonts.dart';
import 'iris_theme.dart';

final _flagPattern = RegExp(r'[\u{1F1E6}-\u{1F1FF}]{2}', unicode: true);
final _noisePattern = RegExp(r'[\uFE0E\uFE0F\u200D]+');
final _multiSpacePattern = RegExp(r'\s{2,}');
final _edgePunctPattern = RegExp(r'^[\s·•\-|:|]+|[\s·•\-|:|]+$');

@immutable
class IrisLabelData {
  const IrisLabelData({required this.raw, required this.text, this.region});

  final String raw;
  final String text;
  final String? region;

  bool get hasRegion => region != null && region!.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is IrisLabelData &&
      other.raw == raw &&
      other.text == text &&
      other.region == region;

  @override
  int get hashCode => Object.hash(raw, text, region);
}

String? extractIrisRegionCode(String raw) {
  final match = _flagPattern.firstMatch(raw);
  if (match == null) return null;
  final runes = match.group(0)!.runes.toList(growable: false);
  if (runes.length != 2) return null;
  final first = String.fromCharCode(0x41 + (runes[0] - 0x1F1E6));
  final second = String.fromCharCode(0x41 + (runes[1] - 0x1F1E6));
  return '$first$second';
}

IrisLabelData parseIrisLabel(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return IrisLabelData(raw: raw, text: '');
  }
  final region = extractIrisRegionCode(trimmed);
  final stripped = trimmed
      .replaceAll(_flagPattern, ' ')
      .replaceAll(emojiPattern, ' ')
      .replaceAll(_noisePattern, '')
      .replaceAll(_multiSpacePattern, ' ')
      .replaceAll(_edgePunctPattern, '')
      .trim();
  if (stripped.isEmpty) {
    return IrisLabelData(raw: raw, text: trimmed, region: region);
  }
  return IrisLabelData(raw: raw, text: stripped, region: region);
}

Map<String, IrisLabelData> resolveIrisLabels(Iterable<String> rawNames) {
  final unique = <String>{...rawNames};
  final parsed = <String, IrisLabelData>{
    for (final raw in unique) raw: parseIrisLabel(raw),
  };
  final buckets = <(String?, String), List<String>>{};
  for (final entry in parsed.entries) {
    final key = (entry.value.region, entry.value.text);
    buckets.putIfAbsent(key, () => []).add(entry.key);
  }
  for (final group in buckets.values) {
    if (group.length <= 1) continue;
    for (final raw in group) {
      final current = parsed[raw]!;
      parsed[raw] = IrisLabelData(
        raw: raw,
        text: raw.trim(),
        region: current.region,
      );
    }
  }
  return parsed;
}

class IrisRegionBadge extends StatelessWidget {
  const IrisRegionBadge(this.code, {super.key, this.inverted = false});

  final String code;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final fg = inverted ? scheme.irisSelectedFg : scheme.onSurface;
    final border = inverted
        ? scheme.irisSelectedFg.withValues(alpha: 0.45)
        : scheme.irisHairline;
    final fill = inverted
        ? scheme.irisSelectedFg.withValues(alpha: 0.12)
        : scheme.surfaceContainerHigh;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: fill,
        shape: AppShape.xs.copyWith(side: BorderSide(color: border, width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        child: Text(
          code,
          maxLines: 1,
          softWrap: false,
          style: AppTextStyle.caption2
              .of(context, emphasized: true)
              .toJetBrainsMono
              .copyWith(color: fg, letterSpacing: 0.4),
        ),
      ),
    );
  }
}

class IrisNameText extends StatelessWidget {
  const IrisNameText(
    this.name, {
    super.key,
    this.style,
    this.maxLines = 1,
    this.inverted = false,
    this.showBadge = true,
    this.resolved,
  });

  final String name;
  final TextStyle? style;
  final int maxLines;
  final bool inverted;
  final bool showBadge;
  final IrisLabelData? resolved;

  @override
  Widget build(BuildContext context) {
    final data = resolved ?? parseIrisLabel(name);
    final scheme = context.colorScheme;
    final effectiveStyle = (style ?? AppTextStyle.subheadline.of(context))
        .copyWith(color: inverted ? scheme.irisSelectedFg : style?.color);
    final textWidget = Text(
      data.text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: effectiveStyle,
    );
    if (!showBadge || !data.hasRegion) {
      return textWidget;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IrisRegionBadge(data.region!, inverted: inverted),
        const SizedBox(width: 6),
        Flexible(child: textWidget),
      ],
    );
  }
}
