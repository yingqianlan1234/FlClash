import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart' show routedOutbound;
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/ui/delay_color.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/node_inspector/node_inspector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart';

import '../layout.dart';
import '../style.dart';
import 'card.dart';

const _missing = '—';
// Keep status colors legible over either extreme of wallpaper luminance.
const _minimumGlassOpacity = 0.90;
final _routedEntry = outboundIpProbeProvider.select(
  (state) => state.entryOf(routedOutbound),
);

class LandingInfoCard extends ConsumerStatefulWidget {
  const LandingInfoCard({super.key, required this.visible});

  final bool visible;

  @override
  ConsumerState<LandingInfoCard> createState() => _LandingInfoCardState();
}

class _LandingInfoCardState extends ConsumerState<LandingInfoCard> {
  bool _hadSample = false;
  RouteStamp? _refreshStamp;
  IpQuality? _lastQuality;

  void _refresh() {
    final route = ref.read(routeTrackerProvider);
    if (!route.live ||
        !route.synced ||
        !ref.read(appVisibleProvider) ||
        _refreshStamp != null ||
        ref.read(_routedEntry).isLoading) {
      return;
    }
    _refreshStamp = RouteStamp(
      coreEpoch: route.coreEpoch,
      routeVersion: route.routeVersion,
      hostEpoch: route.hostEpoch,
      proxied: route.proxied,
    );
    ref.read(outboundIpProbeProvider.notifier).refresh(const [
      routedOutbound,
    ], confirmFailure: false);
  }

  void _onProbe(ProbeEntry<IpInfo>? previous, ProbeEntry<IpInfo> next) {
    final refreshStamp = _refreshStamp;
    if (refreshStamp == null || next.isLoading) {
      return;
    }
    _refreshStamp = null;
    final route = ref.read(routeTrackerProvider);
    final ip = next.value?.ip;
    final stamp = next.stamp;
    if (ip == null ||
        stamp == null ||
        !route.isFresh(stamp) ||
        !route.isFresh(refreshStamp) ||
        !widget.visible ||
        !ref.read(appVisibleProvider)) {
      return;
    }
    final provider = ipQualityProvider(ip);
    if (ref.exists(provider)) {
      final quality = ref.read(provider);
      if (quality.hasError && !quality.isLoading) {
        ref.invalidate(provider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final active =
        widget.visible &&
        TickerMode.valuesOf(context).enabled &&
        ref.watch(appVisibleProvider) &&
        PageActivityScope.isActiveOf(context) &&
        ModalRoute.isCurrentOf(context) != false;
    final hideIp = ref.watch(appSettingProvider.select((s) => s.hideIp));
    final route = ref.watch(routeTrackerProvider);
    final entry = ref.watch(_routedEntry);
    final stamp = entry.stamp;
    final current = stamp != null && route.isFresh(stamp);
    final info = current ? entry.value : null;
    final probing = entry.isLoading && route.live;
    final failed = current && entry.phase == ProbePhase.failed;
    _hadSample = _hadSample || entry.value != null;

    if (active) {
      ref.listen(_routedEntry, _onProbe);
    } else {
      _refreshStamp = null;
    }

    final quality = active && info != null
        ? ref.watch(ipQualityProvider(info.ip))
        : null;
    final ip = info?.ip;
    if (active || _lastQuality?.ip != ip) {
      _lastQuality = quality?.value;
    }
    final status = switch ((probing, failed, _hadSample && !current)) {
      (true, _, _) => localizations.landingQuerying,
      (_, true, _) => localizations.landingQueryFailed,
      (_, _, true) => localizations.landingUnknown,
      _ => localizations.landingNotQueried,
    };
    return _LandingSurface(
      address: ip == null ? status : (hideIp ? '*****' : ip),
      countryCode: info?.countryCode,
      latencyMs: info?.latencyMs,
      quality: _lastQuality,
      qualityLoading: quality != null && quality.isLoading && !quality.hasValue,
      qualityFailed: quality != null && quality.hasError && !quality.isLoading,
      failed: failed,
      refreshing: active && probing,
      keepingAddress: info != null && probing,
      onRefresh: active && route.live && route.synced && !entry.isLoading
          ? _refresh
          : null,
      onTap: () => BaseNavigator.push(
        context,
        const NodeInspectorView(initialTarget: routedOutbound),
      ),
    );
  }
}

class LandingInfoPreview extends StatelessWidget {
  const LandingInfoPreview({super.key});

  @override
  Widget build(BuildContext context) =>
      _LandingSurface(address: context.appLocalizations.landingNotQueried);
}

class _LandingSurface extends StatelessWidget {
  const _LandingSurface({
    required this.address,
    this.countryCode,
    this.latencyMs,
    this.quality,
    this.qualityLoading = false,
    this.qualityFailed = false,
    this.failed = false,
    this.refreshing = false,
    this.keepingAddress = false,
    this.onRefresh,
    this.onTap,
  });

  final String address;
  final String? countryCode;
  final int? latencyMs;
  final IpQuality? quality;
  final bool qualityLoading;
  final bool qualityFailed;
  final bool failed;
  final bool refreshing;
  final bool keepingAddress;
  final VoidCallback? onRefresh;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final padding = dashboardCardPadding(density);
    final actionSize = density.isDesktop ? DashboardIconButton.size : 44.0;
    final localizations = context.appLocalizations;
    final colors = context.colorScheme;
    final tooltip = failed
        ? localizations.landingRetry
        : localizations.landingRefresh;

    return Stack(
      children: [
        DashboardCard(
          onTap: onTap,
          semanticLabel: onTap == null ? null : localizations.landingInspect,
          minimumFillOpacity: _minimumGlassOpacity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: DashboardCardHeader(
                      glyph: AppGlyphs.status,
                      title: localizations.landingInfo,
                      wrapTitle: true,
                    ),
                  ),
                  SizedBox.square(dimension: actionSize),
                ],
              ),
              LayoutBuilder(
                builder: (context, constraints) =>
                    _readings(context, density, constraints.maxWidth),
              ),
            ],
          ),
        ),
        if (onTap != null)
          PositionedDirectional(
            top: padding.top,
            end: padding.right,
            child: AbsorbPointer(
              absorbing: onRefresh == null,
              child: SizedBox.square(
                dimension: actionSize,
                child: refreshing
                    ? Center(
                        child: ActivityIndicator(
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                      )
                    : IconButton(
                        tooltip: tooltip,
                        padding: EdgeInsets.zero,
                        iconSize: DashboardIconButton.glyphSize,
                        style: ButtonStyle.from(
                          fixedSize: Size.square(actionSize),
                          tapTargetSize: TapTargetSize.shrinkWrap,
                          foregroundColor: colors.onSurfaceVariant,
                        ),
                        onPressed: onRefresh,
                        icon: const GlyphIcon(AppGlyphs.refresh),
                      ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _readings(
    BuildContext context,
    DashboardDensity density,
    double width,
  ) {
    final l10n = context.appLocalizations;
    final colors = context.colorScheme;
    final labelStyle = DashboardText.label(context);
    final valueStyle = AppTextStyle.footnote.of(context).toTabular;
    final addressStyle = DashboardText.figure(
      context,
      density == DashboardDensity.standard
          ? AppTextStyle.title1
          : AppTextStyle.title2,
      color: failed ? colors.error : colors.onSurface,
    ).copyWith(letterSpacing: 0);
    final delay = latencyMs;
    final delayText = delay == null ? _missing : '$delay ms';
    final delayStyle = AppTextStyle.footnote
        .of(context, emphasized: true)
        .toTabular
        .copyWith(color: colors.delayColor(delay) ?? colors.onSurfaceVariant);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    double textWidth(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
      )..layout();
      final width = painter.width.ceilToDouble();
      painter.dispose();
      return width;
    }

    final addressValue = Text(
      address.replaceAll(':', ':\u200B'),
      semanticsLabel: address,
      style: addressStyle,
    );
    final delayValue = Text(
      delayText,
      semanticsLabel: delay == null ? null : l10n.landingQueryDelay(delay),
      style: delayStyle,
    );
    final delayBelow =
        textWidth(address, addressStyle) +
            8 +
            textWidth(delayText, delayStyle) >
        width;
    final pending = qualityLoading ? '…' : _missing;
    final country = countryCode;
    final region = country == null || country.isEmpty
        ? _missing
        : country.toUpperCase();
    final asn = quality?.asn;
    final network = asn == null ? pending : 'AS$asn';

    const gap = 8.0;
    final organizationLabelWidth = math.max(
      textWidth(l10n.landingOrganization, labelStyle),
      textWidth(l10n.nodeInspectorIsp, labelStyle),
    );
    final stackNames = organizationLabelWidth + gap + scaler.scale(64) > width;
    final regionLabelWidth = textWidth(l10n.landingCountry, labelStyle);
    final asnLabelWidth = textWidth(l10n.ipAsn, labelStyle);
    final regionWidth = textWidth(region, valueStyle);
    final asnWidth = textWidth(network, valueStyle);
    final regionPairWidth = regionLabelWidth + gap + regionWidth;
    final asnPairWidth = asnLabelWidth + gap + asnWidth;
    final regionField = _field(
      l10n.landingCountry,
      region,
      labelStyle,
      valueStyle,
      stacked: regionPairWidth > width,
    );
    final asnField = _field(
      l10n.ipAsn,
      network,
      labelStyle,
      valueStyle,
      stacked: asnPairWidth > width,
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        if (regionPairWidth + gap + asnPairWidth <= width)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: gap,
            children: [
              SizedBox(width: regionPairWidth, child: regionField),
              SizedBox(width: asnPairWidth, child: asnField),
            ],
          )
        else ...[
          regionField,
          asnField,
        ],
        _field(
          l10n.landingOrganization,
          quality?.organization ?? pending,
          labelStyle,
          valueStyle,
          labelWidth: organizationLabelWidth,
          stacked: stackNames,
        ),
        _field(
          l10n.nodeInspectorIsp,
          quality?.isp ?? pending,
          labelStyle,
          valueStyle,
          labelWidth: organizationLabelWidth,
          stacked: stackNames,
        ),
        if (qualityFailed)
          Text(
            l10n.landingQualityFailed,
            style: labelStyle.copyWith(color: colors.error),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (delayBelow)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              addressValue,
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: delayValue,
              ),
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: gap,
            children: [
              Expanded(child: addressValue),
              delayValue,
            ],
          ),
        if (keepingAddress) Text(l10n.landingRefreshing, style: labelStyle),
        body,
      ],
    );
  }

  Widget _field(
    String label,
    String value,
    TextStyle labelStyle,
    TextStyle valueStyle, {
    double? labelWidth,
    required bool stacked,
  }) {
    final name = Text(label, style: labelStyle);
    final text = Text(
      value,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: valueStyle,
    );
    return stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [name, text],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 8,
            children: [
              SizedBox(width: labelWidth, child: name),
              Expanded(child: text),
            ],
          );
  }
}
