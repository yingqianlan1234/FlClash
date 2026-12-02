import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<String?> showNodeInspectorTargetPicker(
  BuildContext context, {
  required String currentTarget,
}) {
  return showNestedSheet<String>(
    context,
    builder: (_) => _TargetPickerSheet(currentTarget: currentTarget),
  );
}

class _TargetOption {
  const _TargetOption({
    required this.name,
    required this.subtitle,
    this.isRouted = false,
  });

  final String name;
  final String subtitle;
  final bool isRouted;
}

class _TargetPickerSheet extends ConsumerStatefulWidget {
  const _TargetPickerSheet({required this.currentTarget});

  final String currentTarget;

  @override
  ConsumerState<_TargetPickerSheet> createState() => _TargetPickerSheetState();
}

class _TargetPickerSheetState extends ConsumerState<_TargetPickerSheet> {
  late final ScrollController _scrollController;
  var _query = '';

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<Widget> _buildSections(BuildContext context, List<Group> groups) {
    final localizations = context.appLocalizations;
    final query = _query.trim().toLowerCase();

    final groupNames = {for (final group in groups) group.name};
    final leafByName = <String, Proxy>{};
    for (final group in groups) {
      for (final proxy in group.all) {
        if (!groupNames.contains(proxy.name)) {
          leafByName.putIfAbsent(proxy.name, () => proxy);
        }
      }
    }

    bool matches(String text, [String extra = '']) {
      if (query.isEmpty) {
        return true;
      }
      return text.toLowerCase().contains(query) ||
          extra.toLowerCase().contains(query);
    }

    final groupOptions = [
      for (final group in groups)
        if (matches(group.name, group.type.name))
          _TargetOption(name: group.name, subtitle: _groupSubtitle(group)),
    ];

    final leafOptions = [
      for (final proxy in leafByName.values)
        if (matches(proxy.name, proxy.type))
          _TargetOption(name: proxy.name, subtitle: proxy.type),
    ];

    Widget buildRow(_TargetOption option) {
      final selected = option.name == widget.currentTarget;
      return DecorationListItem(
        title: EmojiText(
          option.isRouted
              ? localizations.nodeInspectorCurrentOutbound
              : option.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: option.subtitle.isEmpty
            ? null
            : EmojiText(
                option.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        trailing: selected ? const SelectionCheck() : null,
        onPressed: () => Navigator.of(context).pop(option.name),
      );
    }

    return [
      if (matches(localizations.nodeInspectorCurrentOutbound, 'routed'))
        generateSection(
          items: [
            buildRow(
              const _TargetOption(
                name: routedOutbound,
                subtitle: '',
                isRouted: true,
              ),
            ),
          ],
        ),
      if (groupOptions.isNotEmpty)
        generateSection(
          title: localizations.nodeInspectorGroups,
          items: groupOptions.map(buildRow),
        ),
      if (leafOptions.isNotEmpty)
        generateSection(
          title: localizations.nodeInspectorLeafNodes,
          items: leafOptions.map(buildRow),
        ),
    ];
  }

  String _groupSubtitle(Group group) {
    final now = group.realNow;
    if (now.isEmpty) {
      return group.type.name;
    }
    return '${group.type.name} · $now';
  }

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final groups = ref.watch(groupsProvider);
    final sections = _buildSections(context, groups);
    return Scaffold(
      title: localizations.nodeInspectorSelectTarget,
      searchState: AppBarSearchState(
        onSearch: (value) => setState(() => _query = value),
      ),
      body: Builder(
        builder: (context) => sections.isEmpty
            ? NullStatus(
                illustration: NullStatusIllustration.proxies,
                label: localizations.nullTip(localizations.proxies),
              )
            : PrismListView(
                controller: _scrollController,
                itemCount: sections.length,
                itemBuilder: (_, index) => sections[index],
                padding: context.listInsets.page(
                  top: context.sectionsTopPadding,
                  bottom: 20 + context.bottomInset,
                ),
              ),
      ),
    );
  }
}
