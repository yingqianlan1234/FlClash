import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/labels.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/views/node_inspector/node_inspector.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/shapes/shapes.dart';

import 'card.dart';

const _builtinOutbounds = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};

bool isBuiltinOutbound(String name) => _builtinOutbounds.contains(name);

const _ipMask = '*****';
const _missing = '—';

final _routedEntry = outboundIpProbeProvider.select(
  (state) => state.entryOf(routedOutbound),
);

const _decorationGrowth = 0.12;

const _decorationTurn = 2 * math.pi / 12;

/// The address the proxied traffic leaves by, next to the start button.
class CurrentOutboundCard extends ConsumerStatefulWidget {
  const CurrentOutboundCard({super.key, this.preview = false});

  final bool preview;

  @override
  ConsumerState<CurrentOutboundCard> createState() =>
      _CurrentOutboundCardState();
}

class _CurrentOutboundCardState extends ConsumerState<CurrentOutboundCard> {
  OutboundIpProbe? _probe;
  RouteStamp? _refreshStamp;
  IpQuality? _lastQuality;
  String? _qualityIp;
  bool _hadSample = false;

  @override
  void initState() {
    super.initState();
    _watchOutbound();
  }

  @override
  void didUpdateWidget(CurrentOutboundCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watchOutbound();
  }

  void _watchOutbound() {
    if (!widget.preview && _probe == null) {
      final probe = ref.read(outboundIpProbeProvider.notifier);
      probe.watch(routedOutbound);
      _probe = probe;
    }
  }

  @override
  void dispose() {
    _probe?.unwatch(routedOutbound);
    super.dispose();
  }

  void _refresh(RouteState route) {
    if (_refreshStamp != null || ref.read(_routedEntry).isLoading) {
      return;
    }
    _refreshStamp = RouteStamp(
      coreEpoch: route.coreEpoch,
      routeVersion: route.routeVersion,
      hostEpoch: route.hostEpoch,
      proxied: route.proxied,
    );
    _probe?.refresh(const [routedOutbound], confirmFailure: false);
  }

  void _retryQuality(ProbeEntry<IpInfo>? previous, ProbeEntry<IpInfo> next) {
    final refresh = _refreshStamp;
    if (refresh == null || next.isLoading) {
      return;
    }
    _refreshStamp = null;
    final route = ref.read(routeTrackerProvider);
    final stamp = next.stamp;
    final ip = next.value?.ip;
    if (widget.preview ||
        !ref.read(appVisibleProvider) ||
        ip == null ||
        stamp == null ||
        !route.isFresh(stamp) ||
        !route.isFresh(refresh)) {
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
    final density = DashboardDensityScope.of(context);
    final hasProfile = ref.watch(
      profilesProvider.select((state) => state.isNotEmpty),
    );
    final isStart = ref.watch(isStartProvider);
    final suspended = isStart && ref.watch(suspendProvider);
    final rootAccess =
        rsFeature && (ref.watch(rootAccessProvider).value ?? false);
    final appVisible = ref.watch(appVisibleProvider);
    final active =
        !widget.preview &&
        appVisible &&
        TickerMode.valuesOf(context).enabled &&
        PageActivityScope.isActiveOf(context) &&
        ModalRoute.isCurrentOf(context) != false;
    final route = ref.watch(routeTrackerProvider);
    final entry = ref.watch(_routedEntry);
    final stamp = entry.stamp;
    final fresh = stamp != null && route.isFresh(stamp);
    final ipInfo = fresh ? entry.value : null;
    final probing = entry.isLoading && route.live;
    final failed = fresh && entry.phase == ProbePhase.failed;
    _hadSample = _hadSample || entry.value != null;
    if (active) {
      ref.listen(_routedEntry, _retryQuality);
    } else {
      _refreshStamp = null;
    }

    final ip = ipInfo?.ip;
    if (active || ip != _qualityIp) {
      _qualityIp = active ? ip : null;
    }
    final qualityState = _qualityIp != null && (active || widget.preview)
        ? ref.watch(ipQualityProvider(_qualityIp!))
        : null;
    if (qualityState != null || _lastQuality?.ip != ip) {
      _lastQuality = qualityState?.value;
    }
    final quality = _lastQuality;
    final qualityLoading = qualityState?.isLoading == true && quality == null;
    final qualityFailed = qualityState?.hasError == true && !qualityLoading;
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final metrics = _OutboundMetrics.of(density);
    final appLocalizations = context.appLocalizations;
    final colorScheme = context.colorScheme;
    final colors = DashboardColors.of(context);
    final (chipLabel, chipTone) = suspended
        ? (appLocalizations.suspended, DashboardChipTone.warn)
        : isStart
        ? (appLocalizations.running, DashboardChipTone.ok)
        : (appLocalizations.notRunning, DashboardChipTone.idle);
    final address = switch (ipInfo) {
      final info? => hideIp ? _ipMask : info.ip,
      null when probing => appLocalizations.landingQuerying,
      null when failed => appLocalizations.landingQueryFailed,
      null when _hadSample => appLocalizations.landingUnknown,
      _ => appLocalizations.landingNotQueried,
    };
    final wideAddress =
        !density.isDesktop && ipInfo != null && address.contains(':');
    final readings = _ExitReadings(
      address: address,
      isAddress: ipInfo != null,
      latencyMs: ipInfo?.latencyMs,
      failed: failed,
      active: isStart,
      style: wideAddress ? AppTextStyle.headline : metrics.ip,
    );
    final actionSize = density.isDesktop ? DashboardIconButton.size : 44.0;
    final scale = DashboardDensityScope.scaleOf(context);
    final headerHeight =
        (density.isDesktop ? DashboardCardHeader.height : 26) * scale;
    final padding = metrics.padding.resolve(Directionality.of(context));
    final actionTop = padding.top + (headerHeight - actionSize) / 2;
    final buttonTop = math.max(0.0, (actionSize - headerHeight) / 2);
    final onRefresh = active && route.live && route.synced && !entry.isLoading
        ? () => _refresh(route)
        : null;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: rootAccess ? 1 : 0),
          duration: context.motionDuration(commonDuration),
          builder: (context, root, child) => DashboardCard(
            padding: EdgeInsets.zero,
            minimumFillOpacity: 0.90,
            onTap: widget.preview
                ? null
                : () => BaseNavigator.push(
                    context,
                    const NodeInspectorView(initialTarget: routedOutbound),
                  ),
            semanticLabel: rootAccess
                ? '${appLocalizations.status} ${appLocalizations.root} ${appLocalizations.landingInspect}'
                : appLocalizations.landingInspect,
            side: root == 0
                ? BorderSide.none
                : BorderSide(
                    color: context.colorScheme.primary.withValues(alpha: root),
                    width: 1.5,
                  ),
            child: child!,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipPath(
                  clipper: ShapeBorderClipper(
                    shape: AppShape.all(dashboardCardRadius(density)),
                    textDirection: Directionality.of(context),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PositionedDirectional(
                        end: metrics.decorationEnd,
                        top: metrics.decorationTop,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: isStart ? 1 : 0),
                          duration: context.motionDuration(_morphDuration),
                          curve: Curves.easeOutBack,
                          builder: (_, progress, _) => Transform.rotate(
                            angle: _decorationTurn * progress,
                            child: Transform.scale(
                              scale: 1 + _decorationGrowth * progress,
                              child: ShapeBadge(
                                shape: MaterialShapes.cookie12Sided,
                                color: Color.lerp(
                                  colors.tone,
                                  Color.alphaBlend(
                                    colorScheme.primary.withValues(alpha: 0.1),
                                    colors.card,
                                  ),
                                  progress.clamp(0, 1),
                                )!,
                                size: metrics.decorationSize,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: metrics.padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: actionSize + 8),
                      child: LayoutBuilder(
                        builder: (context, constraints) => DashboardCardHeader(
                          glyph: AppGlyphs.status,
                          title: appLocalizations.status,
                          wrapTitle: !density.isDesktop,
                          leading: [
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    constraints.maxWidth *
                                    (scale > 1.5 ? 0.4 : 0.55),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: DashboardChip(
                                  label: chipLabel,
                                  tone: chipTone,
                                  dot: isStart,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (wideAddress)
                      Padding(
                        padding: EdgeInsets.only(top: metrics.ipTop, bottom: 4),
                        child: readings,
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: metrics.gap,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!wideAddress) ...[
                                SizedBox(height: metrics.ipTop),
                                readings,
                                const SizedBox(height: 4),
                              ],
                              _IpChips(
                                quality: quality,
                                loading:
                                    probing && ipInfo == null || qualityLoading,
                                qualityFailed: qualityFailed,
                                large: !density.isDesktop,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.only(top: buttonTop),
                          child: SizedBox(
                            width: metrics.buttonSlot,
                            child: Center(
                              child: _StartToggle(
                                size: metrics.buttonSize,
                                enabled: hasProfile,
                                running: isStart,
                                suspended: suspended,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (density.isDesktop)
                      const Spacer()
                    else
                      const SizedBox(height: 8),
                    _Cells(
                      countryCode: ipInfo?.countryCode,
                      quality: quality,
                      loading: qualityLoading,
                      active: isStart && !suspended,
                      desktop: density.isDesktop,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!widget.preview)
          PositionedDirectional(
            top: actionTop,
            end: 12,
            child: AbsorbPointer(
              absorbing: onRefresh == null,
              child: SizedBox.square(
                dimension: actionSize,
                child: active && probing
                    ? Semantics(
                        label: ipInfo == null
                            ? appLocalizations.landingQuerying
                            : appLocalizations.landingRefreshing,
                        child: Center(
                          child: ActivityIndicator(
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : IconButton(
                        tooltip: failed
                            ? appLocalizations.landingRetry
                            : appLocalizations.landingRefresh,
                        padding: EdgeInsets.zero,
                        iconSize: DashboardIconButton.glyphSize,
                        style: ButtonStyle.from(
                          fixedSize: Size.square(actionSize),
                          tapTargetSize: TapTargetSize.shrinkWrap,
                          foregroundColor: colorScheme.onSurfaceVariant,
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
}

class _OutboundMetrics {
  const _OutboundMetrics({
    required this.padding,
    required this.gap,
    required this.ipTop,
    required this.ip,
    required this.buttonSize,
    required this.buttonSlot,
    required this.decorationSize,
    required this.decorationEnd,
    required this.decorationTop,
  });

  factory _OutboundMetrics.of(DashboardDensity density) => switch (density) {
    DashboardDensity.standard => _OutboundMetrics(
      padding: dashboardCardPadding(density),
      gap: 16,
      ipTop: 10,
      ip: AppTextStyle.title1,
      buttonSize: 96,
      buttonSlot: 120,
      decorationSize: 290,
      decorationEnd: -64,
      decorationTop: -87,
    ),
    DashboardDensity.compact => _OutboundMetrics(
      padding: dashboardCardPadding(density),
      gap: 16,
      ipTop: 8,
      ip: AppTextStyle.title2,
      buttonSize: 76,
      buttonSlot: 100,
      decorationSize: 250,
      decorationEnd: -64,
      decorationTop: -75,
    ),
    DashboardDensity.mobile => const _OutboundMetrics(
      padding: EdgeInsetsDirectional.fromSTEB(18, 18, 14, 18),
      gap: 8,
      ipTop: 8,
      ip: AppTextStyle.title2,
      buttonSize: 76,
      buttonSlot: 76,
      decorationSize: 240,
      decorationEnd: -60,
      decorationTop: -66,
    ),
  };

  final EdgeInsetsGeometry padding;
  final double gap;
  final double ipTop;
  final AppTextStyle ip;
  final double buttonSize;
  final double buttonSlot;
  final double decorationSize;
  final double decorationEnd;
  final double decorationTop;
}

class _ExitReadings extends StatelessWidget {
  const _ExitReadings({
    required this.address,
    required this.isAddress,
    required this.latencyMs,
    required this.failed,
    required this.active,
    required this.style,
  });

  final String address;
  final bool isAddress;
  final int? latencyMs;
  final bool failed;
  final bool active;
  final AppTextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final desktop = DashboardDensityScope.of(context).isDesktop;
    final latency = latencyMs;
    final ink = failed
        ? colors.error
        : active
        ? colors.onSurface
        : colors.onSurfaceVariant;
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          address.replaceAll(':', ':\u200B'),
          semanticsLabel: isAddress ? address : null,
          maxLines: desktop ? 2 : null,
          overflow: desktop ? TextOverflow.ellipsis : TextOverflow.clip,
          style: DashboardText.figure(
            context,
            isAddress ? style : AppTextStyle.headline,
            color: ink,
          ).copyWith(letterSpacing: 0),
        ),
        Text(
          latency == null ? _missing : '$latency ms',
          semanticsLabel: latency == null
              ? null
              : context.appLocalizations.landingQueryDelay(latency),
          style: AppTextStyle.footnote
              .of(context, emphasized: true)
              .toTabular
              .copyWith(
                color: colors.delayColor(latency) ?? colors.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

double _chipHeight(bool large) => large ? 28 : 24;

const _chipSkeletonWidths = [48.0, 72.0];

class _IpChips extends StatelessWidget {
  const _IpChips({
    required this.quality,
    required this.loading,
    required this.qualityFailed,
    required this.large,
  });

  final IpQuality? quality;
  final bool loading;
  final bool qualityFailed;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final height = _chipHeight(large);
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: switch (quality) {
        final quality? => [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: DashboardChip(
              label: quality.type.label(context),
              large: large,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: DashboardChip(
              label: '${l10n.ipQualityShort} ${quality.level.label(context)}',
              tone: switch (quality.level) {
                IpQualityLevel.good => DashboardChipTone.ok,
                IpQualityLevel.normal => DashboardChipTone.idle,
                IpQualityLevel.risky => DashboardChipTone.warn,
              },
              large: large,
            ),
          ),
        ],
        null when loading => [
          for (final width in _chipSkeletonWidths)
            SkeletonPill(width: width, height: height),
        ],
        null => [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: DashboardChip(label: l10n.ipTypeUnknown, large: large),
          ),
          if (qualityFailed)
            Text(
              l10n.landingQualityFailed,
              style: DashboardText.label(context),
            ),
        ],
      },
    );
  }
}

class _Cells extends StatelessWidget {
  const _Cells({
    required this.countryCode,
    required this.quality,
    required this.loading,
    required this.active,
    required this.desktop,
  });

  final String? countryCode;
  final IpQuality? quality;
  final bool loading;
  final bool active;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final country = countryCode;
    final isp = quality?.isp;
    final organization = quality?.organization;
    final asn = quality?.asn;
    Widget name(String value) => TooltipText(
      text: Text(
        value,
        maxLines: desktop ? 1 : 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyle.footnote.of(context, emphasized: true),
      ),
    );
    final readings = [
      _Cell(
        label: l10n.runTime,
        value: active ? const _RunTimeValue() : const _Placeholder(),
      ),
      _Cell(
        label: l10n.country,
        value: _CellText(
          country == null || country.isEmpty ? _missing : country.toUpperCase(),
        ),
      ),
      _Cell(
        label: l10n.ipAsn,
        value: _CellText(asn == null ? _missing : 'AS$asn'),
      ),
    ];
    final names = [
      _Cell(
        label: l10n.ipOrganization,
        value: organization != null && organization.isNotEmpty
            ? name(organization)
            : loading
            ? SkeletonText(width: 96, style: _cellStyle(context))
            : const _Placeholder(),
      ),
      _Cell(
        label: l10n.nodeInspectorIsp,
        value: isp == null || isp.isEmpty ? const _Placeholder() : name(isp),
      ),
    ];
    Widget row(List<_Cell> cells) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [for (final cell in cells) Expanded(child: cell)],
    );
    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Expanded(flex: 4, child: readings[0]),
          Expanded(flex: 3, child: readings[1]),
          Expanded(flex: 5, child: readings[2]),
          Expanded(flex: 7, child: names[0]),
          Expanded(flex: 6, child: names[1]),
        ],
      );
    }
    final scale = DashboardDensityScope.scaleOf(context);
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (constraints.maxWidth / scale < 200) ...[
            row(readings.take(2).toList()),
            readings.last,
          ] else
            row(readings),
          row(names),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DashboardText.label(context),
        ),
        const SizedBox(height: 2),
        value,
      ],
    );
  }
}

TextStyle _cellStyle(BuildContext context) =>
    AppTextStyle.subheadline.of(context, emphasized: true).toTabular;

class _CellText extends StatelessWidget {
  const _CellText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: _cellStyle(context),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return const _CellText(_missing);
  }
}

class _RunTimeValue extends ConsumerWidget {
  const _RunTimeValue();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CellText(getTimeText(ref.watch(runTimeProvider)));
  }
}

const _morphDuration = Duration(milliseconds: 450);
const _stateDuration = Duration(milliseconds: 150);

final _startMorph = Morph(MaterialShapes.circle, MaterialShapes.cookie9Sided);

Path _morphPath(double progress) => _startMorph.toPath(progress: progress);

double _morphTurn(double progress) => progress * 2 * math.pi / 9;

/// A circle with a play glyph while stopped that grows the cookie-9 of a
/// running tunnel, the way the M3 Expressive loader morphs between shapes.
class _StartToggle extends ConsumerStatefulWidget {
  const _StartToggle({
    required this.size,
    required this.enabled,
    required this.running,
    required this.suspended,
  });

  final double size;
  final bool enabled;
  final bool running;
  final bool suspended;

  @override
  ConsumerState<_StartToggle> createState() => _StartToggleState();
}

class _StartToggleState extends ConsumerState<_StartToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _morphDuration,
    value: widget.running ? 1 : 0,
  );
  late final CurvedAnimation _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCubic,
  );
  var _hovered = false;
  var _pressed = false;
  var _focused = false;

  /// The M3 state layer, painted inside the shape: the card's decoration
  /// covers the button, so ink on the card would never show.
  double get _overlay => !widget.enabled
      ? 0
      : _focused
      ? 0.1
      : _hovered
      ? 0.08
      : 0;

  @override
  void didUpdateWidget(_StartToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.running != widget.running) {
      widget.running ? _controller.forward() : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    ref.read(commonActionProvider.notifier).toggleRunning();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final appLocalizations = context.appLocalizations;
    final glass = LiquidGlassScope.of(context);
    final size = widget.size;
    final enabled = widget.enabled;
    final fill = enabled
        ? colorScheme.primary
        : DashboardColors.of(context).tone2;
    final ink = enabled ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;
    final tooltip = widget.suspended
        ? appLocalizations.suspended
        : widget.running
        ? appLocalizations.stop
        : appLocalizations.start;
    final stateDuration = context.motionDuration(_stateDuration);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        child: PressRegion(
          onTap: enabled ? _toggle : null,
          onHover: (value) => setState(() => _hovered = value),
          onPressedChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: ElasticPress(
            enabled: enabled,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _overlay),
              duration: stateDuration,
              builder: (_, overlay, child) => AnimatedBuilder(
                animation: _progress,
                builder: (_, child) {
                  final progress = _progress.value;
                  final color = Color.alphaBlend(
                    ink.withValues(alpha: overlay),
                    fill,
                  );
                  return CustomPaint(
                    painter: _MorphPainter(
                      progress: progress,
                      color: glass ? null : color,
                      shadow: enabled
                          ? colorScheme.primary.withValues(alpha: 0.3)
                          : Colors.transparent,
                      ring: _focused
                          ? focusRingSide(colorScheme, standsOff: true)
                          : null,
                    ),
                    child: glass
                        ? LiquidGlass(
                            style: LiquidGlassStyle.tinted(colorScheme, color),
                            clipper: _MorphClipper(progress),
                            pressed: _pressed,
                            child: child,
                          )
                        : child,
                  );
                },
                child: child,
              ),
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: widget.suspended
                      ? GlyphIcon(
                          AppGlyphs.wifiOff,
                          size: size * 0.34,
                          color: ink,
                          fill: 1,
                        )
                      : TweenAnimationBuilder<double>(
                          tween: Tween(end: widget.running ? 1 : 0),
                          duration: _morphDuration,
                          curve: Curves.easeOutBack,
                          builder: (_, progress, _) => GlyphIcon(
                            AppGlyphs.playPause(progress),
                            size: size * 0.34,
                            color: ink,
                            fill: 1,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fills the morph, or with no [color] leaves its inside to glass and casts
/// [shadow] only outside it, as one under glass would show through.
class _MorphPainter extends CustomPainter {
  const _MorphPainter({
    required this.progress,
    required this.color,
    required this.shadow,
    required this.ring,
  });

  static const _shadowOffset = Offset(0, 6);
  static const _shadowBlur = 14.0;

  final double progress;
  final Color? color;
  final Color shadow;
  final BorderSide? ring;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _morphPath(progress);
    final color = this.color;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(_morphTurn(progress))
      ..scale(size.width, size.height)
      ..translate(-0.5, -0.5);
    if (shadow.a > 0) {
      canvas.save();
      if (color == null) {
        canvas.clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(const Rect.fromLTRB(-1, -1, 2, 2))
            ..addPath(path, Offset.zero),
        );
      }
      canvas
        ..translate(
          _shadowOffset.dx / size.width,
          _shadowOffset.dy / size.height,
        )
        ..drawPath(
          path,
          Paint()
            ..color = shadow
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              _shadowBlur / 2 / size.width,
            ),
        )
        ..restore();
    }
    if (color != null) {
      canvas.drawPath(path, Paint()..color = color);
    }
    if (ring case final ring?) {
      strokeUnitShape(canvas, path, size.width, ring);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MorphPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.shadow != shadow ||
      oldDelegate.ring != ring;
}

class _MorphClipper extends CustomClipper<Path> {
  const _MorphClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final transform =
        Matrix4.translationValues(size.width / 2, size.height / 2, 0)
          ..rotateZ(_morphTurn(progress))
          ..scaleByDouble(size.width, size.height, 1, 1)
          ..translateByDouble(-0.5, -0.5, 0, 1);
    return _morphPath(progress).transform(transform.storage);
  }

  @override
  bool shouldReclip(_MorphClipper oldClipper) =>
      oldClipper.progress != progress;
}
