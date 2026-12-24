import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import 'iris_theme.dart';

extension DelayColorScheme on ColorScheme {
  Color? delayColor(int? delay, {bool inverted = false}) {
    if (delay == null) return null;
    if (delay < 0) return inverted ? irisSelectedErrorFg : error;
    if (delay < 200) return inverted ? irisSelectedFg : onSurface;
    if (delay < 600) {
      return inverted ? irisSelectedSecondaryFg : onSurfaceVariant;
    }
    return inverted ? irisSelectedWarningFg : warningFill;
  }

  bool isFastOrErrorDelay(int? delay) =>
      delay != null && (delay < 0 || delay < 200);
}
