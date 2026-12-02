import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/providers/service_status.dart';
import 'package:fl_clash/views/node_inspector/inspector_service.dart';
import 'package:fl_clash/views/node_inspector/models.dart';
import 'package:fl_clash/views/node_inspector/view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/test_app.dart';

class _MockCore extends Mock implements CoreHandlerInterface {}

class _FakeInspectorService extends NodeInspectorService {
  _FakeInspectorService({
    required super.core,
    required super.dio,
    this.definitions = const {},
    this.speedCompleter,
  });

  static const _defaultEntry = EntryIpData(
    server: 'hk-entry.example.com',
    resolvedIp: '198.51.100.10',
    countryCode: 'HK',
    quality: IpQuality(
      ip: '198.51.100.10',
      source: IpQualitySource.ipApiCom,
      type: IpType.hosting,
      organization: 'Entry Transit Co',
      asn: 64501,
    ),
  );

  static const _defaultExit = ExitIpData(
    info: IpInfo(ip: '203.0.113.88', countryCode: 'US'),
    quality: IpQuality(
      ip: '203.0.113.88',
      source: IpQualitySource.ipApiCom,
      type: IpType.residential,
      organization: 'Example Fiber Network',
      isp: 'Home Fiber ISP',
      asn: 64502,
    ),
    latencyMs: 128,
    chains: ['US-Leaf', 'AI专用组', '前置中转组'],
  );

  final Map<String, Map<String, dynamic>?> definitions;
  final Completer<SpeedTestResult>? speedCompleter;

  final testedTargets = <String>[];
  final probedSources = <String>[];

  @override
  Future<Map<String, dynamic>?> getProxyDefinition(String name) async =>
      definitions[name];

  @override
  Future<EntryIpData> inspectEntryIp(
    String? server, {
    required CancelToken cancelToken,
  }) async {
    if (server == null || server.isEmpty) {
      return const EntryIpData(server: '', unknown: true);
    }
    return _defaultEntry;
  }

  @override
  Future<ExitIpData> inspectExitIp(
    String proxyName, {
    required CancelToken cancelToken,
  }) async => _defaultExit;

  @override
  Future<ConnectivityResult> testConnectivity(
    String proxyName,
    ConnectivityTarget target, {
    required int timeoutMs,
  }) async {
    testedTargets.add('$proxyName:${target.id}');
    if (target.id == 'x') {
      return const ConnectivityResult(status: ConnectivityStatus.timeout);
    }
    return const ConnectivityResult(status: ConnectivityStatus.ok, delayMs: 88);
  }

  @override
  Future<SpeedTestResult> runSpeedTest(String proxyName) {
    if (speedCompleter case final completer?) {
      return completer.future;
    }
    return Future.value(
      const SpeedTestResult(
        bytes: 25 * 1024 * 1024,
        durationMs: 2000,
        mbps: 104.86,
      ),
    );
  }

  @override
  Future<MultiSourceIpResult> probeIpSource(
    String proxyName,
    String url,
  ) async {
    probedSources.add(url);
    final name = ipSourceNameOf(url);
    if (url.contains('country.is')) {
      return MultiSourceIpResult(
        url: url,
        sourceName: name,
        status: MultiSourceStatus.timeout,
      );
    }
    return MultiSourceIpResult(
      url: url,
      sourceName: name,
      status: MultiSourceStatus.success,
      ip: '203.0.113.88',
      countryCode: 'US',
      isp: 'Home Fiber ISP',
    );
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(const OutboundIpParams(timeout: 0));
    registerFallbackValue(
      const TestDelayParams(proxyName: '', testUrl: '', timeout: 0),
    );
    registerFallbackValue(const SpeedTestParams(url: '', timeout: 0));
  });

  group('resolveProxyChain', () {
    test('resolves nested groups to leaf node (baseline scenario)', () async {
      const groups = [
        Group(
          name: '前置中转组',
          type: GroupType.Selector,
          now: 'AI专用组',
          all: [Proxy(name: 'AI专用组', type: 'Selector')],
        ),
        Group(
          name: 'AI专用组',
          type: GroupType.Selector,
          now: 'US-Leaf',
          all: [Proxy(name: 'US-Leaf', type: 'Trojan')],
        ),
      ];

      final chain = await resolveProxyChain(
        startName: '前置中转组',
        groups: groups,
        lookupDefinition: (name) async => name == 'US-Leaf'
            ? {'name': 'US-Leaf', 'type': 'trojan', 'server': '198.51.100.10'}
            : null,
      );

      expect(chain.incomplete, isFalse);
      expect(chain.hops.map((h) => h.name), ['前置中转组', 'AI专用组', 'US-Leaf']);
      expect(chain.hops[1].groupName, '前置中转组');
      expect(chain.hops[2].groupName, 'AI专用组');
      expect(chain.entryLeaf?.name, 'US-Leaf');
      expect(chain.entryLeaf?.server, '198.51.100.10');
      expect(chain.exitLeaf?.name, 'US-Leaf');
      expect(chain.probeProxyName, 'US-Leaf');
    });

    test(
      'follows dialer-proxy chain to separate entry and exit leaves',
      () async {
        const groups = [
          Group(
            name: 'AI专用组',
            type: GroupType.Selector,
            now: 'US-Exit',
            all: [Proxy(name: 'US-Exit', type: 'Vless')],
          ),
          Group(
            name: '前置中转组',
            type: GroupType.Selector,
            now: 'HK-Relay',
            all: [Proxy(name: 'HK-Relay', type: 'Shadowsocks')],
          ),
        ];

        final definitions = {
          'US-Exit': {
            'name': 'US-Exit',
            'type': 'vless',
            'server': '203.0.113.88',
            'dialer-proxy': '前置中转组',
          },
          'HK-Relay': {
            'name': 'HK-Relay',
            'type': 'ss',
            'server': '198.51.100.10',
          },
        };

        final chain = await resolveProxyChain(
          startName: 'AI专用组',
          groups: groups,
          lookupDefinition: (name) async => definitions[name],
        );

        expect(chain.incomplete, isFalse);
        expect(chain.hops.map((h) => h.name), [
          'AI专用组',
          'US-Exit',
          '前置中转组',
          'HK-Relay',
        ]);
        expect(chain.hops[2].viaDialerProxy, isTrue);
        expect(chain.exitLeaf?.name, 'US-Exit');
        expect(chain.entryLeaf?.name, 'HK-Relay');
        expect(chain.entryLeaf?.server, '198.51.100.10');
        expect(chain.probeProxyName, 'US-Exit');
      },
    );

    test('marks DIRECT and REJECT as terminal hops', () async {
      const groups = [
        Group(
          name: 'Proxy',
          type: GroupType.Selector,
          now: 'DIRECT',
          all: [Proxy(name: 'DIRECT', type: 'Direct')],
        ),
      ];

      final chain = await resolveProxyChain(
        startName: 'Proxy',
        groups: groups,
        lookupDefinition: (_) async => null,
      );

      expect(chain.incomplete, isFalse);
      expect(chain.hops.last.kind, ChainHopKind.terminal);
      expect(chain.hops.last.name, 'DIRECT');
    });

    test(
      'stops on cycle and marks chain incomplete without crashing',
      () async {
        const groups = [
          Group(
            name: 'GroupA',
            type: GroupType.Selector,
            now: 'GroupB',
            all: [Proxy(name: 'GroupB', type: 'Selector')],
          ),
          Group(
            name: 'GroupB',
            type: GroupType.Selector,
            now: 'GroupA',
            all: [Proxy(name: 'GroupA', type: 'Selector')],
          ),
        ];

        final chain = await resolveProxyChain(
          startName: 'GroupA',
          groups: groups,
          lookupDefinition: (_) async => null,
        );

        expect(chain.incomplete, isTrue);
        expect(chain.incompleteReason, ChainIncompleteReason.cycle);
        expect(chain.hops.map((h) => h.name), ['GroupA', 'GroupB']);
      },
    );

    test('stops on missing target and marks chain incomplete', () async {
      const groups = [
        Group(
          name: 'GroupA',
          type: GroupType.Selector,
          now: 'GhostNode',
          all: [],
        ),
      ];

      final chain = await resolveProxyChain(
        startName: 'GroupA',
        groups: groups,
        lookupDefinition: (_) async => null,
      );

      expect(chain.incomplete, isTrue);
      expect(chain.incompleteReason, ChainIncompleteReason.missingTarget);
      expect(chain.hops.map((h) => h.name), ['GroupA']);
    });
  });

  group('evaluateRouteTags & source parsing', () {
    test(
      'detects relay by country or ASN mismatch and classifies exit type',
      () {
        final relayByCountry = evaluateRouteTags(
          entryCountryCode: 'HK',
          entryAsn: 64500,
          exitCountryCode: 'US',
          exitQuality: const IpQuality(
            ip: '203.0.113.1',
            source: IpQualitySource.ipLocate,
            type: IpType.residential,
            asn: 64500,
          ),
        );
        expect(relayByCountry.isRelay, isTrue);
        expect(relayByCountry.exitType, IpType.residential);

        final relayByAsn = evaluateRouteTags(
          entryCountryCode: 'JP',
          entryAsn: 64501,
          exitCountryCode: 'JP',
          exitQuality: const IpQuality(
            ip: '203.0.113.2',
            source: IpQualitySource.ipApiIs,
            type: IpType.hosting,
            asn: 64502,
          ),
        );
        expect(relayByAsn.isRelay, isTrue);
        expect(relayByAsn.exitType, IpType.hosting);

        final directHop = evaluateRouteTags(
          entryCountryCode: 'JP',
          entryAsn: 64501,
          exitCountryCode: 'jp',
          exitQuality: const IpQuality(
            ip: '203.0.113.3',
            source: IpQualitySource.ipApiIs,
            type: IpType.hosting,
            asn: 64501,
          ),
        );
        expect(directHop.isRelay, isFalse);
      },
    );

    test('extracts ISP from multi-source IP payloads', () {
      expect(
        extractSourceIsp(
          'https://www.cloudflare.com/cdn-cgi/trace',
          'ip=203.0.113.1\nloc=US\n',
        ),
        isNull,
      );
      expect(
        extractSourceIsp(
          'https://api.ip.sb/geoip',
          '{"ip":"203.0.113.1","country_code":"US","isp":"Example ISP"}',
        ),
        'Example ISP',
      );
      expect(
        extractSourceIsp(
          'https://ipwho.is',
          '{"ip":"203.0.113.1","country_code":"US","connection":{"isp":"WhoIs Net"}}',
        ),
        'WhoIs Net',
      );
      expect(
        extractSourceIsp(
          'https://api.ipquery.io/?format=json',
          '{"ip":"203.0.113.1","location":{"country_code":"US"},"isp":{"org":"Query Org"}}',
        ),
        'Query Org',
      );
      expect(initialMultiSourceResults(), hasLength(ipInfoSources.length));
    });
  });

  group('NodeInspectorService', () {
    test('handles unknown entry server without throwing', () async {
      final core = _MockCore();
      final service = NodeInspectorService(
        core: CoreController.scoped(core),
        dio: Dio(),
      );
      final data = await service.inspectEntryIp(
        null,
        cancelToken: CancelToken(),
      );
      expect(data.unknown, isTrue);
    });

    test('resolves domain server to IPv4 via injected lookup', () async {
      final core = _MockCore();
      final service = NodeInspectorService(
        core: CoreController.scoped(core),
        dio: Dio(),
        hostLookup: (_) async => [
          InternetAddress('2001:db8::1'),
          InternetAddress('198.51.100.7'),
        ],
      );
      expect(await service.resolveHostToIp('node.example.com'), '198.51.100.7');
      expect(await service.resolveHostToIp('198.51.100.9'), '198.51.100.9');
    });

    test('marks the entry unknown when the hostname cannot resolve', () async {
      final service = NodeInspectorService(
        core: CoreController.scoped(_MockCore()),
        dio: Dio(),
        hostLookup: (_) async => [],
      );

      final result = await service.inspectEntryIp(
        'missing.example.com',
        cancelToken: CancelToken(),
      );

      expect(result.unknown, isTrue);
    });

    test(
      'keeps timeout and failed statuses distinct for each source',
      () async {
        final core = _MockCore();
        final urls = ipInfoSources.keys.take(2).toList();
        when(() => core.outboundIp(any())).thenAnswer((invocation) async {
          final params =
              invocation.positionalArguments.single as OutboundIpParams;
          return OutboundIpResult(
            error: params.urls.single == urls.first
                ? probeErrorTimeout
                : 'failed',
          );
        });
        final service = NodeInspectorService(
          core: CoreController.scoped(core),
          dio: Dio(),
        );

        final timeout = await service.probeIpSource('US-Leaf', urls.first);
        final failure = await service.probeIpSource('US-Leaf', urls.last);

        expect(timeout.status, MultiSourceStatus.timeout);
        expect(failure.status, MultiSourceStatus.failed);
      },
    );

    test(
      'a successful IP quality lookup keeps the inspection active',
      () async {
        final runToken = CancelToken();
        final dio = Dio();
        addTearDown(dio.close);
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              final body = switch (options.uri.host) {
                'ip-api.com' => '{"status":"success","hosting":true}',
                'api.ipquery.io' => '{"location":{"country_code":"HK"}}',
                _ => '',
              };
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: body.isEmpty ? 503 : 200,
                  data: body,
                ),
              );
            },
          ),
        );
        final service = NodeInspectorService(
          core: CoreController.scoped(_MockCore()),
          dio: dio,
        );

        final result = await service.inspectEntryIp(
          '198.51.100.10',
          cancelToken: runToken,
        );

        expect(result.quality?.type, IpType.hosting);
        expect(result.countryCode, 'HK');
        expect(runToken.isCancelled, isFalse);
      },
    );

    test('maps testDelay timeout and ok responses', () async {
      final core = _MockCore();
      when(() => core.testDelay(any())).thenAnswer((invocation) async {
        final params = invocation.positionalArguments.single as TestDelayParams;
        return Delay(
          name: params.proxyName,
          url: params.testUrl,
          value: params.testUrl.contains('google') ? 95 : delayTimedOutValue,
        );
      });
      final service = NodeInspectorService(
        core: CoreController.scoped(core),
        dio: Dio(),
      );

      final ok = await service.testConnectivity(
        'US-Leaf',
        connectivityTargets.first,
        timeoutMs: 5000,
      );
      expect(ok.status, ConnectivityStatus.ok);
      expect(ok.delayMs, 95);

      final timedOut = await service.testConnectivity(
        'US-Leaf',
        connectivityTargets[1],
        timeoutMs: 5000,
      );
      expect(timedOut.status, ConnectivityStatus.timeout);
    });
  });

  group('NodeInspectorView widget', () {
    testWidgets(
      'renders all 7 sections and disables speed test while running',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final core = _MockCore();
        final speedCompleter = Completer<SpeedTestResult>();
        final fakeService = _FakeInspectorService(
          core: CoreController.scoped(core),
          dio: Dio(),
          definitions: const {
            'US-Leaf': {
              'name': 'US-Leaf',
              'type': 'trojan',
              'server': 'hk-entry.example.com',
            },
          },
          speedCompleter: speedCompleter,
        );

        const groups = [
          Group(
            name: '前置中转组',
            type: GroupType.Selector,
            now: 'AI专用组',
            all: [Proxy(name: 'AI专用组', type: 'Selector')],
          ),
          Group(
            name: 'AI专用组',
            type: GroupType.Selector,
            now: 'US-Leaf',
            all: [Proxy(name: 'US-Leaf', type: 'Trojan')],
          ),
        ];

        await tester.pumpWidget(
          TestApp(
            locale: const Locale('zh'),
            overrides: [
              profilesProvider.overrideWithValue(const []),
              coreHandlerProvider.overrideWithValue(
                CoreController.scoped(core),
              ),
              groupsProvider.overrideWithBuild((_, _) => groups),
              serviceStatusProvider.overrideWithBuild(
                (_, _) => const RoutedProbeState({
                  ServiceTarget.google: ProbeEntry(
                    phase: ProbePhase.fresh,
                    value: ServiceCheck(
                      ServiceProbeStatus.available,
                      delay: 120,
                      region: 'US',
                    ),
                  ),
                }),
              ),
            ],
            child: NodeInspectorView(
              initialTarget: '前置中转组',
              service: fakeService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('节点体检'), findsOneWidget);
        expect(find.text('链路还原'), findsOneWidget);
        expect(find.text('前置中转组'), findsWidgets);
        expect(find.text('AI专用组'), findsWidgets);
        expect(find.text('US-Leaf'), findsWidgets);

        expect(find.text('入口 IP'), findsOneWidget);
        expect(find.text('198.51.100.10'), findsOneWidget);
        expect(find.text('Entry Transit Co'), findsOneWidget);

        expect(find.text('落地 IP'), findsOneWidget);
        expect(find.text('203.0.113.88'), findsWidgets);
        expect(find.text('组织'), findsOneWidget);
        expect(find.text('Example Fiber Network'), findsOneWidget);
        expect(find.text('运营商'), findsNWidgets(2));
        expect(find.text('Home Fiber ISP'), findsWidgets);
        expect(find.text('AS64502'), findsOneWidget);
        expect(find.text('128 ms'), findsOneWidget);
        expect(find.text('中转'), findsWidgets);
        expect(find.text('家宽'), findsWidgets);

        expect(find.text('连通性测试'), findsOneWidget);
        expect(find.text('Google'), findsOneWidget);
        expect(find.text('GitHub'), findsOneWidget);
        expect(find.text('YouTube'), findsOneWidget);
        expect(find.text('X'), findsOneWidget);
        expect(find.text('OpenAI'), findsOneWidget);
        expect(find.text('Google · US'), findsNothing);

        await tester.scrollUntilVisible(
          find.text('开始测速'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('开始测速'));
        await tester.pump();

        expect(find.text('测速中…'), findsOneWidget);

        speedCompleter.complete(
          const SpeedTestResult(
            bytes: 10 * 1024 * 1024,
            durationMs: 2000,
            mbps: 41.94,
            incomplete: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('41.94'), findsOneWidget);
        expect(find.text('10.00 MB'), findsOneWidget);
        expect(find.text('2.00 s'), findsOneWidget);
        expect(find.text('未完成'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('IP 全能查'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Cloudflare'), findsOneWidget);
        expect(find.text('ipinfo.io'), findsOneWidget);
        expect(fakeService.probedSources, hasLength(ipInfoSources.length));
      },
    );

    testWidgets('shows unknown entry and switches target via picker', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final core = _MockCore();
      final fakeService = _FakeInspectorService(
        core: CoreController.scoped(core),
        dio: Dio(),
        definitions: const {},
      );
      const groups = [
        Group(
          name: 'Proxy',
          type: GroupType.Selector,
          now: 'Provider-Node',
          all: [
            Proxy(name: 'Provider-Node', type: 'Trojan'),
            Proxy(name: 'Backup-Node', type: 'VMess'),
          ],
        ),
      ];

      await tester.pumpWidget(
        TestApp(
          locale: const Locale('zh'),
          overrides: [
            profilesProvider.overrideWithValue(const []),
            coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
            groupsProvider.overrideWithBuild((_, _) => groups),
            serviceStatusProvider.overrideWithBuild(
              (_, _) => const RoutedProbeState({}),
            ),
          ],
          child: NodeInspectorView(
            initialTarget: 'Proxy',
            service: fakeService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('入口未知'), findsOneWidget);
      expect(find.text('落地 IP'), findsOneWidget);

      await tester.tap(find.text('切换检测对象'));
      await tester.pumpAndSettle();

      expect(find.text('当前出站'), findsOneWidget);
      expect(find.text('Backup-Node'), findsOneWidget);

      await tester.tap(find.text('Backup-Node'));
      await tester.pumpAndSettle();

      expect(find.text('Backup-Node'), findsWidgets);
    });
  });
}
