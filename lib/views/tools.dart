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
import 'config/mitm_modules.dart';
import 'config/network.dart';
import 'config/on_demand.dart';
import 'config/tailscale.dart';
import 'connection/http_capture.dart';
import 'connection/requests.dart';
import 'dashboard/widgets/memory_info.dart';
import 'dashboard/widgets/outbound_mode.dart';
import 'dashboard/widgets/service_status_sheet.dart';
import 'developer.dart';
import 'disclaimer.dart';
import 'theme.dart';

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolViewState();
}

class _ToolViewState extends ConsumerState<ToolsView> {
  late final ScrollController _controller;
  String _query = '';
  final _boundary = FocusNode();
  bool _warned = false;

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
    _boundary.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final tasks = _tasks(context, ref);
    final loading = ref.watch(loadingProvider(LoadingTag.mitm));
    final flags = ref.watch(
      patchClashConfigProvider.select(
        (v) => (
          v.allowLan,
          v.externalController == ExternalControllerStatus.open,
          v.mitm.enable,
        ),
      ),
    );
    final active = [
      if (flags.$1) lanSwitch(),
      if (flags.$2) controllerSwitch(),
      if (flags.$3) const MitmEnableItem(),
    ];
    final known = ref.watch(initProvider) && !loading;
    if (known) {
      if (_warned && active.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_warned && _boundary.context != null) {
            _boundary.requestFocus();
          }
        });
      }
      _warned = active.isNotEmpty;
    }
    final quick = <_Entry>[
      if (system.isAndroid) ('VPN', const VPNItem()),
      if (system.isDesktop) ...[
        (l.systemProxy, const SystemProxyItem()),
        (l.tun, const TUNItem()),
      ],
      (l.outboundMode, const _OutboundModeItem()),
    ];
    return Scaffold(
      title: l.settings,
      isLoading: loading,
      searchInBar: true,
      searchState: AppBarSearchState(
        onSearch: (text) {
          final query = text.trim().toLowerCase();
          if (_query == query) return;
          if (_controller.hasClients) _controller.jumpTo(0);
          setState(() => _query = query);
        },
      ),
      body: IrisConfigCanvas(
        key: toolsStoreKey,
        controller: _controller,
        children: [
          if (active.isNotEmpty)
            generateSection(
              title: l.securityTitle,
              items: [
                for (final control in active)
                  Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: GlyphIcon(
                          AppGlyphs.warning,
                          size: 18,
                          color: context.colorScheme.error,
                        ),
                      ),
                      Expanded(child: control),
                    ],
                  ),
              ],
            )
          else if (!known)
            ListItem(title: Text(l.securityTitle), subtitle: Text(l.loading))
          else if (_query.isEmpty)
            Focus(
              focusNode: _boundary,
              child: generateGroup([
                ListItem.open(
                  title: Text('${l.securityTitle} · ${l.securityOff}'),
                  widget: const _SecurityPage(),
                ),
              ]),
            ),
          if (_query.isNotEmpty)
            ..._results(tasks, quick, flags)
          else ...[
            generateSection(
              title: l.taskFrequent,
              items: [for (final entry in quick) entry.$2],
            ),
            const SizedBox(height: 12),
            generateGroup([for (final task in tasks) _directory(task)]),
          ],
        ],
      ),
    );
  }

  Widget _directory(_Task task) => ListItem.open(
    minTileHeight: 56,
    title: Text(task.title),
    subtitle: Text(
      task.summary,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    widget: _TaskPage(task.id),
  );

  List<Widget> _results(
    List<_Task> tasks,
    List<_Entry> quick,
    (bool, bool, bool) flags,
  ) {
    final l = context.appLocalizations;
    final results = <Widget>[];
    bool matches(String title) => title.toLowerCase().contains(_query);
    for (final task in tasks) {
      if (matches(task.title)) {
        results.add(
          generateSection(title: l.settings, items: [_directory(task)]),
        );
      }
    }
    for (final (path, entries) in [
      (l.taskFrequent, quick),
      (
        l.securityTitle,
        <_Entry>[
          if (!flags.$1) (l.allowLan, lanSwitch()),
          if (!flags.$2) (l.externalController, controllerSwitch()),
          if (!flags.$3) (l.httpsDecryption, const MitmEnableItem()),
        ],
      ),
      (
        '${l.taskPrivacy} › ${l.httpCapture}',
        <_Entry>[
          (l.mitmModules, const MitmModulesItem()),
          (
            l.options,
            ListItem.open(
              title: Text(l.options),
              widget: const MitmOptionsView(),
            ),
          ),
        ],
      ),
      for (final task in tasks) (task.title, task.entries),
    ]) {
      final found = [
        for (final (label, row) in entries)
          if (matches(label)) row,
      ];
      if (found.isNotEmpty) {
        results.add(
          generateSection(title: '${l.settings} › $path', items: found),
        );
      }
    }
    if (results.isEmpty) results.add(Center(child: Text(l.noSearchResults)));
    return results;
  }
}

class _SecurityPage extends StatelessWidget {
  const _SecurityPage();
  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Scaffold(
      title: l.securityTitle,
      body: IrisConfigCanvas(
        children: [
          generateSection(items: [lanSwitch()], footer: l.lanNote),
          generateSection(
            items: [controllerSwitch()],
            footer: l.externalControllerDesc,
          ),
          generateSection(
            items: const [MitmEnableItem()],
            footer: l.mitmEnableTip,
          ),
        ],
      ),
    );
  }
}

typedef _Entry = (String, Widget);

enum _TaskId { profiles, network, core, privacy, logs, appearance }

typedef _Task = ({
  _TaskId id,
  String title,
  String summary,
  List<_Entry> entries,
});

class _TaskPage extends ConsumerWidget {
  const _TaskPage(this.id);
  final _TaskId id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = _tasks(context, ref).firstWhere((t) => t.id == id);
    final rows = [for (final entry in task.entries) entry.$2];
    return Scaffold(
      title: task.title,
      isLoading: ref.watch(loadingProvider(LoadingTag.mitm)),
      body: IrisConfigCanvas(
        children: [
          if (rows.isEmpty)
            Text(task.summary)
          else if (id == _TaskId.network) ...[
            generateSection(
              items: rows.sublist(0, rows.length - 2),
              footer: context.appLocalizations.autoRunDesc,
            ),
            generateSection(items: rows.sublist(rows.length - 2)),
          ] else
            generateGroup(rows),
          if (id == _TaskId.appearance && ref.watch(initProvider))
            ListFooter(
              text:
                  '$appDisplayName · ${installedVersionLabel(globalState.packageInfo.version)}',
              last: true,
            ),
        ],
      ),
    );
  }
}

List<_Task> _tasks(BuildContext context, WidgetRef ref) {
  final l = context.appLocalizations;
  final navigation = ref.watch(moreToolsSelectorStateProvider).navigationItems;
  final config = ref.watch(
    patchClashConfigProvider.select(
      (v) => (
        tun: v.tunOverrideKeys.length,
        dns: v.dnsOverrideKeys.length,
        general: v.generalOverrideKeys.length,
        capture: v.mitm.capturesHttp,
      ),
    ),
  );
  final profile = ref.watch(currentProfileProvider.select((v) => v?.realLabel));
  final access =
      system.isAndroid &&
      ref.watch(vpnSettingProvider.select((v) => v.accessControlProps.enable));
  final capture = config.capture ? l.httpCaptureMemoryOnly : l.httpCaptureOff;
  return [
    (
      id: _TaskId.profiles,
      title: l.taskProfiles,
      summary: profile ?? l.nullProfileDesc,
      entries: <_Entry>[
        for (final item in navigation)
          if (item.label != PageLabel.logs)
            (item.label.label, _navigationItem(context, ref, item)),
      ],
    ),
    (
      id: _TaskId.network,
      title: l.taskNetwork,
      summary: system.isAndroid
          ? '${l.accessControl} · ${access ? l.enabled : l.disabled}'
          : '${l.overrideEntries} · ${config.tun}',
      entries: <_Entry>[
        (l.network, _NetworkItem(overrides: config.tun)),
        if (system.isAndroid) (l.accessControl, const _AccessItem()),
        (l.autoRun, autoRunSwitch()),
        (
          l.onDemand,
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.wifi),
            title: Text(l.onDemand),
            widget: const OnDemandView(),
          ),
        ),
        (l.tailscale, const TailscaleEntry()),
      ],
    ),
    (
      id: _TaskId.core,
      title: l.taskCore,
      summary: 'DNS ${config.dns} · ${l.general} ${config.general}',
      entries: <_Entry>[
        ('DNS', _DnsItem(overrides: config.dns)),
        (
          l.general,
          config.general == 0
              ? const _GeneralItem()
              : ListItem.open(
                  leading: const NeonIcon(AppGlyphs.warning),
                  title: Text(
                    '${l.overrideEntries} · ${l.general} (${config.general})',
                  ),
                  widget: const GeneralView(),
                ),
        ),
      ],
    ),
    (
      id: _TaskId.privacy,
      title: l.taskPrivacy,
      summary: capture,
      entries: <_Entry>[
        (
          l.httpCapture,
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.eye),
            title: Text(l.httpCapture),
            subtitle: Text(capture),
            widget: const _CaptureSettings(),
          ),
        ),
        (l.backupAndRestore, const _BackupItem()),
      ],
    ),
    ..._diagnosticsAndAppearance(context, ref, navigation),
  ];
}

List<_Task> _diagnosticsAndAppearance(
  BuildContext context,
  WidgetRef ref,
  List<NavigationItem> navigation,
) {
  final l = context.appLocalizations;
  final app = ref.watch(
    appSettingProvider.select(
      (v) => (logs: v.openLogs, developer: v.developerMode),
    ),
  );
  final theme = switch (ref.watch(
    themeSettingProvider.select((v) => v.themeMode),
  )) {
    ThemeMode.system => l.auto,
    ThemeMode.light => l.light,
    ThemeMode.dark => l.dark,
  };
  return [
    (
      id: _TaskId.logs,
      title: l.taskLogs,
      summary: '${l.logcat} · ${app.logs ? l.enabled : l.disabled}',
      entries: <_Entry>[
        (l.logcat, logCaptureSwitch()),
        for (final item in navigation)
          if (item.label == PageLabel.logs)
            (item.label.label, _navigationItem(context, ref, item)),
        (
          l.serviceStatus,
          ListItem(
            leading: const NeonIcon(AppGlyphs.signal),
            title: Text(l.serviceStatus),
            onTap: () => showServiceStatusSheet(context),
          ),
        ),
        (
          l.memoryInfo,
          ListItem(
            leading: const GlyphIcon(AppGlyphs.memory),
            title: Text(l.memoryInfo),
            onTap: () => showNestedSheet<void>(
              context,
              builder: (_) =>
                  MemoryDetailSheet(coreInProcess: system.isAndroid),
            ),
          ),
        ),
        (
          l.dnsQueries,
          ListItem.open(
            leading: const NeonIcon(AppGlyphs.connections),
            title: Text(l.dnsQueries),
            widget: const RequestsView(entry: RequestsEntry.dns),
          ),
        ),
        if (app.developer) (l.developerMode, const _DeveloperItem()),
      ],
    ),
    (
      id: _TaskId.appearance,
      title: l.taskAppearance,
      summary: '${Localizations.localeOf(context).toLanguageTag()} · $theme',
      entries: <_Entry>[
        (l.theme, const _ThemeItem()),
        (l.language, const _LocaleItem()),
        (
          l.startupAndBackground,
          ListItem.open(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(l.startupAndBackground),
            widget: const _SystemSettings(),
          ),
        ),
        if (system.isDesktop) (l.hotkeyManagement, const _HotkeyItem()),
        (l.about, const _InfoItem()),
        (l.disclaimer, const _DisclaimerItem()),
      ],
    ),
  ];
}

Widget _navigationItem(
  BuildContext context,
  WidgetRef ref,
  NavigationItem navigationItem,
) {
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
