import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/ip_quality.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/models/models.dart';

import 'models.dart';

typedef HostLookup = Future<List<InternetAddress>> Function(String host);

class NodeInspectorService {
  NodeInspectorService({
    required this.core,
    required this.dio,
    HostLookup? hostLookup,
  }) : _hostLookup = hostLookup ?? InternetAddress.lookup;

  final CoreController core;
  final Dio dio;
  final HostLookup _hostLookup;

  Future<Map<String, dynamic>?> getProxyDefinition(String name) async {
    try {
      return await core.getProxyDefinition(name);
    } catch (_) {
      return null;
    }
  }

  Future<String?> resolveHostToIp(String server) async {
    final normalized = server.trim();
    if (normalized.isEmpty) {
      return null;
    }
    final stripped = normalized.startsWith('[') && normalized.endsWith(']')
        ? normalized.substring(1, normalized.length - 1)
        : normalized;
    if (InternetAddress.tryParse(stripped) != null) {
      return stripped;
    }
    try {
      final addresses = await _hostLookup(
        stripped,
      ).timeout(const Duration(seconds: 5));
      for (final addr in addresses) {
        if (addr.type == InternetAddressType.IPv4) {
          return addr.address;
        }
      }
      return addresses.firstOrNull?.address;
    } catch (_) {
      return null;
    }
  }

  Future<String?> lookupCountryForIp(
    String ip, {
    required CancelToken cancelToken,
  }) async {
    final endpoints = [
      'https://api.ipquery.io/$ip?format=json',
      'https://ipwho.is/$ip',
    ];
    for (final url in endpoints) {
      if (cancelToken.isCancelled) {
        return null;
      }
      try {
        final response = await dio.get<String>(
          url,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.plain,
            connectTimeout: const Duration(seconds: 6),
            receiveTimeout: const Duration(seconds: 6),
            validateStatus: (_) => true,
          ),
        );
        if (response.statusCode != HttpStatus.ok || response.data == null) {
          continue;
        }
        final decoded = jsonDecode(response.data!);
        if (decoded is! Map<String, dynamic>) {
          continue;
        }
        final location = decoded['location'];
        final code = switch (decoded) {
          {'country_code': final String cc} when cc.isNotEmpty => cc,
          _ when location is Map && location['country_code'] is String =>
            location['country_code'] as String,
          _ => null,
        };
        if (code != null && code.isNotEmpty) {
          return code.toUpperCase();
        }
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<EntryIpData> inspectEntryIp(
    String? server, {
    required CancelToken cancelToken,
  }) async {
    if (server == null || server.trim().isEmpty) {
      return const EntryIpData(server: '', unknown: true);
    }
    final resolvedIp = await resolveHostToIp(server);
    if (resolvedIp == null || cancelToken.isCancelled) {
      return EntryIpData(server: server, unknown: true);
    }
    final qualityFuture = _lookupQuality(resolvedIp, cancelToken);
    final countryFuture = lookupCountryForIp(
      resolvedIp,
      cancelToken: cancelToken,
    );
    final (quality, countryCode) = await (qualityFuture, countryFuture).wait;
    return EntryIpData(
      server: server,
      resolvedIp: resolvedIp,
      countryCode: countryCode,
      quality: quality,
    );
  }

  Future<ExitIpData> inspectExitIp(
    String proxyName, {
    required CancelToken cancelToken,
  }) async {
    final stopwatch = Stopwatch()..start();
    try {
      final result = await lookupOutboundIp(core, proxyName);
      stopwatch.stop();
      final info = parseOutboundIp(result);
      if (info == null || cancelToken.isCancelled) {
        return ExitIpData(
          latencyMs: stopwatch.elapsedMilliseconds,
          chains: result.chains,
          failed: true,
        );
      }
      final quality = await _lookupQuality(info.ip, cancelToken);
      return ExitIpData(
        info: info,
        quality: quality,
        latencyMs: stopwatch.elapsedMilliseconds,
        chains: result.chains,
      );
    } catch (_) {
      stopwatch.stop();
      return const ExitIpData(failed: true);
    }
  }

  Future<IpQuality?> _lookupQuality(String ip, CancelToken runToken) async {
    if (runToken.isCancelled) {
      return null;
    }
    // The quality lookup cancels its token when a source wins.
    final token = CancelToken();
    unawaited(runToken.whenCancel.then((_) => token.cancel()));
    try {
      return await lookupIpQuality(dio, ip, cancelToken: token);
    } catch (_) {
      return null;
    } finally {
      if (!token.isCancelled) {
        token.cancel();
      }
    }
  }

  Future<ConnectivityResult> testConnectivity(
    String proxyName,
    ConnectivityTarget target, {
    required int timeoutMs,
  }) async {
    try {
      final delay = await core.testDelay(
        TestDelayParams(
          proxyName: proxyName,
          testUrl: target.url,
          timeout: timeoutMs,
        ),
      );
      final value = delay.value;
      if (value != null && value > 0) {
        return ConnectivityResult(
          status: ConnectivityStatus.ok,
          delayMs: value,
        );
      }
      if (value == delayTimedOutValue) {
        return const ConnectivityResult(status: ConnectivityStatus.timeout);
      }
      return const ConnectivityResult(status: ConnectivityStatus.failed);
    } on TimeoutException {
      return const ConnectivityResult(status: ConnectivityStatus.timeout);
    } catch (_) {
      return const ConnectivityResult(status: ConnectivityStatus.failed);
    }
  }

  Future<SpeedTestResult> runSpeedTest(String proxyName) async {
    return core.speedTest(
      SpeedTestParams(
        proxyName: proxyName,
        url: speedTestUrl,
        timeout: speedTestTimeoutMs,
      ),
    );
  }

  Future<MultiSourceIpResult> probeIpSource(
    String proxyName,
    String url,
  ) async {
    final name = ipSourceNameOf(url);
    try {
      final result = await core.outboundIp(
        OutboundIpParams(
          proxyName: proxyName,
          urls: [url],
          timeout: outboundIpTimeoutDuration.inMilliseconds,
        ),
      );
      if (result.error == probeErrorTimeout) {
        return MultiSourceIpResult(
          url: url,
          sourceName: name,
          status: MultiSourceStatus.timeout,
        );
      }
      final info = parseOutboundIp(result);
      if (info == null) {
        return MultiSourceIpResult(
          url: url,
          sourceName: name,
          status: MultiSourceStatus.failed,
        );
      }
      return MultiSourceIpResult(
        url: url,
        sourceName: name,
        status: MultiSourceStatus.success,
        ip: info.ip,
        countryCode: info.countryCode,
        isp: extractSourceIsp(url, result.body),
      );
    } on TimeoutException {
      return MultiSourceIpResult(
        url: url,
        sourceName: name,
        status: MultiSourceStatus.timeout,
      );
    } catch (_) {
      return MultiSourceIpResult(
        url: url,
        sourceName: name,
        status: MultiSourceStatus.failed,
      );
    }
  }
}
