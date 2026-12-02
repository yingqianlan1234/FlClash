import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/routed_probe.dart';
import 'package:fl_clash/providers/service_status.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'inspector_service.dart';
import 'models.dart';
import 'target_picker.dart';
import 'widgets.dart';

class NodeInspectorView extends ConsumerStatefulWidget {
  const NodeInspectorView({
    super.key,
    this.initialTarget = routedOutbound,
    @visibleForTesting this.service,
  });

  final String initialTarget;

  @visibleForTesting
  final NodeInspectorService? service;

  @override
  ConsumerState<NodeInspectorView> createState() => _NodeInspectorViewState();
}

class _NodeInspectorViewState extends ConsumerState<NodeInspectorView> {
  late final ScrollController _scrollController;
  late String _target = widget.initialTarget;
  CancelToken _cancelToken = CancelToken();
  var _runId = 0;

  ResolvedChain? _chain;
  var _chainLoading = false;

  EntryIpData? _entryData;
  var _entryLoading = false;

  ExitIpData? _exitData;
  var _exitLoading = false;

  Map<String, ConnectivityResult> _connectivity = {
    for (final target in connectivityTargets)
      target.id: const ConnectivityResult(),
  };
  var _connectivityTestingAll = false;

  SpeedTestResult? _speedResult;
  String? _speedError;
  var _speedTesting = false;

  List<MultiSourceIpResult> _multiSources = initialMultiSourceResults();
  var _multiSourceLoading = false;

  late final NodeInspectorService _service =
      widget.service ??
      NodeInspectorService(
        core: ref.read(coreHandlerProvider),
        dio: request.dio,
      );

  @override
  void initState() {
    super.initState();
    _scrollController = sheetScrollController(context);
    unawaited(_inspectAll());
  }

  @override
  void dispose() {
    _cancelToken.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  bool _isActive(int runId) => mounted && _runId == runId;

  bool get _probesReady => !_chainLoading;

  String _outboundProxyForRequest() {
    if (_target == routedOutbound) {
      return ref.read(routeTrackerProvider).proxied
          ? routedOutbound
          : directOutbound;
    }
    return _chain?.probeProxyName ?? _target;
  }

  String? get _leafProxyForProbe => switch (_chain) {
    final chain? when !chain.incomplete => chain.probeProxyName,
    _ => null,
  };

  Future<void> _inspectAll() async {
    _cancelToken.cancel();
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;
    final runId = ++_runId;

    setState(() {
      _chain = null;
      _chainLoading = true;
      _entryData = null;
      _entryLoading = true;
      _exitData = null;
      _exitLoading = true;
      _speedResult = null;
      _speedError = null;
      _connectivity = {
        for (final target in connectivityTargets)
          target.id: const ConnectivityResult(),
      };
      _connectivityTestingAll = false;
      _multiSourceLoading = false;
      _multiSources = initialMultiSourceResults();
    });

    final target = _target;
    final routed = target == routedOutbound;
    final outbound = _outboundProxyForRequest();
    final exitResult = routed
        ? await _service.inspectExitIp(outbound, cancelToken: cancelToken)
        : null;
    if (!_isActive(runId)) {
      return;
    }
    final resolved = await resolveProxyChain(
      startName: routed ? exitResult?.chains.lastOrNull ?? outbound : target,
      groups: ref.read(groupsProvider),
      lookupDefinition: (name) =>
          _isActive(runId) ? _service.getProxyDefinition(name) : Future.value(),
    );
    if (!_isActive(runId)) {
      return;
    }
    setState(() {
      _chain = resolved;
      _chainLoading = false;
    });

    await Future.wait([
      _loadEntryIp(resolved.entryLeaf?.server, cancelToken, runId),
      _loadExitIp(exitResult, cancelToken, runId),
      _testAllConnectivity(),
      _checkAllMultiSources(),
    ]);
  }

  Future<void> _loadEntryIp(
    String? server,
    CancelToken cancelToken,
    int runId,
  ) async {
    final result = await _service.inspectEntryIp(
      server,
      cancelToken: cancelToken,
    );
    if (_isActive(runId)) {
      setState(() {
        _entryData = result;
        _entryLoading = false;
      });
    }
  }

  Future<void> _loadExitIp(
    ExitIpData? previous,
    CancelToken cancelToken,
    int runId,
  ) async {
    final result =
        previous ??
        await _service.inspectExitIp(
          _outboundProxyForRequest(),
          cancelToken: cancelToken,
        );
    if (_isActive(runId)) {
      setState(() {
        _exitData = result;
        _exitLoading = false;
      });
    }
  }

  Future<void> _testAllConnectivity() async {
    final activeRun = _runId;
    final proxyName = _leafProxyForProbe;
    if (proxyName == null || !_probesReady) {
      return;
    }
    if (_connectivityTestingAll ||
        _connectivity.values.any(
          (item) => item.status == ConnectivityStatus.testing,
        )) {
      return;
    }
    final timeoutMs = ref.read(appSettingProvider).delayTestTimeout;
    setState(() {
      _connectivityTestingAll = true;
      _connectivity = {
        for (final target in connectivityTargets)
          target.id: const ConnectivityResult(
            status: ConnectivityStatus.testing,
          ),
      };
    });
    try {
      await Future.wait(
        connectivityTargets.map((target) async {
          final result = await _service.testConnectivity(
            proxyName,
            target,
            timeoutMs: timeoutMs,
          );
          if (!_isActive(activeRun)) {
            return;
          }
          setState(() {
            _connectivity = {..._connectivity, target.id: result};
          });
        }),
      );
    } finally {
      if (_isActive(activeRun)) {
        setState(() => _connectivityTestingAll = false);
      }
    }
  }

  Future<void> _testSingleConnectivity(ConnectivityTarget target) async {
    final activeRun = _runId;
    final proxyName = _leafProxyForProbe;
    if (proxyName == null ||
        !_probesReady ||
        _connectivity[target.id]?.status == ConnectivityStatus.testing) {
      return;
    }
    final timeoutMs = ref.read(appSettingProvider).delayTestTimeout;
    setState(() {
      _connectivity = {
        ..._connectivity,
        target.id: const ConnectivityResult(status: ConnectivityStatus.testing),
      };
    });
    final result = await _service.testConnectivity(
      proxyName,
      target,
      timeoutMs: timeoutMs,
    );
    if (!_isActive(activeRun)) {
      return;
    }
    setState(() {
      _connectivity = {..._connectivity, target.id: result};
    });
  }

  Future<void> _runSpeedTest() async {
    if (_speedTesting || !_probesReady) {
      return;
    }
    final activeRun = _runId;
    final proxyName = _outboundProxyForRequest();
    setState(() {
      _speedTesting = true;
      _speedResult = null;
      _speedError = null;
    });
    try {
      final result = await _service.runSpeedTest(proxyName);
      if (!_isActive(activeRun)) {
        return;
      }
      setState(() {
        _speedResult = result;
        _speedError = result.bytes == 0 ? result.error : null;
      });
    } on TimeoutException {
      if (!_isActive(activeRun)) {
        return;
      }
      setState(() => _speedError = probeErrorTimeout);
    } catch (_) {
      if (!_isActive(activeRun)) {
        return;
      }
      setState(() => _speedError = 'failed');
    } finally {
      if (mounted) {
        setState(() => _speedTesting = false);
      }
    }
  }

  Future<void> _checkAllMultiSources() async {
    if (_multiSourceLoading || !_probesReady) {
      return;
    }
    final activeRun = _runId;
    final proxyName = _outboundProxyForRequest();
    final urls = ipInfoSources.keys.toList();
    setState(() {
      _multiSourceLoading = true;
      _multiSources = [
        for (final url in urls)
          MultiSourceIpResult(
            url: url,
            sourceName: ipSourceNameOf(url),
            status: MultiSourceStatus.loading,
          ),
      ];
    });
    final pool = TaskPool(4);
    try {
      await Future.wait([
        for (var i = 0; i < urls.length; i++)
          pool.run(() async {
            if (!_isActive(activeRun)) {
              return;
            }
            final result = await _service.probeIpSource(proxyName, urls[i]);
            if (!_isActive(activeRun)) {
              return;
            }
            setState(() {
              final next = List<MultiSourceIpResult>.of(_multiSources);
              next[i] = result;
              _multiSources = next;
            });
          }),
      ]);
    } finally {
      if (_isActive(activeRun)) {
        setState(() => _multiSourceLoading = false);
      }
    }
  }

  Future<void> _pickTarget() async {
    final chosen = await showNodeInspectorTargetPicker(
      context,
      currentTarget: _target,
    );
    if (!mounted || chosen == null || chosen == _target) {
      return;
    }
    setState(() => _target = chosen);
    unawaited(_inspectAll());
  }

  @override
  Widget build(BuildContext context) {
    final localizations = context.appLocalizations;
    final cachedServices = _target == routedOutbound
        ? ref.watch(serviceStatusProvider)
        : const RoutedProbeState<ServiceTarget, ServiceCheck>({});
    final connectivityAvailable = _probesReady && _leafProxyForProbe != null;
    final testingConnectivity = _connectivity.values.any(
      (item) => item.status == ConnectivityStatus.testing,
    );
    final routeTags = evaluateRouteTags(
      entryCountryCode: _entryData?.countryCode,
      entryAsn: _entryData?.quality?.asn,
      exitCountryCode: _exitData?.info?.countryCode,
      exitQuality: _exitData?.quality,
    );
    final sections = [
      InspectorTargetCard(
        target: _target,
        resolvedLeafName:
            _chain?.exitLeaf?.name ?? _chain?.hops.lastOrNull?.name,
        routeTags: routeTags,
        onPickTarget: _pickTarget,
      ),
      ChainSectionCard(chain: _chain, loading: _chainLoading),
      EntryExitSection(
        entryData: _entryData,
        entryLoading: _entryLoading,
        exitData: _exitData,
        exitLoading: _exitLoading,
        routeTags: routeTags,
      ),
      ConnectivitySectionCard(
        results: _connectivity,
        testingAll: _connectivityTestingAll,
        onTestAll: connectivityAvailable && !testingConnectivity
            ? () => unawaited(_testAllConnectivity())
            : null,
        onTestSingle: connectivityAvailable && !_connectivityTestingAll
            ? (target) => unawaited(_testSingleConnectivity(target))
            : null,
        cachedServices: cachedServices,
      ),
      SpeedTestSectionCard(
        testing: _speedTesting,
        result: _speedResult,
        error: _speedError,
        onStart: _probesReady ? () => unawaited(_runSpeedTest()) : null,
      ),
      MultiSourceIpSectionCard(
        results: _multiSources,
        loading: _multiSourceLoading,
        onCheckAll: _probesReady
            ? () => unawaited(_checkAllMultiSources())
            : null,
      ),
    ];

    return Scaffold(
      title: localizations.nodeInspector,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: localizations.retry,
          isLoading: _chainLoading || _exitLoading,
          onPressed: () => unawaited(_inspectAll()),
        ),
      ],
      body: Builder(
        builder: (context) => PrismListView(
          controller: _scrollController,
          itemCount: sections.length,
          gap: 12,
          padding: context.listInsets.page(
            top: context.contentTopPadding + 8,
            bottom: 24 + context.bottomInset,
          ),
          itemBuilder: (_, index) => sections[index],
        ),
      ),
    );
  }
}
