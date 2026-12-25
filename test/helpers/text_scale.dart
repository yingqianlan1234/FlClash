import 'package:fl_clash/views/theme_text_scale.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> resetTextScale(WidgetTester tester) async {
  final reset = find.descendant(
    of: find.byType(ThemeTextScaleItem),
    matching: find.byTooltip('Reset'),
  );
  expect(reset.hitTestable(), findsOneWidget);
  await tester.tap(reset);
  await tester.pumpAndSettle();
}
