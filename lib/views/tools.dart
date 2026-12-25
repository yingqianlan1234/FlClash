import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/views/backup_and_restore.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/views/hotkey.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/dns.dart';
import 'config/iris_config_canvas.dart';
import 'config/mitm.dart';
import 'config/network.dart';
import 'config/on_demand.dart';
import 'config/tailscale.dart';
import 'connection/http_capture.dart';
import 'connection/requests.dart';
import 'dashboard/widgets/memory_info.dart';
import 'dashboard/widgets/outbound_mode.dart';
import 'dashboard/widgets/service_status_sheet.dart';
import 'developer.dart';
import 'iris_motion.dart';
import 'disclaimer.dart';
import 'theme.dart';

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolViewState();
}

class _ToolViewState extends ConsumerState<ToolsView> {
  late final ScrollController _controller;
  final _expanded = <String>{};

  Widget _domain(
    String id,
    String title,
    List<Widget> primary, {
    List<Widget> more = const [],
    String? footer,
  }) {
    final open = _expanded.contains(id);
    final strings = context.appLocalizations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Row(
              spacing: 12,
              children: [
                Text(
                  id,
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .toJetBrainsMono,
                ),
                Expanded(
                  child: Text(title, style: AppTextStyle.headline.of(context)),
                ),
              ],
            ),
          ),
        ),
        if (primary.isNotEmpty || more.isNotEmpty)
          generateGroup([
            ...primary,
            if (more.isNotEmpty)
              Semantics(
                expanded: open,
                child: ListItem(
                  title: Text(open ? strings.showLess : strings.showMore),
                  trailing: AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: context.motionDuration(
                      open ? IrisMotion.expand : IrisMotion.fast,
                    ),
                    curve: open ? IrisMotion.enter : IrisMotion.exit,
                    child: const GlyphIcon(Glyphs.caretDown, size: 14),
                  ),
                  onTap: () => setState(() {
                    if (open) {
                      _expanded.remove(id);
                    } else {
                      _expanded.add(id);
                    }
                  }),
                ),
              ),
          ]),
        if (more.isNotEmpty)
          IrisDisclosure(
            open: open,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: generateGroup(more),
            ),
          ),
        if (footer != null) ListFooter(text: footer, last: true),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    ref.listenManual(currentPageLabelProvider, (_, next) {
      if (next != PageLabel.profiles &&
          next != PageLabel.logs &&
          next != PageLabel.resources)
        return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            ref.read(currentPageLabelProvider) != next ||
            ref.read(shownPageLabelProvider) != PageLabel.tools)
          return;
        final destination = ref
            .read(moreToolsSelectorStateProvider)
            .navigationItems
            .where((item) => item.label == next)
            .firstOrNull;
        if (destination == null) return;
        ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.tools);
        pushNestedPage<void>(context, destination.builder(context));
      });
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildNavigationMenuItem(NavigationItem navigationItem) {
    final profile = navigationItem.label == PageLabel.profiles
        ? ref.watch(
            currentProfileProvider.select((profile) => profile?.realLabel),
          )
        : null;
    return ListItem.open(
      leading: NeonIcon(navigationItem.glyph),
      title: Text(navigationItem.label.label),
      subtitle: profile != null
          ? Text(profile, maxLines: 1, overflow: TextOverflow.ellipsis)
          : navigationItem.label == PageLabel.logs &&
                !ref.watch(appSettingProvider.select((state) => state.openLogs))
          ? Text(
              '${context.appLocalizations.logcat} · ${context.appLocalizations.disabled}',
            )
          : null,
      builder: navigationItem.builder,
      forceFull: navigationItem.modes.contains(NavigationItemMode.moreFull),
    );
  }

  Widget _diagnostics(List<NavigationItem> navigation, bool capture) {
    final strings = context.appLocalizations;
    return _domain(
      '04',
      strings.irisDataPrivacy,
      [
        for (final item in navigation)
          if (item.label == PageLabel.logs) _buildNavigationMenuItem(item),
        const _BackupItem(),
        logCaptureSwitch(),
        ListItem(
          leading: const NeonIcon(AppGlyphs.signal),
          title: Text(strings.serviceStatus),
          onTap: () => showServiceStatusSheet(context),
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.eye),
          title: Text(strings.httpCapture),
          subtitle: Text(
            capture ? strings.httpCaptureMemoryOnly : strings.httpCaptureOff,
          ),
          widget: const _CaptureSettings(),
        ),
        if (ref.watch(appSettingProvider.select((s) => s.developerMode)))
          const _DeveloperItem(),
      ],
      more: [
        ListItem(
          leading: const GlyphIcon(AppGlyphs.memory),
          title: Text(strings.memoryInfo),
          onTap: () => showNestedSheet<void>(
            context,
            builder: (_) => MemoryDetailSheet(coreInProcess: system.isAndroid),
          ),
        ),
        ListItem.open(
          leading: const NeonIcon(AppGlyphs.connections),
          title: Text(strings.dnsQueries),
          widget: const RequestsView(entry: RequestsEntry.dns),
        ),
      ],
    );
  }

  Widget _sensitiveControls(BuildContext context, List<Widget> sensitive) {
    final strings = context.appLocalizations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 10,
          children: [
            ColoredBox(
              color: context.colorScheme.onSurface,
              child: const SizedBox(width: 4, height: 22),
            ),
            Expanded(
              child: Text(
                strings.irisBoundary,
                style: AppTextStyle.headline.of(context),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            spacing: 8,
            children: [
              if (sensitive.isNotEmpty)
                GlyphIcon(
                  AppGlyphs.warning,
                  size: 16,
                  color: context.colorScheme.error,
                ),
              Expanded(
                child: Text(
                  sensitive.isEmpty
                      ? '${strings.allowLan} · ${strings.httpsDecryption} · ${strings.externalController}   —   ${strings.disabled}'
                      : '${strings.serviceStatus}  ·  ${sensitive.length}',
                  style: AppTextStyle.footnote
                      .of(context, emphasized: sensitive.isNotEmpty)
                      .copyWith(
                        color: sensitive.isEmpty
                            ? context.colorScheme.onSurfaceVariant
                            : context.colorScheme.error,
                      ),
                ),
              ),
            ],
          ),
        ),
        if (sensitive.isNotEmpty) generateGroup(sensitive),
        const IrisRulerDivider(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    final navigation = ref
        .watch(moreToolsSelectorStateProvider)
        .navigationItems;
    final config = ref.watch(
      patchClashConfigProvider.select(
        (state) => (
          lan: state.allowLan,
          controller: state.externalController == ExternalControllerStatus.open,
          dns: state.dnsOverrideKeys.length,
          tun: state.tunOverrideKeys.length,
          general: state.generalOverrideKeys.length,
          decrypt: state.mitm.enable,
          capture: state.mitm.capturesHttp,
        ),
      ),
    );

    final sensitive = [
      if (config.lan) lanSwitch(),
      if (config.controller) controllerSwitch(),
      if (config.decrypt) const MitmEnableItem(),
    ];
    final takeover = _domain('01', strings.irisTakeover, [
      if (system.isAndroid) const VPNItem(),
      if (system.isDesktop) ...const [SystemProxyItem(), TUNItem()],
      _NetworkItem(overrides: config.tun),
      if (system.isAndroid) const _AccessItem(),
      autoRunSwitch(),
      ListItem.open(
        leading: const GlyphIcon(AppGlyphs.wifi),
        title: Text(strings.onDemand),
        widget: const OnDemandView(),
      ),
      const TailscaleEntry(),
    ], footer: strings.autoRunDesc);
    final core = _domain('02', strings.irisCoreNetwork, [
      const _OutboundModeItem(),
      _DnsItem(overrides: config.dns),
      if (config.general > 0)
        ListItem.open(
          leading: const NeonIcon(AppGlyphs.warning),
          title: Text(
            '${strings.overrideEntries} · ${strings.general} (${config.general})',
          ),
          widget: const GeneralView(),
        )
      else
        const _GeneralItem(),
    ]);
    final profiles = _domain('03', strings.irisCurrentProfile, [
      for (final item in navigation)
        if (item.label != PageLabel.logs) _buildNavigationMenuItem(item),
    ]);
    final preferences = _domain(
      '05',
      strings.irisInterface,
      [
        const _ThemeItem(),
        const _LocaleItem(),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.clock),
          title: Text(strings.startupAndBackground),
          widget: const _SystemSettings(),
        ),
        if (system.isDesktop) const _HotkeyItem(),
        const _InfoItem(),
        const _DisclaimerItem(),
      ],
      footer: ref.watch(initProvider)
          ? '$appDisplayName · ${installedVersionLabel(globalState.packageInfo.version)}'
          : null,
    );
    return Scaffold(
      title: strings.settings,
      isLoading: ref.watch(loadingProvider(LoadingTag.mitm)),
      body: IrisConfigCanvas(
        key: toolsStoreKey,
        controller: _controller,
        children: [
          _sensitiveControls(context, sensitive),
          takeover,
          core,
          profiles,
          _diagnostics(navigation, config.capture),
          preferences,
        ],
      ),
    );
  }
}

class _SystemSettings extends StatelessWidget {
  const _SystemSettings();

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    return BaseScaffold(
      title: strings.startupAndBackground,
      body: IrisConfigCanvas(
        children: [
          generateGroup([...launchItems(), ...backgroundItems()]),
          if (system.isMacOS)
            generateSection(title: strings.system, items: trayItems()),
        ],
      ),
    );
  }
}

class _CaptureSettings extends ConsumerWidget {
  const _CaptureSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.appLocalizations;
    final mitm = ref.watch(
      patchClashConfigProvider.select((state) => state.mitm),
    );
    return Scaffold(
      title: strings.httpCapture,
      menuItems: mitm.enable
          ? httpCaptureMenuItems(ref, strings, mitm: mitm)
          : const [],
      body: IrisConfigCanvas(
        children: [
          const MitmSection(),
          if (mitm.capturesHttp)
            generateSection(
              items: [
                ListItem.open(
                  title: Text(strings.httpCapture),
                  widget: const RequestsView(openCapture: true),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LocaleItem extends ConsumerWidget {
  const _LocaleItem();

  String _getLocaleString(BuildContext context, Locale? locale) {
    if (locale == null) return context.appLocalizations.defaultText;
    return locale.label;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(
      appSettingProvider.select((state) => state.locale),
    );
    final currentLocale = getLocaleForString(locale);
    return ListItem<Locale?>.options(
      leading: const GlyphIcon(AppGlyphs.language),
      title: Text(context.appLocalizations.language),
      options: [null, ...AppLocalizations.supportedLocales],
      onChanged: (Locale? locale) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(locale: locale?.toString()));
      },
      textBuilder: (locale) => _getLocaleString(context, locale),
      value: currentLocale == null
          ? null
          : basicLocaleListResolution([
              currentLocale,
            ], AppLocalizations.supportedLocales),
    );
  }
}

class _ThemeItem extends StatelessWidget {
  const _ThemeItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const NeonIcon(AppGlyphs.paintbrush),
      title: Text(context.appLocalizations.theme),
      widget: const ThemeView(),
    );
  }
}

class _BackupItem extends StatelessWidget {
  const _BackupItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.backupRestore),
      title: Text(context.appLocalizations.backupAndRestore),
      widget: const BackupAndRestore(),
    );
  }
}

class _HotkeyItem extends StatelessWidget {
  const _HotkeyItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.keyboard),
      title: Text(context.appLocalizations.hotkeyManagement),
      widget: const HotKeyView(),
    );
  }
}

class _AccessItem extends ConsumerWidget {
  const _AccessItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.appLocalizations;
    final access = ref.watch(
      vpnSettingProvider.select((state) => state.accessControlProps),
    );
    final mode = access.mode == AccessControlMode.acceptSelected
        ? strings.whitelistMode
        : strings.blacklistMode;
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.appsList),
      title: Text(context.appLocalizations.accessControl),
      subtitle: Text(
        access.enable
            ? '$mode · ${access.currentList.length}'
            : strings.accessControlDisabledDesc,
      ),
      widget: const AccessView(),
    );
  }
}

class _GeneralItem extends StatelessWidget {
  const _GeneralItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const NeonIcon(AppGlyphs.settings),
      title: Text(context.appLocalizations.general),
      widget: const GeneralView(),
    );
  }
}

class _NetworkItem extends StatelessWidget {
  const _NetworkItem({required this.overrides});
  final int overrides;

  @override
  Widget build(BuildContext context) {
    final title = context.appLocalizations.network;
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.key),
      title: Text(title),
      subtitle: overrides == 0
          ? null
          : Text('${context.appLocalizations.overrideEntries} · $overrides'),
      widget: BaseScaffold(title: title, body: const NetworkListView()),
    );
  }
}

class _OutboundModeItem extends StatelessWidget {
  const _OutboundModeItem();

  @override
  Widget build(BuildContext context) {
    return ConfigOptionsItem<Mode>(
      leading: const NeonIcon(AppGlyphs.split),
      title: (l) => l.outboundMode,
      options: Mode.values,
      textBuilder: (mode) => mode.label,
      selector: patchClashConfigProvider.select((state) => state.mode),
      onChanged: changeOutboundMode,
    );
  }
}

class _DnsItem extends StatelessWidget {
  const _DnsItem({required this.overrides});
  final int overrides;

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.dns),
      title: const Text('DNS'),
      subtitle: overrides == 0
          ? null
          : Text('${context.appLocalizations.overrideEntries} · $overrides'),
      widget: const DnsView(),
    );
  }
}

class _DisclaimerItem extends StatelessWidget {
  const _DisclaimerItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.gavel),
      title: Text(context.appLocalizations.disclaimer),
      widget: const DisclaimerView(),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const NeonIcon(AppGlyphs.info),
      title: Text(context.appLocalizations.about),
      widget: const AboutView(),
    );
  }
}

class _DeveloperItem extends StatelessWidget {
  const _DeveloperItem();

  @override
  Widget build(BuildContext context) {
    return ListItem.open(
      leading: const NeonIcon(AppGlyphs.cpu),
      title: Text(context.appLocalizations.developerMode),
      widget: const DeveloperView(),
    );
  }
}
