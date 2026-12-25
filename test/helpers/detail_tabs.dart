import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openDetailTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(SegmentedControl<int>).last,
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapDetailRowWithValue(
  WidgetTester tester, {
  required String label,
  required String expectedValue,
}) async {
  final row = find.ancestor(
    of: find.text(label),
    matching: find.byType(DetailRow),
  );
  await tester.ensureVisible(row);
  expect(
    find.descendant(of: row, matching: find.text(expectedValue)),
    findsOneWidget,
  );
  await tester.tap(row);
  await tester.pump();
}
