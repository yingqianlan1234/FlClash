import 'package:fl_clash/common/app_update.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/pages/home.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/iris_bottom_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets(
    'reduced motion puts the marker on the selected route immediately',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      globalState.container = container;
      final items = [
        for (final label in [PageLabel.dashboard, PageLabel.tools])
          NavigationItem(
            label: label,
            glyph: AppGlyphs.dashboard,
            builder: (_) => const SizedBox(),
          ),
      ];
      Future<void> show(int index) => tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: TestApp(
            child: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Center(
                child: SizedBox(
                  width: 320,
                  child: IrisBottomBar(
                    items: items,
                    selectedIndex: index,
                    onSelected: (_) {},
                    floating: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await show(0);
      final ink = find.byKey(const ValueKey('iris-navigation-ink'));
      final first = tester.getCenter(ink).dx;
      await show(1);
      await tester.pump();
      expect(tester.getCenter(ink).dx - first, closeTo(160, .1));
    },
  );

  testWidgets('mobile lists keep their insets and share one floating dock', (
    tester,
  ) async {
    const size = Size(400, 800);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(top: 20, bottom: 24);
    addTearDown(tester.view.reset);
    final hits = <String>[];
    final container = ProviderContainer(
      overrides: [
        navigationItemsStateProvider.overrideWithValue(
          NavigationItemsState(
            value: [
              for (final (label, glyph) in [
                (PageLabel.dashboard, AppGlyphs.dashboard),
                (PageLabel.tools, AppGlyphs.tools),
              ])
                NavigationItem(
                  label: label,
                  glyph: glyph,
                  builder: (_) => Scaffold(
                    title: label.name,
                    body: PrismListView(
                      itemCount: 40,
                      itemExtent: 64,
                      itemBuilder: (_, index) => Card(
                        key: ValueKey('${label.name}-$index'),
                        onPressed: () => hits.add(label.name),
                        child: Text('Row $index'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    globalState.container = container;
    container.read(viewSizeProvider.notifier).value = size;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(includeNavigatorKey: false, child: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    final dock = find.byType(IrisBottomBar);
    final element = tester.element(dock);
    final bounds = tester.getRect(dock);
    expect(bounds.center.dx, size.width / 2);
    expect(bounds.bottom, size.height - 24);
    expect(bounds.height, IrisBottomBar.heightOf(element));
    final top = tester.getRect(find.byType(AppBar)).bottom;
    for (final label in [PageLabel.dashboard, PageLabel.tools]) {
      final first = find.byKey(ValueKey('${label.name}-0'));
      expect(tester.getRect(first).top, top);
      expect(tester.getRect(find.byType(PrismListView)).bottom, size.height);
      expect(tester.element(dock), same(element));
      expect(tester.getRect(dock), bounds);
      expect(container.read(shownPageLabelProvider), label);
      final index = ((bounds.center.dy - top) / 64).floor();
      final card = find.byKey(ValueKey('${label.name}-$index'));
      expect(tester.getRect(card).top, top + index * 64);
      expect(tester.getRect(card).contains(bounds.center), isTrue);
      if (label == PageLabel.dashboard) {
        await tester.tapAt(
          Offset(bounds.center.dx + bounds.width / 4, bounds.center.dy),
        );
        await tester.pumpAndSettle();
        expect(hits, isEmpty);
      }
    }
    expect(tester.widget<IrisBottomBar>(dock).selectedIndex, 1);
    final alert = find.byKey(const ValueKey('iris-navigation-alert'));
    final ink = find.byKey(const ValueKey('iris-navigation-ink'));
    final tools = find.byKey(const ValueKey('iris-nav-tools'));
    expect(tester.widget<Semantics>(tools).properties.selected, isTrue);
    expect(alert, findsNothing);
    final update = container.read(appUpdateStateProvider.notifier);
    update.value = const UpdateReady('v1', '');
    await tester.pump();
    expect(alert, findsOneWidget);
    expect(tester.widget<Semantics>(tools).properties.hint, isNotEmpty);
    update.value = const UpdateIdle();
    container
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(allowLan: true));
    await tester.pump();
    expect(alert, findsOneWidget);
    final right = tester.getCenter(ink).dx;
    await tester.dragFrom(
      tester.getCenter(tools),
      Offset(-bounds.width / 2, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getCenter(ink).dx, lessThan(right));
    await tester.pumpAndSettle();
    expect(container.read(shownPageLabelProvider), PageLabel.dashboard);
    expect(
      tester.getCenter(ink).dx,
      closeTo(bounds.left + bounds.width / 4, .1),
    );
    expect(tester.widget<Semantics>(tools).properties.selected, isFalse);
    expect(tester.takeException(), isNull);
  });
}
