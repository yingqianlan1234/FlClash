import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_clash/common/service_probe.dart';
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
import 'package:fl_clash/views/dashboard/widgets/landing_info.dart';
import 'package:fl_clash/views/node_inspector/node_inspector.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prism_ui/prism_ui.dart';

import '../../helpers/glyph_finders.dart';
import '../../helpers/test_app.dart';

const _ip = '203.0.113.88';
const _ipv6 = '2001:0db8:85a3:0000:0000:8a2e:0370:7334';
const _route = RouteState(synced: true, live: true, routeVersion: 1);
const _organization = 'Example Fiber Network';
const _isp = 'Home Fiber ISP';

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
  void refresh(Iterable<String> targets, {bool confirmFailure = true}) {
    refreshes.addAll(targets);
    entry = ProbeEntry(
      phase: ProbePhase.probing,
      value: entry.value,
      stamp: entry.stamp,
    );
  }
}

class _Core extends Mock implements CoreHandlerInterface {}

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

IpQuality _quality(String ip, {String? isp = _isp}) => IpQuality(
  ip: ip,
  source: IpQualitySource.ipApiCom,
  type: IpType.residential,
  organization: _organization,
  isp: isp,
  asn: 64502,
);

void main() {
  setUpAll(() {
    registerFallbackValue(const OutboundIpParams(timeout: 0));
    registerFallbackValue(
      const TestDelayParams(proxyName: '', testUrl: '', timeout: 0),
    );
  });

  late _Routes routes;
  late _Probe probe;
  late _Core core;
  late ProviderContainer container;
  late List<String> lookups;
  late Future<IpQuality> Function(String ip) lookup;

  setUp(() {
    routes = _Routes();
    probe = _Probe();
    core = _Core();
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
    DashboardDensity density = DashboardDensity.mobile,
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
                          density: density,
                          scale: scale,
                          child: LandingInfoCard(visible: visible),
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

  testWidgets('shows the measured IP fields before and after quality arrives', (
    tester,
  ) async {
    final pending = Completer<IpQuality>();
    lookup = (_) => pending.future;
    await pumpCard(tester);
    expect(find.text('未查询'), findsOneWidget);
    expect(lookups, isEmpty);
    expect(probe.refreshes, isEmpty);

    probe.entry = const ProbeEntry(phase: ProbePhase.probing);
    await tester.pump();
    expect(find.text('查询中'), findsOneWidget);
    expect(find.byType(ActivityIndicator), findsOneWidget);

    probe.entry = _answer(_ip);
    await tester.pump();
    expect(find.text(_ip), findsOneWidget);
    expect(find.text('US'), findsOneWidget);
    expect(find.text('128 ms'), findsOneWidget);
    final cardAction = find.bySemanticsLabel(RegExp('查看当前出站的节点体检'));
    expect(cardAction, findsWidgets);
    expect(find.bySemanticsLabel(RegExp('落地查询延迟 128 毫秒')), findsWidgets);
    final refresh = tester.getSemantics(find.byType(IconButton));
    expect(refresh.getSemanticsData().tooltip, '刷新落地信息');
    expect(refresh.id, isNot(tester.getSemantics(cardAction.first).id));
    expect(find.text('…'), findsNWidgets(3));
    expect(lookups, [_ip]);

    pending.complete(_quality(_ip));
    await tester.pumpAndSettle();
    for (final value in ['AS64502', _organization, _isp]) {
      expect(find.text(value), findsOneWidget);
    }
    expect(
      tester.getCenter(find.text('国家/地区')).dy,
      closeTo(tester.getCenter(find.text('ASN')).dy, 1),
    );
    expect(
      tester.getTopLeft(find.text(_organization)).dx,
      tester.getTopLeft(find.text(_isp)).dx,
    );

    container
        .read(appSettingProvider.notifier)
        .update((s) => s.copyWith(hideIp: true));
    await tester.pumpAndSettle();
    expect(find.text('*****'), findsOneWidget);
    expect(find.text(_ip), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'203\.0\.113\.88')), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'\*{5}')), findsWidgets);
    await pumpCard(tester, visible: false);
    expect(find.text(_organization), findsOneWidget);
    expect(lookups, [_ip]);
    expect(probe.refreshes, isEmpty);
  });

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
      expect(find.text(_organization), findsOneWidget);
      expect(find.text(_isp), findsNothing);
      expect(find.text('—'), findsOneWidget);
    },
  );

  testWidgets('refreshes the routed IP and retries only its failed quality', (
    tester,
  ) async {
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
    expect(find.text('刷新中'), findsOneWidget);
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
    probe.entry = _answer(nextIp, delay: 98);
    await tester.pumpAndSettle();
    expect(lookups, [_ip, _ip, nextIp]);
    expect(find.text(nextIp), findsOneWidget);
    expect(probe.refreshes, [routedOutbound, routedOutbound]);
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

    Focus.of(tester.element(find.text('落地信息'))).requestFocus();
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
    await pumpCard(
      tester,
      locale: const Locale('ru'),
      scale: 2,
      density: DashboardDensity.compact,
    );

    final address = find.text(_ipv6.replaceAll(':', ':\u200B'));
    final title = find.text('Сведения о выходе');
    final latency = find.text('1899 ms');
    final asn = find.text('AS4294967295');
    final country = find.text('US');
    final bounds = tester.getRect(find.byType(DashboardCard));
    expect(tester.getSize(title).height, greaterThan(52));
    expect(
      tester.getRect(latency).top,
      greaterThanOrEqualTo(tester.getRect(address).bottom),
    );
    expect(tester.getRect(asn).top, greaterThan(tester.getRect(country).top));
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
        final label = tester.widget<Text>(find.text('国家/地区'));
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
}
