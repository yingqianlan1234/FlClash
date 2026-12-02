import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/ip_quality.dart';
import 'package:fl_clash/common/service_probe.dart'
    show directOutbound, routedOutbound;
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/custom/custom_background.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/ip_quality.dart';
import 'package:fl_clash/providers/outbound_ip.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/widgets/card.dart';
import 'package:fl_clash/views/dashboard/widgets/current_outbound.dart';
import 'package:fl_clash/views/node_inspector/node_inspector.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prism_ui/prism_ui.dart';

import '../../helpers/glyph_finders.dart';
import '../../helpers/host_scaffold.dart';
import '../../helpers/test_app.dart';

const _ip = '203.0.113.9';
const _ipv6 = '2001:0db8:85a3:0000:0000:8a2e:0370:7334';
const _isp = 'Home Fiber ISP';
const _route = RouteState(synced: true, live: true, routeVersion: 1);
const _stamp = RouteStamp(
  coreEpoch: 0,
  hostEpoch: 0,
  routeVersion: 1,
  proxied: false,
);
const _entry = ProbeEntry(
  phase: ProbePhase.fresh,
  value: IpInfo(ip: _ip, countryCode: 'GB', latencyMs: 128),
  stamp: _stamp,
);

const _profile = Profile(id: 1, autoUpdateDuration: Duration.zero);

const _residential = IpQuality(
  ip: _ip,
  source: IpQualitySource.ipLocate,
  type: IpType.residential,
  organization: 'Example Broadband',
  isp: _isp,
  asn: 64500,
);

class _MockCore extends Mock implements CoreHandlerInterface {}

class _RecordingSetupAction extends SetupAction {
  final requests = <bool>[];

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) {
    requests.add(running);
    ref.read(runTimeProvider.notifier).value = running ? 1 : null;
    return Future.value(true);
  }
}

class _Ips extends OutboundIpProbe {
  @override
  RoutedProbeState<String, IpInfo> build() =>
      const RoutedProbeState({routedOutbound: _entry});

  @override
  void watch(String target) {}

  @override
  void unwatch(String target) {}
}

OutboundIpResult _address({int coreEpoch = 1}) => OutboundIpResult(
  url: 'https://www.cloudflare.com/cdn-cgi/trace',
  body: 'ip=$_ip\nloc=GB\n',
  coreEpoch: coreEpoch,
  routeVersion: 1,
);

Widget _card({DashboardDensity density = DashboardDensity.standard}) =>
    HostScaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: density.isDesktop ? 600 : 380,
          height: density.isDesktop ? 208 : null,
          child: DashboardDensityScope(
            density: density,
            scale: 1,
            child: const CurrentOutboundCard(),
          ),
        ),
      ),
    );

Widget _app(
  Future<IpQuality> Function(Ref ref, String ip) quality, {
  DashboardDensity density = DashboardDensity.standard,
  bool root = false,
}) {
  return TestApp(
    locale: const Locale('en'),
    overrides: [
      profilesProvider.overrideWithValue(const [_profile]),
      suspendProvider.overrideWithValue(false),
      routeTrackerProvider.overrideWithBuild((_, _) => _route),
      rootAccessProvider.overrideWith((_) async => root),
      outboundIpProbeProvider.overrideWithBuild(
        (_, _) => const RoutedProbeState({routedOutbound: _entry}),
      ),
      ipQualityProvider.overrideWith(quality),
    ],
    child: _card(density: density),
  );
}

Widget _probingApp(
  CoreHandlerInterface core, {
  Future<IpQuality> Function(Ref ref, String ip)? quality,
}) {
  return TestApp(
    locale: const Locale('en'),
    overrides: [
      profilesProvider.overrideWithValue(const [_profile]),
      routeTrackerProvider.overrideWithBuild(
        (ref, _) => RouteState(
          coreEpoch: 1,
          routeVersion: 1,
          hostEpoch: 1,
          proxied: ref.watch(isStartProvider),
          synced: true,
          live: true,
        ),
      ),
      coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
      ipQualityProvider.overrideWith(quality ?? (_, _) async => _residential),
    ],
    child: _card(),
  );
}

void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

DashboardChip _chip(WidgetTester tester, String label) =>
    tester.widget<DashboardChip>(
      find.ancestor(of: find.text(label), matching: find.byType(DashboardChip)),
    );

class _Routes extends RouteTracker {
  @override
  RouteState build() => _route;

  set route(RouteState value) => state = value;
}

class _Probe extends OutboundIpProbe {
  final refreshes = <String>[];

  @override
  RoutedProbeState<String, IpInfo> build() => const RoutedProbeState();

  ProbeEntry<IpInfo> get entry => state.entryOf(routedOutbound);

  set entry(ProbeEntry<IpInfo> value) =>
      state = RoutedProbeState({routedOutbound: value});

  @override
  void watch(String target) {}

  @override
  void unwatch(String target) {}

  @override
  void refresh(Iterable<String> targets, {bool confirmFailure = true}) {
    refreshes.addAll(targets);
    entry = ProbeEntry(
      phase: ProbePhase.probing,
      value: entry.value,
      stamp: entry.stamp,
    );
  }
}

class _GlassBackground extends CustomBackgroundProps {
  const _GlassBackground();

  @override
  bool get isActive => true;
}

ProbeEntry<IpInfo> _answer(
  String ip, {
  int version = 1,
  int delay = 128,
  String country = 'us',
}) => ProbeEntry(
  phase: ProbePhase.fresh,
  value: IpInfo(ip: ip, countryCode: country, latencyMs: delay),
  stamp: RouteStamp(
    coreEpoch: 0,
    routeVersion: version,
    hostEpoch: 0,
    proxied: false,
  ),
);

IpQuality _quality(String ip, {String? isp = _isp}) =>
    _residential.copyWith(ip: ip, isp: isp);

void main() {
  setUpAll(() {
    registerFallbackValue(const OutboundIpParams(timeout: 0));
    registerFallbackValue(
      const TestDelayParams(proxyName: '', testUrl: '', timeout: 0),
    );
  });

  group('root access', () {
    if (rsFeature) {
      testWidgets('fades in a border and names it only to a screen reader', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(_app((_, _) async => _residential, root: true));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        final midway = tester.widget<DashboardCard>(find.byType(DashboardCard));
        expect(midway.side.color.a, inExclusiveRange(0, 1));

        await tester.pump(commonDuration);

        final card = tester.widget<DashboardCard>(find.byType(DashboardCard));
        expect(card.side.color.a, closeTo(1, 0.01));
        expect(find.text('Root'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('Status Root')), findsOneWidget);
        semantics.dispose();
      });
    }

    testWidgets('leaves the card plain without it', (tester) async {
      await tester.pumpWidget(_app((_, _) async => _residential));
      await tester.pump(commonDuration);

      final card = tester.widget<DashboardCard>(find.byType(DashboardCard));
      expect(card.side, BorderSide.none);
    });
  });

  group('the exit address', () {
    ProviderContainer containerOf(WidgetTester tester) =>
        ProviderScope.containerOf(
          tester.element(find.byType(CurrentOutboundCard)),
        );

    testWidgets('shows with its country, type, quality and organization', (
      tester,
    ) async {
      await tester.pumpWidget(_app((_, _) async => _residential));
      await tester.pump();

      expect(find.text(_ip), findsOneWidget);
      expect(find.text('GB'), findsOneWidget);
      expect(find.text('Residential'), findsOneWidget);
      expect(_chip(tester, 'Quality Good').tone, DashboardChipTone.ok);
      expect(find.text('Example Broadband'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(find.text('128 ms'), findsOneWidget);
      expect(find.text('AS64500'), findsOneWidget);
      expect(find.text(_isp), findsOneWidget);
      expect(find.byGlyph(AppGlyphs.refresh), findsOneWidget);
    });

    testWidgets('a risky one shows its quality in the warning tone', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app((_, _) async => _residential.copyWith(isTor: true)),
      );
      await tester.pump();

      expect(_chip(tester, 'Quality Risky').tone, DashboardChipTone.warn);
    });

    testWidgets('says its type is unknown when no type was found', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app((_, _) async => throw const IpQualityLookupException([])),
      );
      await tester.pump();

      expect(find.text('GB'), findsOneWidget);
      expect(find.text('Not running'), findsOneWidget);
      expect(_chip(tester, 'Unknown type').tone, DashboardChipTone.idle);
      expect(find.byType(DashboardChip), findsNWidgets(2));
      expect(find.text('Example Broadband'), findsNothing);
    });

    testWidgets('holds the place of its quality while it loads', (
      tester,
    ) async {
      final quality = Completer<IpQuality>();
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            profilesProvider.overrideWithValue(const [_profile]),
            suspendProvider.overrideWithValue(false),
            routeTrackerProvider.overrideWithBuild((_, _) => _route),
            outboundIpProbeProvider.overrideWith(_Ips.new),
            ipQualityProvider.overrideWith((_, _) => quality.future),
          ],
          child: _card(),
        ),
      );
      await tester.pump();

      final pills = find.byType(SkeletonPill);
      final organizationSkeleton = find.byType(SkeletonText);
      expect(pills, findsNWidgets(3));
      expect(organizationSkeleton, findsOneWidget);
      expect(
        find.descendant(of: organizationSkeleton, matching: pills),
        findsOneWidget,
      );
      expect(find.text(_ip), findsOneWidget);
      expect(find.text('128 ms'), findsOneWidget);

      quality.complete(_residential);
      await tester.pumpAndSettle();

      expect(pills, findsNothing);
      expect(organizationSkeleton, findsNothing);
      expect(find.text('Residential'), findsOneWidget);
      expect(find.text('Quality Good'), findsOneWidget);
      expect(find.text('Example Broadband'), findsOneWidget);
    });

    testWidgets('checks a failed quality again after refreshing the outbound', (
      tester,
    ) async {
      final core = _MockCore();
      when(() => core.outboundIp(any())).thenAnswer((_) async => _address());
      var calls = 0;
      await tester.pumpWidget(
        _probingApp(
          core,
          quality: (_, _) async {
            calls++;
            throw const IpQualityLookupException([]);
          },
        ),
      );
      await tester.pump();
      await tester.pump(commonDuration);
      expect(find.text('Unknown type'), findsOneWidget);

      await tester.tap(find.byTooltip('Refresh exit information'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      verify(() => core.outboundIp(any())).called(2);
    });

    testWidgets('shows ASN when the organization and ISP are absent', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          (_, _) async => _residential.copyWith(organization: null, isp: null),
        ),
      );
      await tester.pump();

      expect(find.text('AS64500'), findsOneWidget);
      expect(find.text(_isp), findsNothing);
      final carrier = find
          .ancestor(of: find.text('ISP'), matching: find.byType(Column))
          .first;
      expect(
        find.descendant(of: carrier, matching: find.text('—')),
        findsOneWidget,
      );
    });

    testWidgets('fits a phone', (tester) async {
      await tester.pumpWidget(
        _app((_, _) async => _residential, density: DashboardDensity.mobile),
      );
      await tester.pump();

      expect(find.text(_ip), findsOneWidget);
      expect(find.text('Residential'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens the current node inspector from both the card and IP', (
      tester,
    ) async {
      _useTallView(tester);
      final core = _MockCore();
      when(() => core.getProxyDefinition(any())).thenAnswer((_) async => null);
      when(
        () => core.outboundIp(any()),
      ).thenAnswer((_) async => const OutboundIpResult(error: 'failed'));
      when(() => core.testDelay(any())).thenAnswer(
        (_) async => const Delay(name: 'DIRECT', url: '', value: -1),
      );
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
            profilesProvider.overrideWithValue(const [_profile]),
            suspendProvider.overrideWithValue(false),
            routeTrackerProvider.overrideWithBuild((_, _) => _route),
            rootAccessProvider.overrideWith((_) async => false),
            outboundIpProbeProvider.overrideWithBuild(
              (_, _) => const RoutedProbeState({routedOutbound: _entry}),
            ),
            ipQualityProvider.overrideWith((_, _) async => _residential),
          ],
          child: _card(),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Example Broadband'));
      await tester.pumpAndSettle();
      expect(find.text('Node inspector'), findsOneWidget);
      expect(find.text('iplocate.io'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text(_ip));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<NodeInspectorView>(find.byType(NodeInspectorView))
            .initialTarget,
        routedOutbound,
      );
    });

    testWidgets('masks the IP in the card and semantics without a lookup', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var lookups = 0;
      await tester.pumpWidget(
        _app((_, _) async {
          lookups++;
          return _residential;
        }),
      );
      await tester.pump();

      containerOf(tester)
          .read(appSettingProvider.notifier)
          .update((s) => s.copyWith(hideIp: true));
      await tester.pumpAndSettle();
      expect(find.text(_ip), findsNothing);
      expect(find.text('*****'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'203\.0\.113\.9')), findsNothing);
      expect(find.bySemanticsLabel(RegExp(r'\*{5}')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('Exit query latency')), findsWidgets);
      expect(lookups, 1);
      semantics.dispose();
    });

    void start(WidgetTester tester) {
      containerOf(tester).read(runTimeProvider.notifier).value = 1;
    }

    ProbePhase phaseOf(WidgetTester tester) => containerOf(
      tester,
    ).read(outboundIpProbeProvider).entryOf(routedOutbound).phase;

    Future<void> startProxy(WidgetTester tester) async {
      start(tester);
      await tester.pump();
      await tester.pump(probeMoveSettleDuration);
      await tester.pump();
    }

    testWidgets('that fails once keeps checking for a second answer', (
      tester,
    ) async {
      final core = _MockCore();
      var failing = true;
      when(() => core.outboundIp(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.single as OutboundIpParams;
        if (params.proxyName != directOutbound && failing) {
          throw TimeoutException('no answer');
        }
        return _address();
      });
      await tester.pumpWidget(_probingApp(core));
      await tester.pump();
      await tester.pump(commonDuration);
      expect(find.text(_ip), findsOneWidget);

      await startProxy(tester);
      expect(phaseOf(tester), ProbePhase.probing);
      expect(find.text('Checking…'), findsOneWidget);
      expect(find.text(_ip), findsNothing);

      failing = false;
      await tester.pump(probeConfirmDelay);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text(_ip), findsOneWidget);
      expect(find.byType(SkeletonText), findsNothing);
    });

    testWidgets('that fails twice is shown, then asked again behind it', (
      tester,
    ) async {
      final core = _MockCore();
      final asked = <String>[];
      const failing = true;
      when(() => core.outboundIp(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.single as OutboundIpParams;
        asked.add(params.proxyName);
        if (params.proxyName != directOutbound && failing) {
          throw TimeoutException('no answer');
        }
        return _address();
      });
      await tester.pumpWidget(_probingApp(core));
      await tester.pump();
      await tester.pump(commonDuration);

      await startProxy(tester);
      await tester.pump(probeConfirmDelay);
      await tester.pumpAndSettle();
      expect(find.text('Query failed'), findsOneWidget);
      expect(asked, [directOutbound, routedOutbound, routedOutbound]);

      await tester.tap(find.byTooltip('Retry exit lookup'));
      await tester.pump();
      expect(asked, hasLength(4));
      await tester.pumpAndSettle();
      expect(find.text('Query failed'), findsOneWidget);

      await tester.pump(const Duration(minutes: 1));
      expect(asked, hasLength(4));
    });

    testWidgets('that timed out is shown without a second attempt', (
      tester,
    ) async {
      final core = _MockCore();
      when(() => core.outboundIp(any())).thenAnswer((invocation) async {
        final params =
            invocation.positionalArguments.single as OutboundIpParams;
        return params.proxyName == directOutbound
            ? _address()
            : const OutboundIpResult(
                error: 'timeout',
                coreEpoch: 1,
                routeVersion: 1,
              );
      });
      await tester.pumpWidget(_probingApp(core));
      await tester.pump();
      await tester.pump(commonDuration);

      await startProxy(tester);
      await tester.pump(commonDuration);
      expect(find.text('Query failed'), findsOneWidget);
    });
  });

  group('the start button', () {
    late ProviderContainer container;

    ProviderContainer containerWith({
      List<Profile> profiles = const [_profile],
      bool suspended = false,
    }) => ProviderContainer(
      overrides: [
        initProvider.overrideWithBuild((_, _) => true),
        profilesProvider.overrideWithValue(profiles),
        outboundIpProbeProvider.overrideWith(_Ips.new),
        ipQualityProvider.overrideWith((_, _) async => _residential),
        setupActionProvider.overrideWith(_RecordingSetupAction.new),
        suspendProvider.overrideWithValue(suspended),
      ],
    );

    tearDown(() => container.dispose());

    Future<void> pumpCard(
      WidgetTester tester, {
      DashboardDensity density = DashboardDensity.standard,
      bool glass = false,
    }) async {
      globalState.container = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: LiquidGlassScope(
              enabled: glass,
              child: _card(density: density),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Finder startButton() =>
        find.byWidgetPredicate((widget) => widget is PressRegion).last;

    testWidgets('dispatches each toggle through the shared running state', (
      tester,
    ) async {
      container = containerWith();
      container.read(runTimeProvider.notifier).value = 1;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      await pumpCard(tester);
      final action =
          container.read(setupActionProvider.notifier) as _RecordingSetupAction;

      await tester.tap(startButton());
      expect(find.byType(NodeInspectorView), findsNothing);
      expect(action.requests, [false]);
      expect(container.read(isStartProvider), isFalse);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Start'), findsOneWidget);

      await tester.tap(startButton());
      expect(find.byType(NodeInspectorView), findsNothing);
      expect(action.requests, [false, true]);
      expect(container.read(isStartProvider), isTrue);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Stop'), findsOneWidget);
    });

    testWidgets('a suspended tunnel swaps in the Wi-Fi off glyph and says so', (
      tester,
    ) async {
      container = containerWith(suspended: true);
      container.read(runTimeProvider.notifier).value = 1;
      await pumpCard(tester);
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(CurrentOutboundCard));
      expect(
        find.byTooltip(context.appLocalizations.suspended),
        findsOneWidget,
      );
      expect(find.text(context.appLocalizations.suspended), findsOneWidget);
      expect(find.byGlyph(AppGlyphs.wifiOff), findsOneWidget);
    });

    testWidgets('swells under a press and on glass bends within its shape', (
      tester,
    ) async {
      container = containerWith();
      container.read(runTimeProvider.notifier).value = 1;
      await pumpCard(tester, glass: true);
      await tester.pumpAndSettle();
      final glass = tester.widget<LiquidGlass>(
        find.descendant(of: startButton(), matching: find.byType(LiquidGlass)),
      );
      expect(glass.clipper, isNotNull);

      final press = find.descendant(
        of: startButton(),
        matching: find.byType(ElasticPress),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(startButton()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.renderObject(press).debugLayer, isA<TransformLayer>());
      await gesture.cancel();
      await tester.pumpAndSettle();
    });

    testWidgets('is off without a profile', (tester) async {
      container = containerWith(profiles: const []);
      await pumpCard(tester, density: DashboardDensity.mobile);

      final toggle = tester.widget<PressRegion>(startButton());
      expect(toggle.onTap, isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('landing details', () {
    late _Routes routes;
    late _Probe probe;
    late _MockCore core;
    late ProviderContainer container;
    late List<String> lookups;
    late Future<IpQuality> Function(String ip) lookup;

    setUp(() {
      routes = _Routes();
      probe = _Probe();
      core = _MockCore();
      lookups = [];
      lookup = (ip) async => _quality(ip);
      container = ProviderContainer(
        overrides: [
          routeTrackerProvider.overrideWith(() => routes),
          outboundIpProbeProvider.overrideWith(() => probe),
          coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
          profilesProvider.overrideWithValue(const []),
          ipQualityProvider.overrideWith((ref, ip) {
            lookups.add(ip);
            ref.keepAlive();
            return lookup(ip);
          }),
        ],
      );
      globalState.container = container;
      container.read(routeTrackerProvider);
      container.read(outboundIpProbeProvider);
    });

    tearDown(() => container.dispose());

    Future<void> pumpCard(
      WidgetTester tester, {
      bool visible = true,
      Locale locale = const Locale('zh'),
      double scale = 1,
      ThemeData? theme,
      Color backdrop = Colors.white,
      Key? captureKey,
      bool glass = false,
    }) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            locale: locale,
            theme: theme,
            overrides: [
              if (glass)
                customBackgroundProvider.overrideWithBuild(
                  (_, _) => const _GlassBackground(),
                ),
            ],
            child: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true,
                ),
                child: RepaintBoundary(
                  key: captureKey,
                  child: ColoredBox(
                    color: backdrop,
                    child: Center(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: DashboardDensityScope(
                            density: DashboardDensity.mobile,
                            scale: scale,
                            child: TickerMode(
                              enabled: visible,
                              child: const CurrentOutboundCard(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets(
      'ignores stale replies and only subscribes while visible and foregrounded',
      (tester) async {
        final old = Completer<IpQuality>();
        const middleIp = '192.0.2.40';
        const currentIp = '192.0.2.50';
        lookup = (ip) =>
            ip == _ip ? old.future : Future.value(_quality(ip, isp: null));

        probe.entry = _answer(_ip);
        await pumpCard(tester, visible: false);
        expect(lookups, isEmpty);
        await pumpCard(tester);
        expect(lookups, [_ip]);

        routes.route = _route.copyWith(synced: false, live: false);
        await tester.pump();
        expect(find.text('落地未知'), findsOneWidget);
        expect(find.text(_ip), findsNothing);

        container.read(appVisibleProvider.notifier).shown = false;
        routes.route = _route.copyWith(routeVersion: 2);
        probe.entry = _answer(middleIp, version: 2);
        await tester.pump();
        routes.route = _route.copyWith(routeVersion: 3);
        probe.entry = _answer(currentIp, version: 3, delay: 74);
        old.complete(_quality(_ip));
        await tester.pump();
        expect(lookups, [_ip]);

        container.read(appVisibleProvider.notifier).shown = true;
        await tester.pumpAndSettle();
        expect(lookups, [_ip, currentIp]);
        expect(find.text(currentIp), findsOneWidget);
        expect(find.text(middleIp), findsNothing);
        expect(find.text('74 ms'), findsOneWidget);
        expect(find.text('Example Broadband'), findsOneWidget);
        expect(find.text(_isp), findsNothing);
        expect(find.text('—'), findsWidgets);
      },
    );

    testWidgets('refreshes the routed IP and retries only its failed quality', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      const nextIp = '192.0.2.70';
      lookup = (ip) async => throw const FormatException('offline');
      probe.entry = _answer(_ip);
      await pumpCard(tester);
      expect(find.text('归属查询失败'), findsOneWidget);
      expect(find.text(_ip), findsOneWidget);

      final refresh = find.byTooltip('刷新落地信息');
      expect(tester.getSize(refresh), const Size.square(44));
      final refreshPoint = tester.getCenter(refresh);
      await tester.tap(refresh);
      await tester.pump();
      expect(probe.refreshes, [routedOutbound]);
      expect(find.byType(NodeInspectorView), findsNothing);
      expect(find.bySemanticsLabel(RegExp('刷新中')), findsWidgets);
      expect(find.text(_ip), findsOneWidget);
      expect(lookups, [_ip]);
      await tester.tapAt(refreshPoint);
      await tester.pump();
      expect(probe.refreshes, [routedOutbound]);
      expect(find.byType(NodeInspectorView), findsNothing);

      lookup = (ip) async => _quality(ip);
      probe.entry = _answer(_ip, delay: 105);
      await tester.pumpAndSettle();
      expect(lookups, [_ip, _ip]);
      expect(find.text('105 ms'), findsOneWidget);
      expect(find.text('归属查询失败'), findsNothing);

      await tester.tap(refresh);
      await tester.pump();
      probe.entry = _answer(_ip, delay: 107);
      await tester.pumpAndSettle();
      expect(lookups, [_ip, _ip]);
      expect(find.text('107 ms'), findsOneWidget);

      await tester.tap(refresh);
      await tester.pump();
      probe.entry = _answer(nextIp, delay: 98);
      await tester.pumpAndSettle();
      expect(lookups, [_ip, _ip, nextIp]);
      expect(find.text(nextIp), findsOneWidget);
      expect(probe.refreshes, List.filled(3, routedOutbound));
      semantics.dispose();
    });

    testWidgets('keeps keyboard refresh and card navigation independent', (
      tester,
    ) async {
      when(
        () => core.outboundIp(any()),
      ).thenAnswer((_) async => const OutboundIpResult(error: 'timeout'));
      when(() => core.getProxyDefinition(any())).thenAnswer((_) async => null);
      when(
        () => core.testDelay(any()),
      ).thenAnswer((_) async => const Delay(name: '', url: '', value: -1));
      probe.entry = ProbeEntry(
        phase: ProbePhase.failed,
        stamp: _answer(_ip).stamp,
      );
      await pumpCard(tester);
      expect(find.text('查询失败'), findsOneWidget);
      expect(find.byTooltip('重试落地查询'), findsOneWidget);

      Focus.of(tester.element(find.byGlyph(AppGlyphs.refresh))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(probe.refreshes, [routedOutbound]);
      expect(find.byType(NodeInspectorView), findsNothing);

      Focus.of(tester.element(find.text('状态'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(
        tester
            .widget<NodeInspectorView>(find.byType(NodeInspectorView))
            .initialTarget,
        routedOutbound,
      );
      expect(probe.refreshes, [routedOutbound]);
    });

    testWidgets('lays out IPv6 and the longest ASN at 320 dp with scaled text', (
      tester,
    ) async {
      const org =
          'A very long organization name with multiple words for checking the second line';
      lookup = (ip) async =>
          _quality(ip).copyWith(organization: org, isp: org, asn: 4294967295);
      probe.entry = _answer(_ipv6, delay: 1899);
      await pumpCard(tester, locale: const Locale('ru'), scale: 2);

      final address = find.text(_ipv6.replaceAll(':', ':\u200B'));
      final latency = find.text('1899 ms');
      final asn = find.text('AS4294967295');
      final country = find.text('US');
      final bounds = tester.getRect(find.byType(DashboardCard));
      expect(
        tester.getRect(latency).top,
        greaterThanOrEqualTo(tester.getRect(address).bottom),
      );
      expect(find.text(org), findsNWidgets(2));
      for (final finder in [
        address,
        latency,
        asn,
        country,
        find.text(org).last,
      ]) {
        final rect = tester.getRect(finder);
        expect(bounds.contains(rect.topLeft), isTrue);
        expect(bounds.contains(rect.bottomRight), isTrue);
      }
      final size = tester.view.physicalSize;
      await tester.ensureVisible(find.text(org).last);
      await tester.pump();
      final carrier = tester.getRect(find.text(org).last);
      expect(carrier.top, greaterThanOrEqualTo(0));
      expect(carrier.bottom, lessThanOrEqualTo(size.height));
      expect(tester.takeException(), isNull);
    });

    for (final brightness in Brightness.values) {
      for (final glass in [false, true]) {
        testWidgets('keeps contrast in ${brightness.name}, glass $glass', (
          tester,
        ) async {
          final key = GlobalKey();
          final backdrop = brightness == Brightness.dark
              ? Colors.white
              : Colors.black;
          final seed = ColorScheme.fromSeed(
            seedColor: const Color(0xFF007AFF),
            brightness: brightness,
            style: ColorStyle.vivid,
          );
          final scheme = glass
              ? applyCustomBackgroundToColorScheme(
                  seed,
                  CustomBackgroundProps.defaultCardOpacity,
                )
              : seed;
          probe.entry = _answer(_ip);
          await pumpCard(
            tester,
            theme: ThemeData(colorScheme: scheme),
            backdrop: backdrop,
            captureKey: key,
            glass: glass,
          );
          final capture =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final card = tester.getRect(find.byType(DashboardCard));
          final point = capture.globalToLocal(
            Offset(card.center.dx, card.top + 12),
          );
          final background = (await tester.runAsync(() async {
            final image = await capture.toImage();
            try {
              final bytes = (await image.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              ))!;
              final index =
                  4 * (image.width * point.dy.floor() + point.dx.floor());
              return Color.fromARGB(
                bytes.getUint8(index + 3),
                bytes.getUint8(index),
                bytes.getUint8(index + 1),
                bytes.getUint8(index + 2),
              );
            } finally {
              image.dispose();
            }
          }))!;
          double contrast(Color foreground) {
            final first = foreground.computeLuminance();
            final second = background.computeLuminance();
            return (math.max(first, second) + 0.05) /
                (math.min(first, second) + 0.05);
          }

          final figure = tester.widget<Text>(find.text(_ip));
          final label = tester.widget<Text>(find.text('区域'));
          final delay = tester.widget<Text>(find.text('128 ms'));
          final glyph = IconTheme.of(
            tester.element(find.byGlyph(AppGlyphs.refresh)),
          );
          expect(contrast(figure.style!.color!), greaterThanOrEqualTo(3));
          expect(contrast(scheme.onSurface), greaterThanOrEqualTo(4.5));
          expect(contrast(label.style!.color!), greaterThanOrEqualTo(4.5));
          expect(contrast(delay.style!.color!), greaterThanOrEqualTo(4.5));
          expect(contrast(scheme.warning), greaterThanOrEqualTo(4.5));
          expect(contrast(scheme.error), greaterThanOrEqualTo(4.5));
          expect(contrast(glyph.color!), greaterThanOrEqualTo(3));
        });
      }
    }
  });
}
