import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/pages/home.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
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
    final dock = find.byType(FloatingNavigationBar);
    final element = tester.element(dock);
    final bounds = tester.getRect(dock);
    expect(bounds.center.dx, size.width / 2);
    expect(bounds.bottom, size.height - 24);
    expect(bounds.height, NavigationDock.heightOf(element));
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
    expect(tester.widget<FloatingNavigationBar>(dock).selectedIndex, 1);
    expect(tester.takeException(), isNull);
  });
}
