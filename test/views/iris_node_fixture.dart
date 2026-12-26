part of 'iris_nodes_test.dart';

class _StubProxiesAction extends ProxiesAction {
  final List<String> testedGroups = [];
  final List<List<String>> testedBatches = [];
  final List<(String, String)> proxyChanges = [];
  final singles = <String>[];
  @override
  Future<void> proxyDelayTest(Proxy proxy, [String? testUrl]) async {
    singles.add(proxy.name);
  }

  @override
  Future<void> delayTestPageGroup(
    String groupName, {
    bool matchSearch = true,
  }) async {
    testedGroups.add(groupName);
  }

  @override
  Future<void> delayTest(List<Proxy> proxies, [String? testUrl]) async {
    testedBatches.add([for (final p in proxies) p.name]);
  }

  @override
  void changeProxyDebounce(String groupName, String proxyName) {
    proxyChanges.add((groupName, proxyName));
    ref
        .read(profilesActionProvider.notifier)
        .updateCurrentSelectedMap(groupName, proxyName);
  }
}

class _StubOutboundIpProbe extends OutboundIpProbe {
  _StubOutboundIpProbe([this._initial = const RoutedProbeState()]);

  final RoutedProbeState<String, IpInfo> _initial;
  final List<List<String>> refreshed = [];

  @override
  RoutedProbeState<String, IpInfo> build() => _initial;

  @override
  void refresh(Iterable<String> targets) {
    refreshed.add(targets.toList());
  }

  void setEntries(Map<String, ProbeEntry<IpInfo>> entries) {
    state = RoutedProbeState<String, IpInfo>(entries);
  }
}

final defaultGroups = [
  const Group(
    name: '🖥️ 日常使用',
    type: GroupType.Fallback,
    hidden: false,
    now: '🇸🇬 新加坡 aws 1Gbps',
    all: [
      Proxy(name: '备用连接', type: 'Smart'),
      Proxy(name: '🇭🇰 香港 伪装住宅', type: 'Vless'),
      Proxy(name: '🇯🇵 东京 aws 1Gbps', type: 'AnyTLS'),
      Proxy(name: '🇸🇬 新加坡 aws 1Gbps', type: 'AnyTLS'),
    ],
  ),
  const Group(
    name: '🏡 静态住宅IP',
    type: GroupType.Selector,
    hidden: false,
    now: '🇸🇬 原生住宅',
    all: [
      Proxy(name: '🇸🇬 原生住宅', type: 'Vless'),
      Proxy(name: '🇺🇸 洛杉矶 家宽', type: 'Vless'),
    ],
  ),
  const Group(
    name: '📨 Telegram',
    type: GroupType.Selector,
    hidden: false,
    now: '🇸🇬 新加坡 aws 1Gbps',
    all: [Proxy(name: '🇸🇬 新加坡 aws 1Gbps', type: 'AnyTLS')],
  ),
];

Future<(ProviderContainer, _StubProxiesAction, _StubOutboundIpProbe)> pumpNodes(
  WidgetTester tester, {
  _CloseCounter? close,
  double? textScale,
  Locale? locale,
  Size size = const Size(1280, 860),
  Brightness brightness = Brightness.light,
  Map<String, String> selectedMap = const {'🖥️ 日常使用': '🇸🇬 新加坡 aws 1Gbps'},
  Set<String> unfoldSet = const {'🖥️ 日常使用'},
  List<Group>? groups,
  DelayMap delayMap = const {},
  bool hideTimeoutProxies = false,
  RoutedProbeState<String, IpInfo> initialProbeState = const RoutedProbeState(),
  Map<String, IpQuality> ipQualities = const {},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final effectiveGroups = groups ?? defaultGroups;
  final action = _StubProxiesAction();
  final ipProbe = _StubOutboundIpProbe(initialProbeState);
  final profile = Profile.normal().copyWith(
    currentGroupName: effectiveGroups.first.name,
    selectedMap: selectedMap,
    unfoldSet: unfoldSet,
  );
  final container = ProviderContainer(
    overrides: [
      if (close != null) ...[
        systemActionProvider.overrideWith(() => close),
        shownPageLabelProvider.overrideWith((_) => PageLabel.proxies),
      ],
      initProvider.overrideWithBuild((_, _) => true),
      viewSizeProvider.overrideWithBuild((_, _) => size),
      profilesProvider.overrideWith(() => TestProfiles([profile])),
      currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
      groupsProvider.overrideWithValue(effectiveGroups),
      currentGroupsStateProvider.overrideWithValue(
        GroupsState(value: effectiveGroups),
      ),
      proxiesStyleSettingProvider.overrideWithBuild(
        (_, _) => ProxiesStyleProps(hideTimeoutProxies: hideTimeoutProxies),
      ),
      delayDataSourceProvider.overrideWithBuild((_, _) => delayMap),
      proxiesActionProvider.overrideWith(() => action),
      outboundIpProbeProvider.overrideWith(() => ipProbe),
      for (final entry in ipQualities.entries)
        ipQualityProvider(entry.key).overrideWith((_) async => entry.value),
    ],
  );
  addTearDown(container.dispose);
  globalState.container = container;

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TestApp(
        locale: locale,
        homeBuilder: (child) => textScale == null
            ? child
            : Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child,
                ),
              ),
        theme: ThemeData(
          colorScheme: irisScheme(
            seededColorScheme(
              seedColor: const Color(0xFF03A9F4),
              brightness: brightness,
            ),
          ),
        ),
        child: close == null
            ? const ProxiesView(nodes: true)
            : HomeBackScopeContainer(
                child: KeyedSubtree(
                  key: const GlobalObjectKey(PageLabel.proxies),
                  child: const ProxiesView(nodes: true),
                ),
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (container, action, ipProbe);
}

class _CloseCounter extends SystemAction {
  int calls = 0;

  @override
  Future<void> handleClose([bool exit = true]) async {
    calls++;
  }
}
