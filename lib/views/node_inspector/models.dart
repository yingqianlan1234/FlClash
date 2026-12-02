import 'dart:convert';

import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';

const speedTestUrl = 'https://speed.cloudflare.com/__down?bytes=25000000';
const speedTestTimeoutMs = 30000;

const _terminalOutbounds = {'DIRECT', 'REJECT', 'REJECT-DROP', 'PASS'};

enum ChainHopKind { group, leaf, terminal }

enum ChainIncompleteReason { cycle, missingTarget, emptySelection }

class ChainHop {
  const ChainHop({
    required this.name,
    required this.type,
    required this.kind,
    this.groupName,
    this.viaDialerProxy = false,
    this.server,
    this.dialerProxy,
  });

  final String name;
  final String type;
  final ChainHopKind kind;
  final String? groupName;
  final bool viaDialerProxy;
  final String? server;
  final String? dialerProxy;
}

class ResolvedChain {
  const ResolvedChain({
    required this.hops,
    this.incomplete = false,
    this.incompleteReason,
  });

  final List<ChainHop> hops;
  final bool incomplete;
  final ChainIncompleteReason? incompleteReason;

  ChainHop? get exitLeaf {
    for (final hop in hops) {
      if (hop.kind == ChainHopKind.leaf) {
        return hop;
      }
    }
    return null;
  }

  ChainHop? get entryLeaf {
    if (incomplete) {
      return null;
    }
    for (var i = hops.length - 1; i >= 0; i--) {
      if (hops[i].kind == ChainHopKind.leaf) {
        return hops[i];
      }
    }
    return null;
  }

  String? get probeProxyName {
    if (exitLeaf case final leaf?) {
      return leaf.name;
    }
    if (hops.isNotEmpty) {
      return hops.last.name;
    }
    return null;
  }
}

typedef ProxyDefinitionLookup =
    Future<Map<String, dynamic>?> Function(String name);

Future<ResolvedChain> resolveProxyChain({
  required String startName,
  required List<Group> groups,
  required ProxyDefinitionLookup lookupDefinition,
}) async {
  if (startName.isEmpty) {
    return const ResolvedChain(
      hops: [],
      incomplete: true,
      incompleteReason: ChainIncompleteReason.emptySelection,
    );
  }

  final groupsByName = {for (final group in groups) group.name: group};
  final proxiesByName = <String, Proxy>{
    for (final group in groups)
      for (final proxy in group.all) proxy.name: proxy,
  };

  final hops = <ChainHop>[];
  final visited = <String>{};
  var current = startName;
  String? parentGroup;
  var viaDialerProxy = false;

  while (true) {
    if (current.isEmpty) {
      return ResolvedChain(
        hops: hops,
        incomplete: true,
        incompleteReason: ChainIncompleteReason.emptySelection,
      );
    }
    if (!visited.add(current)) {
      return ResolvedChain(
        hops: hops,
        incomplete: true,
        incompleteReason: ChainIncompleteReason.cycle,
      );
    }
    if (_terminalOutbounds.contains(current)) {
      hops.add(
        ChainHop(
          name: current,
          type: current,
          kind: ChainHopKind.terminal,
          groupName: parentGroup,
          viaDialerProxy: viaDialerProxy,
        ),
      );
      return ResolvedChain(hops: hops);
    }

    final group = groupsByName[current];
    if (group != null) {
      hops.add(
        ChainHop(
          name: group.name,
          type: group.type.name,
          kind: ChainHopKind.group,
          groupName: parentGroup,
          viaDialerProxy: viaDialerProxy,
        ),
      );
      final next = group.realNow;
      if (next.isEmpty) {
        return ResolvedChain(
          hops: hops,
          incomplete: true,
          incompleteReason: ChainIncompleteReason.emptySelection,
        );
      }
      parentGroup = group.name;
      current = next;
      viaDialerProxy = false;
      continue;
    }

    final proxy = proxiesByName[current];
    Map<String, dynamic>? definition;
    try {
      definition = await lookupDefinition(current);
    } catch (_) {
      definition = null;
    }
    if (proxy == null && definition == null) {
      return ResolvedChain(
        hops: hops,
        incomplete: true,
        incompleteReason: ChainIncompleteReason.missingTarget,
      );
    }

    final rawServer = definition?['server']?.toString().trim();
    final server = rawServer != null && rawServer.isNotEmpty ? rawServer : null;
    final rawDialer = definition?['dialer-proxy']?.toString().trim();
    final dialerProxy = rawDialer != null && rawDialer.isNotEmpty
        ? rawDialer
        : null;
    final type = proxy?.type ?? definition?['type']?.toString() ?? '';

    hops.add(
      ChainHop(
        name: current,
        type: type,
        kind: ChainHopKind.leaf,
        groupName: parentGroup,
        viaDialerProxy: viaDialerProxy,
        server: server,
        dialerProxy: dialerProxy,
      ),
    );

    if (dialerProxy != null) {
      parentGroup = null;
      current = dialerProxy;
      viaDialerProxy = true;
      continue;
    }
    return ResolvedChain(hops: hops);
  }
}

class EntryIpData {
  const EntryIpData({
    required this.server,
    this.resolvedIp,
    this.countryCode,
    this.quality,
    this.unknown = false,
  });

  final String server;
  final String? resolvedIp;
  final String? countryCode;
  final IpQuality? quality;
  final bool unknown;

  String get displayIp => resolvedIp ?? server;
}

class ExitIpData {
  const ExitIpData({
    this.info,
    this.quality,
    this.latencyMs,
    this.chains = const [],
    this.failed = false,
  });

  final IpInfo? info;
  final IpQuality? quality;
  final int? latencyMs;
  final List<String> chains;
  final bool failed;
}

class RouteTags {
  const RouteTags({required this.isRelay, this.exitType});

  final bool isRelay;
  final IpType? exitType;
}

RouteTags evaluateRouteTags({
  String? entryCountryCode,
  int? entryAsn,
  String? exitCountryCode,
  IpQuality? exitQuality,
}) {
  final entryCc = entryCountryCode?.trim().toUpperCase();
  final exitCc = exitCountryCode?.trim().toUpperCase();
  final countryDiffers =
      entryCc != null &&
      entryCc.isNotEmpty &&
      exitCc != null &&
      exitCc.isNotEmpty &&
      entryCc != exitCc;
  final exitAsn = exitQuality?.asn;
  final asnDiffers = entryAsn != null && exitAsn != null && entryAsn != exitAsn;
  return RouteTags(
    isRelay: countryDiffers || asnDiffers,
    exitType: exitQuality?.type,
  );
}

class ConnectivityTarget {
  const ConnectivityTarget({
    required this.id,
    required this.label,
    required this.url,
  });

  final String id;
  final String label;
  final String url;
}

const connectivityTargets = [
  ConnectivityTarget(
    id: 'google',
    label: 'Google',
    url: 'https://www.google.com/generate_204',
  ),
  ConnectivityTarget(id: 'github', label: 'GitHub', url: 'https://github.com'),
  ConnectivityTarget(
    id: 'youtube',
    label: 'YouTube',
    url: 'https://www.youtube.com/generate_204',
  ),
  ConnectivityTarget(id: 'x', label: 'X', url: 'https://x.com'),
  ConnectivityTarget(id: 'openai', label: 'OpenAI', url: 'https://chatgpt.com'),
];

enum ConnectivityStatus { idle, testing, ok, timeout, failed }

class ConnectivityResult {
  const ConnectivityResult({
    this.status = ConnectivityStatus.idle,
    this.delayMs,
  });

  final ConnectivityStatus status;
  final int? delayMs;
}

enum MultiSourceStatus { idle, loading, success, timeout, failed }

class MultiSourceIpResult {
  const MultiSourceIpResult({
    required this.url,
    required this.sourceName,
    this.status = MultiSourceStatus.idle,
    this.ip,
    this.countryCode,
    this.isp,
  });

  final String url;
  final String sourceName;
  final MultiSourceStatus status;
  final String? ip;
  final String? countryCode;
  final String? isp;
}

const _sourceDisplayNames = {
  'https://www.cloudflare.com/cdn-cgi/trace': 'Cloudflare',
  'https://api.ip.sb/geoip': 'ip.sb',
  'https://ipinfo.io/json': 'ipinfo.io',
  'https://ipwho.is': 'ipwho.is',
  'https://get.geojs.io/v1/ip/geo.json': 'GeoJS',
  'https://api.country.is': 'country.is',
  'https://api.ipquery.io/?format=json': 'ipquery.io',
  'https://ident.me/json': 'ident.me',
};

String ipSourceNameOf(String url) {
  if (_sourceDisplayNames[url] case final name?) {
    return name;
  }
  return Uri.tryParse(url)?.host ?? url;
}

String? extractSourceIsp(String url, String body) {
  if (body.isEmpty || url.contains('cloudflare.com/cdn-cgi/trace')) {
    return null;
  }
  try {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    return _nonEmpty(decoded['isp']) ??
        _nonEmpty(decoded['organization']) ??
        _nonEmpty(decoded['organization_name']) ??
        _nonEmpty(decoded['org']) ??
        _nonEmpty(decoded['aso']) ??
        _nestedText(decoded['connection'], const ['isp', 'org']) ??
        _nestedText(decoded['isp'], const ['isp', 'org']);
  } on FormatException {
    return null;
  }
}

String? _nestedText(Object? raw, List<String> keys) {
  if (raw is! Map) {
    return null;
  }
  for (final key in keys) {
    if (_nonEmpty(raw[key]) case final text?) {
      return text;
    }
  }
  return null;
}

String? _nonEmpty(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}

List<MultiSourceIpResult> initialMultiSourceResults() => [
  for (final url in ipInfoSources.keys)
    MultiSourceIpResult(url: url, sourceName: ipSourceNameOf(url)),
];
