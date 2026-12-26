import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/views/backup_and_restore.dart';
import 'package:fl_clash/views/config/dns.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/views/config/iris_config_canvas.dart';
import 'package:fl_clash/views/config/mitm.dart';
import 'package:fl_clash/views/config/mitm_modules.dart';
import 'package:fl_clash/views/config/network.dart';
import 'package:fl_clash/views/config/ntp.dart';
import 'package:fl_clash/views/config/on_demand.dart';
import 'package:fl_clash/views/config/sniffer.dart';
import 'package:fl_clash/views/config/tailscale.dart';
import 'package:fl_clash/views/config/tun.dart';
import 'package:fl_clash/views/config/user_agents.dart';
import 'package:fl_clash/views/developer.dart';
import 'package:fl_clash/views/navigation.dart';
import 'package:fl_clash/views/profiles/custom/custom_proxies.dart';
import 'package:fl_clash/views/profiles/custom/custom_proxy_edit.dart';
import 'package:fl_clash/views/profiles/custom/group_options.dart';
import 'package:fl_clash/views/profiles/profiles.dart';
import 'package:fl_clash/views/profiles/resources.dart';
import 'package:fl_clash/views/resources.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/mitm_fakes.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

void main() {
  final rows = File('SETTINGS_INVENTORY.md')
      .readAsLinesSync()
      .where((line) => RegExp(r'^\| \d+ \|').hasMatch(line))
      .map((line) => line.split('|').map((cell) => cell.trim()).toList())
      .toList();

  test('every inventoried entry has a domain, activation path and phase', () {
    expect(rows, hasLength(710));
    for (final (index, row) in rows.indexed) {
      expect(int.parse(row[1]), index + 1);
      expect(row[2], isIn(['01', '02', '03', '04', '05']));
      expect(
        row[8],
        row[7] == '已迁'
            ? isIn([
                '常用',
                '网络与应用',
                'DNS 与核心',
                '配置与资源',
                '日志与诊断',
                '隐私与备份',
                '外观与系统',
              ])
            : equals(row[7]),
      );
      expect(row[3], isNotEmpty);
      expect(row[4], isNotEmpty);
      expect(row[5], isIn(['A', 'U', 'R', 'F', 'A*', 'A/R', 'U/R', '移除']));
      expect(row[6], row[2] == '05' ? '三' : '四');
      expect(row[7], isIn(['已迁', '已移除', '保留旧入口']));
      if (row[2] == '02') {
        expect(row[7], '已迁');
      }
      if (row[2] == '01') {
        expect(row[7], row[3] == '桌面托盘' ? '保留旧入口' : '已迁');
      }
      if (row[2] == '04') {
        expect(
          row[7],
          row[3] == '请求 / 用量 / 概览' || row[3] == '请求 → 筛选' ? '保留旧入口' : '已迁',
        );
      }
      if (row[2] == '03') {
        expect(
          row[7],
          const {'概览 / 节点 → 显示与编辑', '节点 / 桌面托盘', '概览 → 布局编辑'}.contains(row[3])
              ? '保留旧入口'
              : '已迁',
        );
      }
    }
  });

  test(
    'legacy editors expose the inventoried fields on supported platforms',
    () {
      expect(
        const DnsView().spec.values,
        unorderedEquals(DnsOverrideKey.normalProfileKeys),
      );
      expect(
        DnsView.profile(1).spec.values,
        unorderedEquals(DnsOverrideKey.values),
      );
      expect(NtpView(1).spec.values, unorderedEquals(NtpOverrideKey.values));
      expect(
        SnifferView(1).spec.values,
        unorderedEquals(SnifferOverrideKey.values),
      );
      expect(
        TunView(1, isLinux: true, isWindows: false).spec.values,
        unorderedEquals(TunOverrideKey.values),
      );
      expect(
        appTunOverrideSpec(isLinux: true, isWindows: false).values,
        unorderedEquals(TunOverrideKey.values),
      );
    },
  );

  test('the retired palette has no editor or selector left', () {
    for (final path in [
      'lib/views/theme_color.dart',
      'lib/widgets/palette.dart',
    ]) {
      expect(File(path).existsSync(), isFalse);
    }
    for (final path in [
      'lib/views/theme.dart',
      'lib/views/theme_summary.dart',
      'lib/views/theme_text_scale.dart',
      'lib/widgets/widgets.dart',
      'lib/models/state.dart',
      'lib/models/config.dart',
      'lib/providers/state/theme.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        isNot(
          matches(
            RegExp(
              r'\b(theme_color|palette|ThemePrimaryColorItem|ThemeColorsSelectorState|primaryColors?|colorStyle|schemeVariant)\b',
            ),
          ),
        ),
        reason: path,
      );
    }
  });

  test('all override paths, protocol options and shortcuts have entries', () {
    void covers(String path, Iterable<String> fields) {
      final listed = rows.where((row) => row[3] == path).map((row) => row[4]);
      expect(
        listed,
        containsAll(fields.map((field) => '`$field`')),
        reason: path,
      );
    }

    final dns = DnsOverrideKey.values.map((key) => key.path);
    covers(
      '网络接管 → DNS',
      DnsOverrideKey.normalProfileKeys.map((key) => key.path),
    );
    covers('订阅 → 自定义 → Dns', dns);
    final tun = TunOverrideKey.values.map((key) => key.path);
    covers('网络接管 → 网络 → 桌面TUN覆盖', tun);
    covers('订阅 → 自定义 → 更多 → Tun', tun);
    covers('订阅 → 自定义 → 更多 → Ntp', NtpOverrideKey.values.map((key) => key.path));
    covers(
      '订阅 → 自定义 → 更多 → Sniffer',
      SnifferOverrideKey.values.map((key) => key.path),
    );
    covers(
      '网络接管 → 通用 → 核心覆盖',
      GeneralOverrideKey.values.map((key) => key.path),
    );
    covers('订阅 → 自定义 → 组', ProxyGroupOption.values.map((item) => item.name));
    covers('配置资源 → 本地节点 → 按协议', ProxyField.values.map((key) => key.name));
    covers(
      '诊断 → HTTP捕获 → MITM模块 → 规则',
      MitmList.values.map((item) => item.key),
    );
    covers('应用 → 更多 → 热键', HotAction.values.map((key) => key.name));
  });

  testWidgets('domain 02 core and network entries are reachable in the shell', (
    tester,
  ) async {
    const size = Size(1200, 2600);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        noMitmCertificate,
        profilesProvider.overrideWith(TestProfiles.new),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    globalState.appEnv = 'dev';
    container.read(viewSizeProvider.notifier).value = size;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: ToolsView()),
      ),
    );
    await tester.pumpAndSettle();

    final l = currentAppLocalizations;
    expect(find.text(l.outboundMode), findsOneWidget);
    await tester.tap(find.text(l.taskCore));
    await tester.pumpAndSettle();
    expect(find.text('DNS'), findsOneWidget);
    expect(find.text(l.general), findsOneWidget);

    await tester.tap(find.text('DNS'));
    await tester.pumpAndSettle();
    expect(find.byType(DnsView), findsOneWidget);
    expect(find.byType(IrisDotCanvas), findsWidgets);
    container
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(dnsOverrideKeys: {DnsOverrideKey.ipv6}));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(DnsView),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text(l.general));
    await tester.pumpAndSettle();
    expect(find.byType(GeneralView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(GeneralView),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );
    for (final label in [
      l.userAgent,
      l.checkCertificate,
      l.port,
      l.allowLan,
      l.externalController,
      l.authentication,
      l.delayTestTimeout,
      l.trafficUsage,
      l.alwaysFindProcess,
      l.autoCloseConnections,
      l.onlyStatisticsProxy,
      'Hosts',
      l.appendSystemDns,
      if (system.isDesktop) ...[
        l.interfaceNameMode,
        l.disableKeepAlive,
        l.keepAliveIdle,
        l.keepAliveIntervalDesc,
      ],
      if (system.isLinux) l.routingMark,
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    await tester.tap(find.text(l.userAgent));
    await tester.pumpAndSettle();
    expect(find.byType(UserAgentsView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(UserAgentsView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );
  });

  testWidgets('domain 01 takeover entries are reachable in the shell', (
    tester,
  ) async {
    const size = Size(1200, 2600);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        noMitmCertificate,
        profilesProvider.overrideWith(TestProfiles.new),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    globalState.appEnv = 'dev';
    container.read(viewSizeProvider.notifier).value = size;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: ToolsView()),
      ),
    );
    await tester.pumpAndSettle();

    final l = currentAppLocalizations;
    for (final label in [
      if (system.isDesktop) ...[l.systemProxy, l.tun],
      if (system.isAndroid) 'VPN',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text(l.taskNetwork));
    await tester.pumpAndSettle();
    for (final label in [
      l.network,
      l.autoRun,
      l.onDemand,
      l.tailscale,
      if (system.isAndroid) l.accessControl,
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    await tester.tap(find.text(l.network));
    await tester.pumpAndSettle();
    expect(find.byType(NetworkListView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(NetworkListView),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text(l.onDemand));
    await tester.pumpAndSettle();
    expect(find.byType(OnDemandView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(OnDemandView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text(l.tailscale));
    await tester.pumpAndSettle();
    expect(find.byType(TailscaleView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TailscaleView),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(includeNavigatorKey: false, child: AccessView()),
      ),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(AccessView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );
  });

  testWidgets('domain 04 data and privacy entries are reachable in the shell', (
    tester,
  ) async {
    const size = Size(1200, 2800);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        noMitmCertificate,
        profilesProvider.overrideWith(TestProfiles.new),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    globalState.appEnv = 'dev';
    container.read(viewSizeProvider.notifier).value = size;
    container
        .read(appSettingProvider.notifier)
        .update((s) => s.copyWith(developerMode: true));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: ToolsView()),
      ),
    );
    await tester.pumpAndSettle();

    final l = currentAppLocalizations;
    await tester.tap(find.text(l.taskPrivacy));
    await tester.pumpAndSettle();
    for (final label in [l.backupAndRestore, l.httpCapture]) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    await tester.tap(find.text(l.backupAndRestore));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BackupAndRestore),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text(l.httpCapture));
    await tester.pumpAndSettle();
    expect(find.byType(MitmSection), findsOneWidget);
    expect(find.byType(IrisConfigCanvas), findsWidgets);
    await tester.tap(find.text(l.options));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(MitmOptionsView),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.mitmModules));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.descendant(
        of: find.byType(MitmModulesView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.taskLogs));
    await tester.pumpAndSettle();
    expect(find.text(l.logcat), findsOneWidget);
    expect(find.text(l.serviceStatus), findsOneWidget);
    await tester.tap(find.text(l.developerMode));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(DeveloperView),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );
  });

  testWidgets('domain 03 current profile entries are reachable in the shell', (
    tester,
  ) async {
    const size = Size(1200, 2800);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        noMitmCertificate,
        profilesProvider.overrideWith(TestProfiles.new),
        navigationItemsStateProvider.overrideWithValue(
          NavigationItemsState(value: navigation.getItems()),
        ),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = size;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: ToolsView()),
      ),
    );
    await tester.pumpAndSettle();

    final l = currentAppLocalizations;
    await tester.tap(find.text(l.taskProfiles));
    await tester.pumpAndSettle();
    expect(find.text(l.profiles), findsWidgets);
    expect(find.text(l.resources), findsWidgets);

    await tester.tap(find.text(l.profiles).first);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ProfilesView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          includeNavigatorKey: false,
          child: ProfileResourcesView(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(ProfileResourcesView),
        matching: find.byType(IrisConfigCanvas),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          includeNavigatorKey: false,
          child: ResourcesView(),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(ResourcesView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          includeNavigatorKey: false,
          child: CustomProxiesView(),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(CustomProxiesView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ProviderScope(
          overrides: [
            customProxyProvider.overrideWithBuild(
              (_, _) => const CustomProxy(
                id: -1,
                definition: {'name': '', 'type': 'ss'},
              ),
            ),
          ],
          child: const TestApp(
            includeNavigatorKey: false,
            child: EditCustomProxyView(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(EditCustomProxyView),
        matching: find.byType(IrisDotCanvas),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
