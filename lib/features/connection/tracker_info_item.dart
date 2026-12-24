import 'package:collection/collection.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'tracker_app_well.dart';
import 'tracker_clock.dart';
import 'tracker_detail_parts.dart';
import 'tracker_menu.dart';
import 'tracker_selection.dart';
import 'tracker_texts.dart';

List<PopupMenuItem> trackerInfoMenuItems(
  BuildContext context,
  TrackerInfo trackerInfo, {
  ValueChanged<TrackerInfo>? onClose,
}) {
  final appLocalizations = context.appLocalizations;
  final metadata = trackerInfo.metadata;
  final destination = trackerEndpointText(
    metadata.destinationIP,
    metadata.destinationPort,
  );
  final menuActions = TrackerMenuScope.of(context);
  final close = onClose ?? menuActions?.close;
  final onlyApp = menuActions?.onlyApp;
  final hideHost = menuActions?.hideHost;
  // The row that opened the menu can leave the list before its sheet opens.
  final formHost = Navigator.of(context).overlay!.context;
  return [
    if (close != null && trackerInfo.isActive)
      PopupMenuItem(
        glyph: AppGlyphs.block,
        label: appLocalizations.closeConnection,
        danger: true,
        onPressed: () => close(trackerInfo),
      ),
    if (metadata.host.isNotEmpty)
      copyMenuItem(
        appLocalizations.copyHost,
        trackerCopyText(trackerInfo),
        section: const PopupMenuSection(),
      ),
    if (metadata.host.isEmpty && destination.isNotEmpty)
      copyMenuItem(
        appLocalizations.copyDestination,
        trackerCopyText(trackerInfo),
        section: const PopupMenuSection(),
      ),
    if (onlyApp != null && metadata.process.isNotEmpty)
      PopupMenuItem(
        glyph: AppGlyphs.filter,
        label: appLocalizations.onlyThisApp,
        section: const PopupMenuSection(),
        onPressed: () => onlyApp(trackerInfo),
      ),
    if (hideHost != null && trackerInfo.title.isNotEmpty)
      PopupMenuItem(
        glyph: AppGlyphs.eyeOff,
        label: appLocalizations.hideThisHost,
        section: onlyApp == null || metadata.process.isEmpty
            ? const PopupMenuSection()
            : null,
        onPressed: () => hideHost(trackerInfo),
      ),
    if (metadata.mitm)
      PopupMenuItem(
        glyph: AppGlyphs.eye,
        label: appLocalizations.viewHttp,
        section: const PopupMenuSection(),
        onPressed: () => showTrackerInfoDetail(
          formHost,
          trackerInfo,
          appLocalizations.details(appLocalizations.connection),
          opensRequests: true,
        ),
      ),
  ];
}

class TrackerInfoItem extends StatelessWidget {
  final TrackerInfo trackerInfo;
  final ValueChanged<TrackerInfo>? onClose;
  final String detailTitle;

  /// With its latest traffic, which [traffic] tells of.
  final ValueGetter<TrackerInfo>? latest;
  final Listenable? traffic;

  const TrackerInfoItem({
    super.key,
    required this.trackerInfo,
    this.onClose,
    required this.detailTitle,
    this.latest,
    this.traffic,
  });

  @override
  Widget build(BuildContext context) {
    final selection = TrackerSelection.maybeOf(context);
    if (selection == null) {
      return _buildRow(context, selected: false);
    }
    return TrackerSelected(
      id: trackerInfo.id,
      builder: (context, selected) => _buildRow(context, selected: selected),
    );
  }

  Widget _buildFigures() => switch ((traffic, latest)) {
    (final traffic?, final latest?) => ListenableBuilder(
      listenable: traffic,
      builder: (context, _) {
        final trackerInfo = latest();
        return MemoBuilder(
          inputs: [trackerInfo],
          builder: (_) => TrackerTraffic(trackerInfo: trackerInfo),
        );
      },
    ),
    _ => TrackerTraffic(trackerInfo: trackerInfo),
  };

  Widget _buildRow(BuildContext context, {required bool selected}) {
    final colorScheme = context.colorScheme;
    final metadata = trackerInfo.metadata;
    final secondary = colorScheme.onSurfaceVariant;
    final failure = trackerInfo.failure;
    final rule =
        trackerInfo.rulePayload == metadata.host && trackerInfo.rule.isNotEmpty
        ? trackerInfo.rule
        : trackerRuleLine(context.appLocalizations, trackerInfo);
    final target = Text(
      metadata.host.isNotEmpty
          ? metadata.host
          : trackerEndpointText(
              metadata.destinationIP,
              metadata.destinationPort,
            ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyle.subheadline.of(context, emphasized: true),
    );
    final small = AppTextStyle.caption1
        .of(context)
        .toTabular
        .copyWith(color: secondary);
    final route = DefaultTextStyle.merge(
      style: small,
      child: RecordLabelLine(
        text: rule,
        labels: [
          if (failure == null &&
              trackerInfo.chains.firstOrNull?.isNotEmpty == true)
            RecordLabel(label: trackerInfo.chains.first),
          ...trackerLabels(context, trackerInfo),
        ],
      ),
    );
    final age = TrackerLifetime(
      trackerInfo: trackerInfo,
      builder: (value) => Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.end,
        style: small,
      ),
    );
    final figures = _buildFigures();
    final row = WidthBuilder(
      builder: (context, width) {
        final wide = width >= 620;
        final totals = SizedBox(
          width: wide ? 104 : 84,
          height: 40,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: figures,
          ),
        );
        return DecorationListItem(
          isSelected: selected,
          leading: TrackerAppWell(trackerInfo: trackerInfo, size: 40),
          title: wide
              ? Row(
                  spacing: 12,
                  children: [
                    Expanded(flex: 4, child: target),
                    Expanded(flex: 4, child: route),
                    totals,
                    SizedBox(width: 74, child: age),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    target,
                    route,
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Text(
                            metadata.process,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: small,
                          ),
                        ),
                        totals,
                        Flexible(child: age),
                      ],
                    ),
                  ],
                ),
          onPressed: () => openTrackerInfo(
            context,
            latest?.call() ?? trackerInfo,
            detailTitle,
          ),
        );
      },
    );
    return ContextMenuRegion(
      menuBuilder: (context) => trackerInfoMenuItems(
        context,
        latest?.call() ?? trackerInfo,
        onClose: onClose,
      ),
      child: selected ? RecordSelectedRow(child: row) : row,
    );
  }
}

class TrackerTraffic extends StatelessWidget {
  final TrackerInfo trackerInfo;

  const TrackerTraffic({super.key, required this.trackerInfo});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final secondary = colorScheme.onSurfaceVariant;
    final total = trackerTotalText(trackerInfo);
    final active = trackerInfo.isActive;
    return PlainTextLines(spacing: 2, [
      (
        text: active ? trackerSpeedText(trackerInfo) : total,
        style: AppTextStyle.footnote
            .of(context, emphasized: active)
            .toTabular
            .copyWith(color: active ? colorScheme.onSurface : secondary),
      ),
      if (active)
        (
          text: total,
          style: AppTextStyle.caption2
              .of(context)
              .toTabular
              .copyWith(color: secondary),
        ),
    ]);
  }
}
