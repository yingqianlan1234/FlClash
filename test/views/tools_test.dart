import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/config/dns.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/views/config/iris_config_canvas.dart';
import 'package:fl_clash/views/config/mitm.dart';
import 'package:fl_clash/views/config/network.dart';
import 'package:fl_clash/views/config/tailscale.dart';
import 'package:fl_clash/views/navigation.dart';
import 'package:fl_clash/views/theme.dart';
import 'package:fl_clash/views/views.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/glyph_finders.dart';
import '../helpers/mitm_fakes.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

Future<void> _openTask(WidgetTester tester, String name) async {
  final row = find.text(name);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'ToolsView does not invoke navigation item builders until an item is opened',
    (tester) async {
      var builds = 0;
      final item = NavigationItem(
        glyph: AppGlyphs.logs,
        label: PageLabel.logs,
        modes: const [NavigationItemMode.more],
        builder: (_) {
          builds++;
          return const Text('lazy-tool-target');
        },
      );
      final container = ProviderContainer(
        overrides: [
          noMitmCertificate,
          moreToolsSelectorStateProvider.overrideWithValue(
            MoreToolsSelectorState(navigationItems: [item]),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      container.read(viewSizeProvider.notifier).value = const Size(420, 840);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: ToolsView()),
        ),
      );
      await tester.pump();

      expect(builds, 0);

      await _openTask(tester, 'Logs and diagnostics');
      await tester.scrollUntilVisible(
        find.text('Logs'),
        280,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logs'));
      await tester.pumpAndSettle();

      expect(builds, 1);
      expect(find.text('lazy-tool-target'), findsOneWidget);
    },
  );

  testWidgets(
    'task pages retain the legacy entries and isolate startup preferences',
    (tester) async {
      const size = Size(420, 2400);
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
      expect(find.byType(IrisConfigCanvas), findsOneWidget);
      expect(find.textContaining('Security boundary'), findsOneWidget);
      final l = currentAppLocalizations;
      for (final name in [
        l.taskNetwork,
        l.taskCore,
        l.taskProfiles,
        l.taskPrivacy,
        l.taskLogs,
        l.taskAppearance,
      ]) {
        expect(find.text(name).hitTestable(), findsOneWidget);
      }
      expect(find.text(l.dnsQueries), findsNothing);
      await tester.tap(find.byGlyph(AppGlyphs.search).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'DNS queries');
      await tester.pumpAndSettle();
      final result = find.descendant(
        of: find.byType(IrisConfigCanvas),
        matching: find.text(l.dnsQueries),
      );
      expect(result.hitTestable(), findsOneWidget);
      expect(find.text(l.taskNetwork), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _openTask(tester, l.taskLogs);
      for (final name in [
        l.logcat,
        l.serviceStatus,
        l.developerMode,
        l.memoryInfo,
        l.dnsQueries,
      ]) {
        expect(find.text(name).hitTestable(), findsOneWidget);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _openTask(tester, l.taskAppearance);
      await tester.tap(find.text('Startup and background'));
      await tester.pumpAndSettle();
      expect(find.text('Auto run'), findsNothing);
      expect(find.text('On demand'), findsNothing);
      final before = container.read(appSettingProvider);
      await tester.tap(find.text('Minimize on exit'));
      await tester.pumpAndSettle();
      expect(
        container.read(appSettingProvider),
        before.copyWith(minimizeOnExit: !before.minimizeOnExit),
      );
    },
  );

  testWidgets(
    'security summary follows active switches and returns after last close',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          noMitmCertificate,
          profilesProvider.overrideWith(TestProfiles.new),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      final config = container.read(patchClashConfigProvider.notifier);
      config.update(
        (v) => v.copyWith(
          allowLan: false,
          externalController: ExternalControllerStatus.close,
        ),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: ToolsView()),
        ),
      );
      await tester.pumpAndSettle();
      final l = currentAppLocalizations;
      expect(find.textContaining(l.securityOff), findsNothing);
      container.read(initProvider.notifier).value = true;
      await tester.pumpAndSettle();
      expect(find.textContaining(l.securityOff), findsOneWidget);
      config.update(
        (v) => v.copyWith(
          allowLan: true,
          externalController: ExternalControllerStatus.open,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.allowLan), findsOneWidget);
      expect(find.text(l.externalController), findsOneWidget);
      await tester.tap(find.text(l.allowLan));
      await tester.pumpAndSettle();
      expect(find.text(l.allowLan), findsNothing);
      expect(find.text(l.externalController), findsOneWidget);
      await tester.tap(find.text(l.externalController));
      await tester.pumpAndSettle();
      expect(find.textContaining(l.securityOff), findsOneWidget);
    },
  );

  final toolDestinations = <String, Type>{
    'Network': NetworkListView,
    'Tailscale': TailscaleView,
    'Theme': ThemeView,
    'Backup and restore': BackupAndRestore,
    'General': GeneralView,
    'DNS': DnsView,
    'Options': MitmOptionsView,
  };

  for (final entry in toolDestinations.entries) {
    testWidgets('tools opens ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          noMitmCertificate,
          profilesProvider.overrideWith(TestProfiles.new),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container
          .read(viewSizeProvider.notifier)
          .update((_) => const Size(1400, 1000));

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: ToolsView()),
        ),
      );
      await tester.pump();

      final l = currentAppLocalizations;
      await _openTask(tester, switch (entry.key) {
        'Network' || 'Tailscale' => l.taskNetwork,
        'Theme' => l.taskAppearance,
        'DNS' || 'General' => l.taskCore,
        _ => l.taskPrivacy,
      });
      if (entry.value == MitmOptionsView) {
        final capture = find.text('HTTP capture');
        await tester.scrollUntilVisible(
          capture,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(capture);
        await tester.pump();
        await tester.tap(capture);
        await tester.pumpAndSettle();
        expect(find.byType(MitmSection), findsOneWidget);
      }
      final target = find.text(entry.key);
      for (var i = 0; i < 10 && target.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
        await tester.pump();
      }
      expect(target, findsOneWidget);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await tester.pumpAndSettle();

      expect(find.byType(entry.value), findsOneWidget);
      expect(tester.takeException(), null);
    });
  }

  testWidgets('tools opens the logs without rebuilding for each log', (
    tester,
  ) async {
    const window = Size(390, 844);
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer(
      overrides: [
        noMitmCertificate,
        profilesProvider.overrideWith(TestProfiles.new),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    navigationPort = navigation;
    addTearDown(() => navigationPort = null);
    container.read(viewSizeProvider.notifier).update((_) => window);
    container
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(openLogs: true));
    final logs = container.read(logsProvider.notifier);
    for (var i = 0; i < 3; i++) {
      logs.add(Log(payload: 'log $i', dateTime: '2024-01-01 12:00:0$i'));
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: ToolsView()),
      ),
    );
    await tester.pump();

    var rebuilt = 0;
    debugOnRebuildDirtyWidget = (element, _) {
      if (element.findAncestorWidgetOfExactType<ToolsView>() != null) {
        rebuilt++;
      }
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    logs.add(const Log(payload: 'log 3', dateTime: '2024-01-01 12:00:03'));
    await tester.pump();
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, 0);

    await _openTask(tester, 'Logs and diagnostics');
    await tester.scrollUntilVisible(
      find.text('Logs'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logs'));
    await tester.pumpAndSettle();

    expect(find.byType(LogsView), findsOneWidget);
    expect(tester.takeException(), null);
  });
}
