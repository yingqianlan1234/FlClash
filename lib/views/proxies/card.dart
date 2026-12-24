import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_sheet.dart';
import 'package:fl_clash/models/custom_proxy_names.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dashboard/widgets/current_outbound.dart' show isBuiltinOutbound;
import '../iris_motion.dart';

void selectGroupProxy(
  WidgetRef ref, {
  required String groupName,
  required GroupType groupType,
  required String proxyName,
}) {
  final isComputedSelected = groupType.isComputedSelected;
  if (isComputedSelected || groupType == GroupType.Selector) {
    ref.read(proxiesActionProvider.notifier).updateCurrentGroupName(groupName);
    final currentProxyName = ref.read(proxyNameProvider(groupName));
    final nextProxyName = switch (isComputedSelected) {
      true => currentProxyName == proxyName ? '' : proxyName,
      false => proxyName,
    };
    ref
        .read(proxiesActionProvider.notifier)
        .changeProxyDebounce(groupName, nextProxyName);
    return;
  }
  dialogs.showBanner(
    currentAppLocalizations.notSelectedTip,
    level: BannerLevel.warning,
  );
}

/// Built-ins and groups have no definition, and a custom profile's own proxies
/// are the local proxies already.
bool _isAddableToLocal(Proxy proxy, {required bool isCustomProfile}) {
  return (proxy.providerName != null || !isCustomProfile) &&
      !reservedCustomProxyNames.contains(proxy.name) &&
      GroupTypeExtension.getGroupType(proxy.type) == null;
}

class ProxyCard extends ConsumerWidget {
  final String groupName;
  final bool matrix;
  final Proxy proxy;
  final GroupType groupType;
  final ProxyCardType type;
  final String? testUrl;

  const ProxyCard({
    super.key,
    required this.groupName,
    this.matrix = false,
    required this.testUrl,
    required this.proxy,
    required this.groupType,
    required this.type,
  });

  Measure get measure => globalState.measure;

  Widget _buildProxyNameText(BuildContext context, {required bool inverted}) {
    final scheme = context.colorScheme;
    final style = AppTextStyle.subheadline
        .of(context, emphasized: true)
        .copyWith(color: inverted ? scheme.irisSelectedFg : scheme.onSurface);
    final lines = type == ProxyCardType.compact ? 1 : 2;
    return SizedBox(
      height: measure.textHeight(AppTextStyle.subheadline) * lines,
      child: IrisNameText(
        proxy.name,
        maxLines: lines,
        inverted: inverted,
        style: style,
      ),
    );
  }

  void _handleSelect(WidgetRef ref) {
    selectGroupProxy(
      ref,
      groupName: groupName,
      groupType: groupType,
      proxyName: proxy.name,
    );
  }

  void _handleAddToLocalProxies(WidgetRef ref) {
    final proxiesAction = ref.read(proxiesActionProvider.notifier);
    globalState.safeRun(() => proxiesAction.addToLocalProxies(proxy.name));
  }

  List<PopupMenuItem> _menuItems(
    BuildContext context,
    WidgetRef ref, {
    required bool inUse,
    required bool pinned,
    required bool addable,
  }) {
    final appLocalizations = context.appLocalizations;
    return [
      if (groupType == GroupType.Selector)
        PopupMenuItem(
          glyph: AppGlyphs.checkCircle,
          label: appLocalizations.select,
          checked: inUse,
          onPressed: () => _handleSelect(ref),
        )
      else if (groupType.isComputedSelected)
        PopupMenuItem(
          glyph: AppGlyphs.pin,
          label: appLocalizations.preferred,
          checked: pinned,
          onPressed: () => _handleSelect(ref),
        ),
      PopupMenuItem(
        glyph: AppGlyphs.info,
        label: appLocalizations.details(appLocalizations.nodes),
        onPressed: () => showNestedSheet<void>(
          context,
          builder: (_) => Scaffold(
            title: proxy.name,
            body: Builder(
              builder: (context) => ListView(
                padding: context.listInsets.page().copyWith(
                  top: context.contentTopPadding,
                ),
                children: [
                  generateSection(
                    title: groupName,
                    items: [
                      ListItem(
                        title: Text(proxy.name),
                        subtitle: Text(proxy.type),
                      ),
                      if (!isBuiltinOutbound(proxy.name) &&
                          GroupTypeExtension.getGroupType(proxy.type) == null)
                        _NodeProbe(name: proxy.name),
                      if (proxy.providerName case final source?)
                        ListItem(title: Text(source)),
                      ListItem(
                        title: Text(appLocalizations.delayTest),
                        trailing: _DelayText(
                          proxy: proxy,
                          testUrl: testUrl,
                          alignment: Alignment.centerRight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      if (addable)
        PopupMenuItem(
          glyph: AppGlyphs.listAdd,
          label: appLocalizations.addToLocalProxies,
          onPressed: () => _handleAddToLocalProxies(ref),
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final measure = globalState.measure;
    final isLoose = type == ProxyCardType.loose;
    return Consumer(
      builder: (context, ref, _) {
        final inUse = ref.watch(
          selectedProxyNameProvider(
            groupName,
          ).select((name) => name == proxy.name),
        );
        final pinned =
            groupType.isComputedSelected &&
            ref.watch(
              proxyNameProvider(groupName).select((name) => name == proxy.name),
            );
        final isCustomProfile = ref.watch(
          currentProfileProvider.select(
            (profile) => profile?.type == ProfileType.custom,
          ),
        );
        final inverted = inUse && matrix;
        final scheme = context.colorScheme;
        final delayText = _DelayText(
          proxy: proxy,
          testUrl: testUrl,
          alignment: isLoose ? Alignment.centerLeft : Alignment.centerRight,
          inverted: inverted,
        );
        final proxyNameText = _buildProxyNameText(context, inverted: inverted);
        final typeStyle = AppTextStyle.footnote
            .of(context)
            .copyWith(
              overflow: TextOverflow.ellipsis,
              color: inverted
                  ? scheme.irisSelectedSecondaryFg
                  : scheme.onSurfaceVariant,
            );
        final details = isLoose
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: measure.textHeight(AppTextStyle.footnote),
                    child: _ProxyDesc(proxy: proxy, style: typeStyle),
                  ),
                  const SizedBox(height: 6),
                  delayText,
                ],
              )
            : SizedBox(
                height: measure.textHeight(AppTextStyle.footnote),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      flex: 1,
                      child: TooltipText(
                        text: Text(proxy.type, maxLines: 1, style: typeStyle),
                      ),
                    ),
                    delayText,
                  ],
                ),
              );
        return ContextMenuRegion(
          menuItems: _menuItems(
            context,
            ref,
            inUse: inUse,
            pinned: pinned,
            addable: _isAddableToLocal(proxy, isCustomProfile: isCustomProfile),
          ),
          child: Card(
            radius: matrix ? AppCorner.none : AppCorner.md,
            fill: matrix ? const Color(0x00000000) : null,
            fillsSelection: matrix,
            enterActionsOnRight: true,
            key: key,
            onPressed: () => _handleSelect(ref),
            isSelected: inUse,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Expanded(child: proxyNameText),
                    if (pinned)
                      SelectionBadge(glyph: AppGlyphs.pin, tonal: !inUse)
                    else if (inUse)
                      const SelectionBadge(),
                  ],
                ),
                const SizedBox(height: 8),
                details,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NodeProbe extends ConsumerWidget {
  const _NodeProbe({required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.appLocalizations;
    final entry = ref.watch(
      outboundIpProbeProvider.select((state) => state.entryOf(name)),
    );
    final address = entry.phase == ProbePhase.fresh ? entry.value?.ip : null;
    return ListItem(
      title: Text(strings.outboundIp),
      subtitle: address != null
          ? Text(address)
          : entry.phase == ProbePhase.failed
          ? Text(strings.serviceFailed)
          : null,
      onTap: address == null
          ? null
          : () => showIpQualitySheet(context, ip: address),
      trailing: IconButton(
        tooltip: strings.healthCheck,
        onPressed: entry.isLoading
            ? null
            : () => ref.read(outboundIpProbeProvider.notifier).refresh([name]),
        icon: entry.isLoading
            ? const ActivityIndicator(size: 18)
            : const NeonIcon(AppGlyphs.refresh),
      ),
    );
  }
}

class _ProxyDesc extends ConsumerWidget {
  const _ProxyDesc({required this.proxy, required this.style});

  final Proxy proxy;
  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGroup = GroupType.values.any((type) => type.name == proxy.type);
    final nodeName = isGroup
        ? ref.watch(
            realSelectedProxyStateProvider(
              proxy.name,
            ).select((state) => state.proxyName),
          )
        : proxy.name;
    return EmojiText(
      nodeName == proxy.name ? proxy.type : '${proxy.type}($nodeName)',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

class _DelayText extends ConsumerStatefulWidget {
  const _DelayText({
    required this.proxy,
    required this.testUrl,
    required this.alignment,
    this.inverted = false,
  });

  final Proxy proxy;
  final String? testUrl;
  final Alignment alignment;
  final bool inverted;

  @override
  ConsumerState<_DelayText> createState() => _DelayTextState();
}

class _DelayTextState extends ConsumerState<_DelayText> {
  final FocusNode _focusNode = SkipTraversalFocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    final isFocused = _focusNode.hasPrimaryFocus;
    if (isFocused == _isFocused) {
      return;
    }
    setState(() {
      _isFocused = isFocused;
    });
  }

  void _handleTestCurrentDelay() {
    ref
        .read(proxiesActionProvider.notifier)
        .proxyDelayTest(widget.proxy, widget.testUrl);
  }

  Widget _withFocusRing(BuildContext context, Widget child) {
    if (!_isFocused) {
      return child;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -2,
          right: -3,
          bottom: -2,
          left: -3,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: AppShape.xs.copyWith(
                  side: focusRingSide(context.colorScheme),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final slot = globalState.measure.textHeight(AppTextStyle.footnote);
    final delay = ref.watch(
      delayProvider(proxyName: widget.proxy.name, testUrl: widget.testUrl),
    );
    final phase = ref.watch(
      delayTestPhaseProvider(
        proxyName: widget.proxy.name,
        testUrl: widget.testUrl,
      ),
    );
    return Actions(
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _handleTestCurrentDelay();
            return null;
          },
        ),
      },
      child: Focus(
        focusNode: _focusNode,
        child: SizedBox(
          height: slot,
          child: FadeBox(
            alignment: widget.alignment,
            child: phase != null || delay == null
                ? SizedBox(
                    height: slot,
                    width: slot,
                    child: _withFocusRing(context, switch (phase) {
                      DelayTestPhase.running =>
                        context.disableAnimations
                            ? NeonIcon(
                                AppGlyphs.speed,
                                size: slot,
                                color: widget.inverted
                                    ? context.colorScheme.irisSelectedFg
                                    : null,
                              )
                            : _ProbePulse(inverted: widget.inverted),
                      DelayTestPhase.queued => GlyphIcon(
                        AppGlyphs.clock,
                        size: slot,
                        color: widget.inverted
                            ? context.colorScheme.irisSelectedSecondaryFg
                            : context.colorScheme.onSurfaceVariant.opacity38,
                      ),
                      null => HoverTooltip(
                        message: context.appLocalizations.delayTest,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _handleTestCurrentDelay,
                          child: NeonIcon(
                            AppGlyphs.speed,
                            size: slot,
                            color: widget.inverted
                                ? context.colorScheme.irisSelectedFg
                                : null,
                          ),
                        ),
                      ),
                    }),
                  )
                : GestureDetector(
                    onTap: _handleTestCurrentDelay,
                    child: _withFocusRing(
                      context,
                      Text(
                        delay > 0
                            ? '$delay ms'
                            : delayFailureText(delay, context.appLocalizations),
                        maxLines: 1,
                        style: AppTextStyle.caption1
                            .of(
                              context,
                              emphasized: context.colorScheme
                                  .isFastOrErrorDelay(delay),
                            )
                            .toJetBrainsMono
                            .toTabular
                            .copyWith(
                              overflow: TextOverflow.ellipsis,
                              color: context.colorScheme.delayColor(
                                delay,
                                inverted: widget.inverted,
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

class _ProbePulse extends StatefulWidget {
  const _ProbePulse({this.inverted = false});

  final bool inverted;

  @override
  State<_ProbePulse> createState() => _ProbePulseState();
}

class _ProbePulseState extends State<_ProbePulse>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: IrisMotion.scan,
  )..repeat();

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.inverted
        ? context.colorScheme.irisSelectedFg
        : context.colorScheme.onSurface;
    return Semantics(
      label: context.appLocalizations.testingDelay,
      child: RepaintBoundary(
        child: CustomPaint(painter: _ProbeDots(_motion, ink)),
      ),
    );
  }
}

class _ProbeDots extends CustomPainter {
  _ProbeDots(this.motion, this.ink) : super(repaint: motion);

  final Animation<double> motion;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ink;
    for (var i = 0; i < 3; i++) {
      final progress = (motion.value - i / 5) % 1;
      final pulse = 1 - (progress * 2 - 1).abs();
      canvas.drawCircle(
        Offset(size.width * (i + 0.5) / 3, size.height / 2),
        size.shortestSide * (0.075 + 0.065 * pulse),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ProbeDots oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.motion != motion;
}
