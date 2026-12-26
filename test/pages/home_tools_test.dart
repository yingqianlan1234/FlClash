import 'dart:async';

import 'package:fl_clash/common/app_ports.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/pages/home.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/navigation.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:fl_clash/widgets/iris_bottom_bar.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/glyph_finders.dart';
import '../helpers/mitm_fakes.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

Finder _glyph(Glyph glyph) => find.byGlyph(glyph);

class _BackObserver extends NavigatorObserver {
  final pops = <Type>[];

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pops.add(route.runtimeType);
    super.didPop(route, previousRoute);
  }
}

class _BackSystem extends SystemAction {
  int calls = 0;

  @override
  Future<void> handleClose([bool exit = true]) async {
    calls++;
  }
}

void main() {
  setUp(() {
    navigationPort = navigation;
    addTearDown(() => navigationPort = null);
  });

  testWidgets('home delegates once to the child, including an editor veto', (
    tester,
  ) async {
    final root = GlobalKey<NavigatorState>();
    final child = GlobalKey<NavigatorState>();
    final rootLog = _BackObserver();
    final childLog = _BackObserver();
    final system = _BackSystem();
    final container = ProviderContainer(
      overrides: [
        shownPageLabelProvider.overrideWith((_) => PageLabel.tools),
        systemActionProvider.overrideWith(() => system),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    PageRoute<void> page(Widget body) =>
        PageRouteBuilder<void>(pageBuilder: (_, _, _) => body);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          child: Navigator(
            key: root,
            observers: [rootLog],
            onGenerateRoute: (_) => page(
              HomeBackScopeContainer(
                child: Navigator(
                  key: child,
                  observers: [childLog],
                  onGenerateRoute: (_) => page(
                    const KeyedSubtree(
                      key: GlobalObjectKey(PageLabel.tools),
                      child: Text('directory'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final allow = ValueNotifier(false);
    addTearDown(allow.dispose);
    var vetoes = 0;
    unawaited(
      child.currentState!.push<void>(
        page(
          ValueListenableBuilder<bool>(
            valueListenable: allow,
            builder: (_, value, _) => PopScope<void>(
              canPop: value,
              onPopInvokedWithResult: (popped, _) {
                if (!popped) vetoes++;
              },
              child: const Text('editor'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> back() async {
      expect(await root.currentState!.maybePop(), isTrue);
      await tester.pumpAndSettle();
      expect(rootLog.pops, isEmpty);
      expect(system.calls, 0);
    }

    await back();
    expect(vetoes, 1);
    expect(childLog.pops, isEmpty);
    allow.value = true;
    await tester.pump();
    await back();
    expect(childLog.pops, hasLength(1));
    expect(find.text('directory'), findsOneWidget);
    expect(
      ModalRoute.of(tester.element(find.text('directory')))!.isCurrent,
      isTrue,
    );
  });

  testWidgets(
    'list content stays valid while resizing through the breakpoint',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          noMitmCertificate,
          navigationItemsStateProvider.overrideWithValue(
            NavigationItemsState(
              value: [
                NavigationItem(
                  glyph: AppGlyphs.dashboard,
                  label: PageLabel.dashboard,
                  builder: (_) => const ToolsView(),
                ),
                NavigationItem(
                  glyph: AppGlyphs.tools,
                  label: PageLabel.tools,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(1200, 800);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(includeNavigatorKey: false, child: HomePage()),
        ),
      );
      await tester.pump();

      for (var width = 1180.0; width >= 380; width -= 20) {
        tester.view.physicalSize = Size(width, 800);
        container.read(viewSizeProvider.notifier).value = Size(width, 800);
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: 'width: $width');
      }
    },
  );

  testWidgets(
    'tools page survives widening past the breakpoint with more items',
    (tester) async {
      tester.view.physicalSize = const Size(500, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(
        overrides: [
          noMitmCertificate,
          navigationItemsStateProvider.overrideWithValue(
            NavigationItemsState(
              value: [
                NavigationItem(
                  glyph: AppGlyphs.dashboard,
                  label: PageLabel.dashboard,
                  builder: (_) => const SizedBox.shrink(),
                ),
                NavigationItem(
                  glyph: AppGlyphs.proxies,
                  label: PageLabel.logs,
                  modes: const [
                    NavigationItemMode.desktop,
                    NavigationItemMode.more,
                  ],
                  builder: (_) => const SizedBox.shrink(),
                ),
                NavigationItem(
                  glyph: AppGlyphs.connections,
                  label: PageLabel.requests,
                  modes: const [
                    NavigationItemMode.desktop,
                    NavigationItemMode.more,
                  ],
                  builder: (_) => const SizedBox.shrink(),
                ),
                NavigationItem(
                  glyph: AppGlyphs.tools,
                  label: PageLabel.tools,
                  builder: (_) => const ToolsView(),
                ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(500, 800);
      container.read(currentPageLabelProvider.notifier).toPage(PageLabel.tools);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(includeNavigatorKey: false, child: HomePage()),
        ),
      );
      await tester.pump();
      expect(find.byType(ToolsView), findsOneWidget);
      expect(find.byType(IrisBottomBar), findsOneWidget);

      for (var width = 520.0; width <= 1200; width += 20) {
        tester.view.physicalSize = Size(width, 800);
        container.read(viewSizeProvider.notifier).value = Size(width, 800);
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: 'width: $width');
      }
      await tester.pump(const Duration(milliseconds: 301));
      expect(tester.takeException(), isNull);
      expect(find.byType(ToolsView), findsOneWidget);
      expect(find.byType(IrisTopNavBar), findsOneWidget);
      expect(container.read(currentPageLabelProvider), PageLabel.tools);

      for (var width = 1180.0; width >= 500; width -= 20) {
        tester.view.physicalSize = Size(width, 800);
        container.read(viewSizeProvider.notifier).value = Size(width, 800);
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull, reason: 'width: $width');
      }
      await tester.pump(const Duration(milliseconds: 301));
      expect(tester.takeException(), isNull);
      expect(find.byType(ToolsView), findsOneWidget);
      expect(container.read(currentPageLabelProvider), PageLabel.tools);
    },
  );

  testWidgets(
    'desktop navigation keeps the tools route when logs are enabled',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer(overrides: [noMitmCertificate]);
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(1400, 1000);
      container.read(currentPageLabelProvider.notifier).toPage(PageLabel.tools);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(includeNavigatorKey: false, child: HomePage()),
        ),
      );
      await tester.pump();

      final diagnostics = find.text('Logs and diagnostics');
      await tester.ensureVisible(diagnostics);
      await tester.pumpAndSettle();
      await tester.tap(diagnostics);
      await tester.pumpAndSettle();
      final logItem = find.text('Logcat');
      await tester.ensureVisible(logItem);
      await tester.pump();
      await tester.tap(logItem);
      await tester.pumpAndSettle();

      expect(container.read(appSettingProvider).openLogs, isTrue);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(diagnostics.hitTestable(), findsOneWidget);
      expect(find.byType(ToolsView), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final target in [
    PageLabel.profiles,
    PageLabel.resources,
    PageLabel.logs,
  ]) {
    testWidgets('external ${target.name} returns straight to directory', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [
          noMitmCertificate,
          profilesProvider.overrideWith(TestProfiles.new),
          navigationItemsStateProvider.overrideWithValue(
            NavigationItemsState(
              value: [
                NavigationItem(
                  glyph: AppGlyphs.tools,
                  label: PageLabel.tools,
                  builder: (_) => const ToolsView(),
                ),
                NavigationItem(
                  glyph: AppGlyphs.logs,
                  label: target,
                  modes: const [NavigationItemMode.more],
                  builder: (_) => const Text('direct target'),
                ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(390, 780);
      container.read(currentPageLabelProvider.notifier).toPage(target);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(child: ToolsView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('direct target'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('direct target'), findsNothing);
      expect(container.read(currentPageLabelProvider), PageLabel.tools);
      expect(find.text('Profiles and resources'), findsOneWidget);
    });
  }

  for (final animation in TabAnimation.values) {
    testWidgets('tools opens at the top with fractional safe areas during a '
        '${animation.name} tab switch and retains user scrolling', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.physicalSize = const Size(1184, 1740);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 85.2, bottom: 60);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);

      final container = ProviderContainer(
        overrides: [
          noMitmCertificate,
          profilesProvider.overrideWith(TestProfiles.new),
          navigationItemsStateProvider.overrideWithValue(
            NavigationItemsState(
              value: navigation
                  .getItems(openLogs: true, hasProxies: true)
                  .map(
                    (item) => item.label == PageLabel.tools
                        ? item
                        : item.copyWith(
                            builder: (_) => const SizedBox.shrink(),
                          ),
                  )
                  .toList(),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = const Size(
        1184 / 3,
        2560 / 3,
      );
      container
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(tabAnimation: animation));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(includeNavigatorKey: false, child: HomePage()),
        ),
      );
      await tester.pump();

      final scrollable = find.descendant(
        of: find.byType(ToolsView),
        matching: find.byType(Scrollable),
      );
      ScrollPosition position() =>
          tester.state<ScrollableState>(scrollable).position;
      await tester.tap(_glyph(AppGlyphs.settings));
      await tester.pump();
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (scrollable.evaluate().isNotEmpty) {
          expect(position().pixels, 0, reason: 'frame $frame');
        }
      }
      await tester.pumpAndSettle();
      expect(scrollable, findsOneWidget);
      expect(position().pixels, 0);
      expect(position().maxScrollExtent, greaterThan(0));

      await tester.drag(find.byType(PrismListView), const Offset(0, -80));
      await tester.pumpAndSettle();
      final savedOffset = position().pixels;
      expect(savedOffset, greaterThan(0));
      await tester.tap(_glyph(AppGlyphs.dashboard));
      await tester.pumpAndSettle();
      await tester.tap(_glyph(AppGlyphs.settings));
      await tester.pumpAndSettle();

      expect(position().pixels, savedOffset);
      expect(tester.takeException(), isNull);
    });
  }
}
