import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'emoji.dart';
import 'fonts.dart';
import 'iris_theme.dart';

final _flagPattern = RegExp(r'[\u{1F1E6}-\u{1F1FF}]{2}', unicode: true);
final _semanticEmojiPattern = RegExp(
  r'^(?:'
  r'[#*0-9]\uFE0F?\u20E3'
  r'|[\u26A0\u26D4\u2705\u2714\u274C\u274E\u2753-\u2755\u2757\u2611\u26AA\u26AB\u24C2]'
  r'|[\u2194-\u2199\u21A9\u21AA\u27A1\u2B05-\u2B07]'
  r'|[\u{1F170}-\u{1F19A}\u{1F201}-\u{1F251}\u{1F4AF}\u{1F500}-\u{1F504}\u{1F51E}\u{1F51F}\u{1F534}\u{1F535}\u{1F6AB}\u{1F7E0}-\u{1F7E3}]'
  r')[\uFE0E\uFE0F]*$',
  unicode: true,
);
final _zwjPattern = RegExp(r'\u200D+');
final _multiSpacePattern = RegExp(r'\s{2,}');
final _edgePunctPattern = RegExp(r'^[\s·•\-|:|]+|[\s·•\-|:|]+$');
const _listEq = ListEquality<String>();

@immutable
class IrisLabelData {
  const IrisLabelData({
    required this.raw,
    required this.text,
    this.regions = const [],
    this.fallbackToRaw = false,
  });

  final String raw;
  final String text;
  final List<String> regions;
  final bool fallbackToRaw;

  String? get region => regions.isEmpty ? null : regions.first;

  bool get hasRegion => regions.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is IrisLabelData &&
      other.raw == raw &&
      other.text == text &&
      other.fallbackToRaw == fallbackToRaw &&
      _listEq.equals(other.regions, regions);

  @override
  int get hashCode =>
      Object.hash(raw, text, fallbackToRaw, Object.hashAll(regions));
}

@immutable
class IrisLabelCatalog {
  const IrisLabelCatalog({
    required this.groups,
    required this.nodesByGroup,
    required this.allNodes,
  });

  final Map<String, IrisLabelData> groups;
  final Map<String, Map<String, IrisLabelData>> nodesByGroup;
  final Map<String, IrisLabelData> allNodes;

  IrisLabelData groupOf(String groupName) =>
      groups[groupName] ?? parseIrisLabel(groupName);

  IrisLabelData nodeOf(String proxyName, {String? groupName}) {
    if (groupName != null) {
      final inGroup = nodesByGroup[groupName]?[proxyName];
      if (inGroup != null) return inGroup;
    }
    return allNodes[proxyName] ?? parseIrisLabel(proxyName);
  }
}

List<String> extractIrisRegionCodes(String raw) {
  final codes = <String>[];
  for (final match in _flagPattern.allMatches(raw)) {
    final runes = match.group(0)!.runes.toList(growable: false);
    if (runes.length != 2) continue;
    final first = String.fromCharCode(0x41 + (runes[0] - 0x1F1E6));
    final second = String.fromCharCode(0x41 + (runes[1] - 0x1F1E6));
    final code = '$first$second';
    if (!codes.contains(code)) {
      codes.add(code);
    }
  }
  return List<String>.unmodifiable(codes);
}

String? extractIrisRegionCode(String raw) {
  final codes = extractIrisRegionCodes(raw);
  return codes.isEmpty ? null : codes.first;
}

bool _isSemanticEmoji(String token) => _semanticEmojiPattern.hasMatch(token);

IrisLabelData parseIrisLabel(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return IrisLabelData(raw: raw, text: '');
  }
  final regions = extractIrisRegionCodes(trimmed);
  final withoutFlags = trimmed.replaceAll(_flagPattern, ' ');
  final stripped = withoutFlags
      .replaceAllMapped(
        emojiPattern,
        (match) => _isSemanticEmoji(match.group(0)!) ? match.group(0)! : ' ',
      )
      .replaceAll(_zwjPattern, '')
      .replaceAll(_multiSpacePattern, ' ')
      .replaceAll(_edgePunctPattern, '')
      .trim();
  if (stripped.isEmpty) {
    return IrisLabelData(
      raw: raw,
      text: trimmed,
      regions: regions,
      fallbackToRaw: true,
    );
  }
  return IrisLabelData(raw: raw, text: stripped, regions: regions);
}

Map<String, IrisLabelData> resolveIrisLabels(Iterable<String> rawNames) {
  final unique = <String>{...rawNames};
  final parsed = <String, IrisLabelData>{
    for (final raw in unique) raw: parseIrisLabel(raw),
  };
  final buckets = <(String, String), List<String>>{};
  for (final entry in parsed.entries) {
    final key = (entry.value.regions.join(','), entry.value.text);
    buckets.putIfAbsent(key, () => []).add(entry.key);
  }
  for (final group in buckets.values) {
    if (group.length <= 1) continue;
    for (final raw in group) {
      final current = parsed[raw]!;
      parsed[raw] = IrisLabelData(
        raw: raw,
        text: raw.trim(),
        regions: current.regions,
        fallbackToRaw: true,
      );
    }
  }
  return parsed;
}

IrisLabelCatalog resolveIrisLabelCatalog({
  required Iterable<String> groupNames,
  required Map<String, Iterable<String>> nodesByGroup,
}) {
  final resolvedGroups = resolveIrisLabels(groupNames);
  final allNodeNames = <String>{
    for (final names in nodesByGroup.values) ...names,
  };
  final resolvedAllNodes = resolveIrisLabels(allNodeNames);
  final resolvedByGroup = <String, Map<String, IrisLabelData>>{
    for (final entry in nodesByGroup.entries)
      entry.key: {
        for (final name in entry.value) name: resolvedAllNodes[name]!,
      },
  };
  return IrisLabelCatalog(
    groups: resolvedGroups,
    nodesByGroup: resolvedByGroup,
    allNodes: resolvedAllNodes,
  );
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
    final inlineText = !showBadge && data.hasRegion && !data.fallbackToRaw
        ? '${data.regions.join('·')} ${data.text}'
        : data.text;
    final textWidget = Text(
      inlineText,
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
        for (final code in data.regions) ...[
          IrisRegionBadge(code, inverted: inverted),
          const SizedBox(width: 4),
        ],
        const SizedBox(width: 2),
        Flexible(child: textWidget),
      ],
    );
  }
}
