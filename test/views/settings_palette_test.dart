import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the retired palette has no editor or selector left', () {
    for (final path in [
      'lib/views/theme_color.dart',
      'lib/widgets/palette.dart',
    ]) {
      expect(File(path).existsSync(), isFalse);
    }
    for (final path in [
      'lib/views/theme.dart',
      'lib/views/theme_summary.dart',
      'lib/views/theme_text_scale.dart',
      'lib/widgets/widgets.dart',
      'lib/models/state.dart',
      'lib/models/config.dart',
      'lib/providers/state/theme.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        isNot(
          matches(
            RegExp(
              r'\b(theme_color|palette|ThemePrimaryColorItem|ThemeColorsSelectorState|primaryColors?|colorStyle|schemeVariant)\b',
            ),
          ),
        ),
        reason: path,
      );
    }
  });
}
