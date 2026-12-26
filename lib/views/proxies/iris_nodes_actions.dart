part of 'iris_nodes_panel.dart';

class _PanelActionRow extends StatelessWidget {
  const _PanelActionRow({
    required this.opened,
    required this.controller,
    required this.matchedCount,
    required this.isTesting,
    required this.isAutoGroup,
    required this.isPinned,
    required this.onQueryChanged,
    required this.onTest,
    required this.onRestoreAuto,
  });

  final bool opened;
  final TextEditingController controller;
  final int matchedCount;
  final bool isTesting;
  final bool isAutoGroup;
  final bool isPinned;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onTest;
  final VoidCallback onRestoreAuto;

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    final testLabel = opened
        ? strings.testMatched(matchedCount)
        : strings.testGroup;
    return Row(
      spacing: 6,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: IrisSwitcher(
            duration: opened ? IrisMotion.expand : IrisMotion.leave,
            switchInCurve: opened ? IrisMotion.reveal : IrisMotion.exit,
            child: opened
                ? SearchField(
                    controller: controller,
                    height: 44,
                    autofocus: true,
                    autocorrect: false,
                    hintText: strings.search,
                    fill: SurfaceLevel.card.colorOf(scheme),
                    onChanged: onQueryChanged,
                  )
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isAutoGroup
                              ? (isPinned ? strings.pinnedGroup : strings.auto)
                              : strings.manualGroup,
                          style: AppTextStyle.footnote.of(context),
                        ),
                        if (isAutoGroup && isPinned)
                          _PanelButton(
                            label: strings.restoreAuto,
                            glyph: AppGlyphs.refresh,
                            emphasized: true,
                            onPressed: onRestoreAuto,
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width.clamp(0.0, 400.0) * .4,
          ),
          child: _PanelButton(
            label: testLabel,
            glyph: AppGlyphs.speed,
            loading: isTesting,
            onPressed: isTesting || matchedCount == 0 ? null : onTest,
          ),
        ),
      ],
    );
  }
}

class _PanelButton extends StatelessWidget {
  const _PanelButton({
    required this.label,
    required this.onPressed,
    this.glyph,
    this.loading = false,
    this.emphasized = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Glyph? glyph;
  final bool loading;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final enabled = onPressed != null;
    final bg = emphasized && enabled
        ? scheme.irisSelectedBg
        : SurfaceLevel.card.colorOf(scheme);
    final fg = emphasized && enabled
        ? scheme.irisSelectedFg
        : enabled
        ? scheme.onSurface
        : scheme.onSurfaceVariant;
    final border = emphasized && enabled
        ? scheme.irisSelectedBg
        : scheme.irisHairline;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: PressRegion(
        onTap: onPressed,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: bg,
            shape: AppShape.xs.copyWith(
              side: BorderSide(color: border, width: 1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (loading &&
                    glyph == AppGlyphs.speed &&
                    !context.disableAnimations)
                  const SizedBox(width: 20, height: 15, child: ProbePulse())
                else if (loading && !context.disableAnimations)
                  ActivityIndicator(size: 14, color: fg)
                else if (glyph != null)
                  NeonIcon(glyph!, size: 15, color: fg),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                    style: AppTextStyle.caption1
                        .of(context, emphasized: emphasized || enabled)
                        .copyWith(color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineTextAction extends StatelessWidget {
  const _InlineTextAction({
    required this.label,
    required this.glyph,
    required this.onTap,
  });

  final String label;
  final Glyph glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: PressRegion(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 15),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              NeonIcon(glyph, size: 14, color: scheme.irisSlate),
              Text(
                label,
                style: AppTextStyle.caption1
                    .of(context, emphasized: true)
                    .copyWith(color: scheme.irisSlate),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleContextBar extends ConsumerStatefulWidget {
  const _RoleContextBar({
    super.key,
    required this.effectiveNode,
    required this.onOpenConnections,
  });

  final String? effectiveNode;
  final VoidCallback onOpenConnections;

  @override
  ConsumerState<_RoleContextBar> createState() => _RoleContextState();
}

class _RoleContextState extends ConsumerState<_RoleContextBar> {
  bool _requested = false;

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final scheme = context.colorScheme;
    final node = widget.effectiveNode;
    final entry = node == null
        ? null
        : ref.watch(
            outboundIpProbeProvider.select((state) => state.entryOf(node)),
          );
    final ipInfo = entry?.phase == ProbePhase.fresh ? entry?.value : null;
    final quality = !_requested || ipInfo == null
        ? null
        : ref.watch(ipQualityProvider(ipInfo.ip)).value;
    final org = switch (quality) {
      IpQuality(organization: final name?) when name.isNotEmpty => name,
      IpQuality(asn: final asn?) => 'AS$asn',
      _ => null,
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(scheme),
        shape: AppShape.xs.copyWith(
          side: BorderSide(color: scheme.irisSubtleHairline, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                if (node != null)
                  _PanelButton(
                    label: strings.verifyOutboundIp,
                    glyph: AppGlyphs.location,
                    loading: entry?.isLoading ?? false,
                    onPressed: (entry?.isLoading ?? false)
                        ? null
                        : () {
                            setState(() => _requested = true);
                            ref.read(outboundIpProbeProvider.notifier).refresh([
                              node,
                            ]);
                          },
                  ),
                if (ipInfo != null)
                  PressRegion(
                    onTap: () => showIpQualitySheet(context, ip: ipInfo.ip),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        if (ipInfo.countryCode.isNotEmpty)
                          IrisRegionBadge(ipInfo.countryCode.toUpperCase()),
                        Text(
                          ipInfo.ip,
                          style: AppTextStyle.caption1
                              .of(context, emphasized: true)
                              .toJetBrainsMono
                              .copyWith(color: scheme.onSurface),
                        ),
                        if (org != null)
                          Text(
                            org,
                            style: AppTextStyle.caption1
                                .of(context)
                                .copyWith(color: scheme.onSurfaceVariant),
                          ),
                      ],
                    ),
                  )
                else if (entry?.phase == ProbePhase.failed)
                  Text(
                    strings.serviceFailed,
                    style: AppTextStyle.caption1
                        .of(context, emphasized: true)
                        .copyWith(color: scheme.error),
                  ),
              ],
            ),
            _InlineTextAction(
              label: strings.checkInConnections,
              glyph: AppGlyphs.connections,
              onTap: widget.onOpenConnections,
            ),
          ],
        ),
      ),
    );
  }
}
