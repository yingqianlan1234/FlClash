part of 'iris_nodes_test.dart';

void registerNodeRoutes() {
  const phone = Size(390, 844);
  const backup = Group(
    name: '备用连接',
    type: GroupType.Smart,
    hidden: false,
    now: '🇵🇭 菲律宾 机房',
    all: [Proxy(name: '🇵🇭 菲律宾 机房', type: 'Vless')],
  );
  const parent = '🖥️ 日常使用';
  final matrix = find.byType(IrisNodesHairlineMatrix);
  final panel = find.byType(IrisNodesExpandedPanel);
  Finder target(String name) => find.byKey(ValueKey('target-$name'));
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String name) =>
      tap(tester, find.descendant(of: target(name), matching: find.text(name)));
  final back = find.byKey(const ValueKey('group-back'));
  for (final width in [320.0, 360.0]) {
    testWidgets('deck filter and compact detail at $width', (tester) async {
      final (container, _, _) = await pumpNodes(tester, size: Size(width, 800));
      final strings = currentAppLocalizations;
      final filter = find.byKey(const ValueKey('node-filters'));
      expect(tester.getRect(filter).right, lessThanOrEqualTo(width - 16));
      await tap(tester, filter);
      await tap(tester, find.text(strings.name).last);
      expect(
        container.read(proxiesStyleSettingProvider).sortType,
        ProxiesSortType.name,
      );
      await tap(tester, find.text(strings.reset).last);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(tester, find.text('日常使用'));
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('$parent.🇭🇰 香港 伪装住宅')))
            .dy,
        lessThan(800 / 3),
      );
      final before = tester.getRect(find.text(strings.testGroup));
      await tap(tester, find.byKey(const ValueKey('node-search')));
      final after = tester.getRect(find.text(strings.testMatched(4)));
      expect(
        tester.getRect(find.byType(EditableText)).right,
        lessThan(after.left),
      );
      expect(after.right, lessThanOrEqualTo(width - 16));
      expect(before.right, lessThanOrEqualTo(width - 16));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large type keeps a scrolled deck target and its offset', (
    tester,
  ) async {
    final groups = [
      for (var i = 0; i < 18; i++)
        defaultGroups.first.copyWith(name: 'group $i'),
    ];
    await pumpNodes(
      tester,
      size: const Size(320, 800),
      textScale: 1.5,
      groups: groups,
      selectedMap: const {},
    );
    final target = find.byKey(const ValueKey('node-group-group 14'));
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final rect = tester.getRect(target);
    expect(rect.left, 16);
    expect(rect.right, 304);
    await tap(tester, target);
    expect(tester.widget<IrisNodesExpandedPanel>(panel).group.name, 'group 14');
    await tap(tester, back);
    expect(tester.getRect(target), rect);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home consumes search and each relay before closing', (
    tester,
  ) async {
    final close = _CloseCounter();
    await pumpNodes(
      tester,
      size: phone,
      close: close,
      groups: [defaultGroups.first, backup],
    );
    await tap(tester, find.text('日常使用'));
    await enter(tester, '备用连接');
    await tap(tester, find.byKey(const ValueKey('node-search')));
    final route = ModalRoute.of(tester.element(panel))!;
    for (final name in ['备用连接', parent, null]) {
      expect(route.isCurrent, isTrue);
      expect(route.willHandlePopInternally, isTrue);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(close.calls, 0);
      expect(find.byType(EditableText), findsNothing);
      if (name == null) {
        expect(panel, findsNothing);
      } else {
        expect(tester.widget<IrisNodesExpandedPanel>(panel).group.name, name);
      }
    }
    expect(route.willHandlePopInternally, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(close.calls, 1);
  });

  testWidgets(
    'phone deck separates a relay and browsing restores the query without writes',
    (tester) async {
      final (container, action, _) = await pumpNodes(
        tester,
        size: phone,
        groups: [defaultGroups.first, backup],
      );
      final strings = currentAppLocalizations;
      expect(matrix, findsNothing);
      expect(find.text(strings.nodesSummary(2, 4)), findsOneWidget);
      await tap(tester, find.text('日常使用'));
      expect(
        find.descendant(of: matrix, matching: find.text('备用连接')),
        findsNothing,
      );
      expect(
        find.descendant(of: matrix, matching: find.byType(NodeFrame)),
        findsNWidgets(3),
      );
      expect(
        tester.getRect(target('备用连接')).top,
        greaterThan(
          tester
              .getRect(find.byKey(const ValueKey('$parent.🇸🇬 新加坡 aws 1Gbps')))
              .bottom,
        ),
      );
      await tap(tester, find.byKey(const ValueKey('node-search')));
      await tester.enterText(find.byType(EditableText), '备用');
      await tester.pumpAndSettle();
      await tap(tester, find.text(strings.testMatched(1)));
      expect(action.testedBatches, [
        ['备用连接'],
      ]);
      final top = tester.getTopLeft(target('备用连接'));
      await enter(tester, '备用连接');
      expect(tester.widget<IrisNodesExpandedPanel>(panel).group.name, '备用连接');
      expect(
        find.descendant(of: matrix, matching: find.text('菲律宾 机房')),
        findsOneWidget,
      );
      await tap(tester, back);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '备用',
      );
      expect(tester.getTopLeft(target('备用连接')), top);
      expect(action.proxyChanges, isEmpty);
      expect(container.read(unfoldSetProvider), {parent});
      await tap(tester, find.text(strings.pinGroup));
      expect(action.proxyChanges, [(parent, '备用连接')]);
      expect(container.read(proxyNameProvider(parent)), '备用连接');
      expect(
        find.descendant(
          of: target('备用连接'),
          matching: find.byGlyph(AppGlyphs.pin),
        ),
        findsOneWidget,
      );
      expect(tester.widget<NodeFrame>(target('备用连接')).active, isFalse);
    },
  );
  testWidgets('equal exits select by original group name', (tester) async {
    final root = defaultGroups.first.copyWith(
      type: GroupType.Selector,
      now: '备用连接',
      all: const [
        Proxy(name: '备用连接', type: 'Smart'),
        Proxy(name: '第二组', type: 'Smart'),
      ],
    );
    final (_, action, _) = await pumpNodes(
      tester,
      groups: [
        root,
        backup,
        backup.copyWith(name: '第二组'),
      ],
      selectedMap: const {parent: '备用连接'},
    );
    expect(matrix, findsNothing);
    expect(tester.widget<NodeFrame>(target('备用连接')).active, isTrue);
    expect(tester.widget<NodeFrame>(target('第二组')).active, isFalse);
    await tap(
      tester,
      find.descendant(
        of: target('第二组'),
        matching: find.text(currentAppLocalizations.useGroup),
      ),
    );
    expect(action.proxyChanges, [(parent, '第二组')]);
    expect(tester.widget<NodeFrame>(target('第二组')).active, isTrue);
  });
  testWidgets('cycle pops to existing group then deck', (tester) async {
    final (_, action, _) = await pumpNodes(
      tester,
      size: phone,
      groups: [
        defaultGroups.first,
        backup.copyWith(
          all: [
            ...backup.all,
            const Proxy(name: parent, type: 'Fallback'),
          ],
        ),
      ],
    );
    await tap(tester, find.text('日常使用'));
    await enter(tester, '备用连接');
    await tap(
      tester,
      find.descendant(of: target(parent), matching: find.text('日常使用')),
    );
    expect(tester.widget<IrisNodesExpandedPanel>(panel).group.name, parent);
    await tap(tester, back);
    expect(panel, findsNothing);
    expect(action.proxyChanges, isEmpty);
  });
  testWidgets('missing target stays outside matrix with disabled navigation', (
    tester,
  ) async {
    final (_, action, _) = await pumpNodes(tester);
    expect(
      find.descendant(
        of: target('备用连接'),
        matching: find.text(currentAppLocalizations.serviceUnavailable),
      ),
      findsOneWidget,
    );
    await enter(tester, '备用连接');
    expect(tester.widget<IrisNodesExpandedPanel>(panel).group.name, parent);
    expect(action.proxyChanges, isEmpty);
  });
  testWidgets('policy only group has no physical nodes', (tester) async {
    final (_, action, _) = await pumpNodes(
      tester,
      selectedMap: const {},
      groups: [
        defaultGroups.first.copyWith(
          type: GroupType.Selector,
          now: 'DIRECT',
          all: const [
            Proxy(name: 'DIRECT', type: 'Direct'),
            Proxy(name: 'REJECT', type: 'Reject'),
          ],
        ),
      ],
    );
    expect(matrix, findsNothing);
    expect(
      find.text(currentAppLocalizations.nodesSummary(1, 0)),
      findsOneWidget,
    );
    await tap(tester, find.text('REJECT'));
    expect(action.proxyChanges, [(parent, 'REJECT')]);
  });
  testWidgets('a peer replaces the path and a wide root owns no back layer', (
    tester,
  ) async {
    final close = _CloseCounter();
    await pumpNodes(tester, size: phone, close: close);
    await tap(tester, find.text('日常使用'));
    await tap(tester, find.byKey(const ValueKey('group-picker')));
    await tap(tester, find.text('Telegram').last);
    expect(
      tester.widget<IrisNodesExpandedPanel>(panel).group.name,
      '📨 Telegram',
    );
    final route = ModalRoute.of(tester.element(panel))!;
    tester.view.physicalSize = const Size(900, 844);
    await tester.pumpAndSettle();
    expect(route.willHandlePopInternally, isFalse);
    tester.view.physicalSize = phone;
    await tester.pumpAndSettle();
    expect(route.willHandlePopInternally, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(close.calls, 0);
  });

  testWidgets('same-frame search back consumes only the new layer', (
    tester,
  ) async {
    final close = _CloseCounter();
    await pumpNodes(tester, size: phone, close: close);
    await tap(tester, find.text('日常使用'));
    await tester.tap(find.byKey(const ValueKey('node-search')));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    expect(close.calls, 0);
  });

  testWidgets('profile switch discards mobile history and query', (
    tester,
  ) async {
    final (container, action, _) = await pumpNodes(tester, size: phone);
    await tap(tester, find.text('日常使用'));
    await tap(tester, find.byKey(const ValueKey('node-search')));
    await tester.enterText(find.byType(EditableText), 'SG');
    await tester.pumpAndSettle();
    container.read(currentProfileIdProvider.notifier).value = 9999;
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    await tap(tester, find.text('日常使用'));
    expect(tester.widget<IrisNodesExpandedPanel>(panel).query, isEmpty);
    expect(action.proxyChanges, isEmpty);
  });

  testWidgets(
    'return restores a nonzero scroll offset and selection stays untouched',
    (tester) async {
      final root = defaultGroups.first.copyWith(
        all: [
          ...defaultGroups.first.all,
          for (var i = 0; i < 10; i++) Proxy(name: 'node $i', type: 'AnyTLS'),
        ],
      );
      final (_, action, _) = await pumpNodes(
        tester,
        size: phone,
        groups: [root, backup],
      );
      await tap(tester, find.text('日常使用'));
      final scroll = find
          .descendant(of: panel, matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(target('备用连接'), 180, scrollable: scroll);
      await tester.pumpAndSettle();
      final moved = tester.getTopLeft(target('备用连接'));
      expect(
        tester.state<ScrollableState>(scroll).position.pixels,
        greaterThan(0),
      );
      await enter(tester, '备用连接');
      await tap(tester, back);
      expect(tester.getTopLeft(target('备用连接')), moved);
      await tap(tester, find.byKey(const ValueKey('node-search')));
      expect(find.byType(EditableText).hitTestable(), findsOneWidget);
      expect(action.proxyChanges, isEmpty);
    },
  );

  testWidgets(
    'external location opens a group without changing the selected proxy',
    (tester) async {
      final (container, action, _) = await pumpNodes(tester, size: phone);
      expect(panel, findsNothing);
      container.read(proxiesActionProvider.notifier).updateCurrentUnfoldSet({
        '🏡 静态住宅IP',
      });
      await tester.pumpAndSettle();
      expect(
        tester.widget<IrisNodesExpandedPanel>(panel).group.name,
        '🏡 静态住宅IP',
      );
      expect(action.proxyChanges, isEmpty);
    },
  );
  testWidgets('two-column breakpoint and point test do not write a proxy', (
    tester,
  ) async {
    final (_, action, _) = await pumpNodes(
      tester,
      size: const Size(840, 760),
      delayMap: const {
        defaultTestUrl: {'🇸🇬 新加坡 aws 1Gbps': 48},
      },
    );
    final hk = tester.getRect(
      find.byKey(const ValueKey('$parent.🇭🇰 香港 伪装住宅')),
    );
    final jp = tester.getRect(
      find.byKey(const ValueKey('$parent.🇯🇵 东京 aws 1Gbps')),
    );
    final sg = tester.getRect(
      find.byKey(const ValueKey('$parent.🇸🇬 新加坡 aws 1Gbps')),
    );
    expect(hk.top, jp.top);
    expect(hk.right, lessThan(jp.left));
    expect(sg.top, greaterThan(hk.bottom));
    await tap(
      tester,
      find.descendant(of: matrix, matching: find.text('48 ms')),
    );
    expect(action.singles, ['🇸🇬 新加坡 aws 1Gbps']);
    expect(action.proxyChanges, isEmpty);
  });
  testWidgets('empty group keeps controls and distinct empty label', (
    tester,
  ) async {
    final (_, action, _) = await pumpNodes(
      tester,
      groups: [defaultGroups.first.copyWith(all: const [], now: '')],
      selectedMap: const {},
    );
    expect(find.text(currentAppLocalizations.proxyGroupEmpty), findsOneWidget);
    expect(matrix, findsNothing);
    expect(
      tester.getRect(find.text(currentAppLocalizations.proxyGroupEmpty)).top,
      greaterThan(
        tester.getRect(find.text(currentAppLocalizations.testGroup)).bottom,
      ),
    );
    expect(action.proxyChanges, isEmpty);
  });
}
