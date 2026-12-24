import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

extension IrisIconColor on ColorScheme {
  Color get warningIcon =>
      brightness == Brightness.dark ? const Color(0xffb56862) : warningFill;

  bool get _isDark => brightness == Brightness.dark;

  Color get irisHairline =>
      _isDark ? const Color(0xff2c313a) : const Color(0xffcfd4dc);

  Color get irisSubtleHairline =>
      _isDark ? const Color(0xff1e2229) : const Color(0xffe0e4eb);

  Color get irisDotInk => _isDark
      ? const Color(0xfff4f5f7).withValues(alpha: 0.085)
      : const Color(0xff111214).withValues(alpha: 0.09);

  Color get irisSlate =>
      _isDark ? const Color(0xff8f9cad) : const Color(0xff4c5a6b);

  Color get irisSelectedBg => primary;

  Color get irisSelectedFg => onPrimary;

  Color get irisSelectedSecondaryFg =>
      _isDark ? const Color(0xff3b414b) : const Color(0xffcbd1da);

  Color get irisSelectedWarningFg =>
      _isDark ? const Color(0xff7c2d26) : const Color(0xffe8a8a0);

  Color get irisSelectedErrorFg =>
      _isDark ? const Color(0xff722019) : const Color(0xffffb7ac);
}

ColorScheme irisScheme(ColorScheme base) {
  final dark = base.brightness == Brightness.dark;
  final canvas = Color(dark ? 0xff0b0c0e : 0xfff2f3f5);
  final card = Color(dark ? 0xff15171a : 0xffffffff);
  final block = Color(dark ? 0xff1d2024 : 0xffe9ecf0);
  final raised = Color(dark ? 0xff292d33 : 0xffdde1e8);
  final ink = Color(dark ? 0xfff4f5f7 : 0xff111214);
  final secondary = Color(dark ? 0xffb9bec7 : 0xff464c56);
  final muted = Color(dark ? 0xff9ca3af : 0xff505863);
  final warning = Color(dark ? 0xffe49b91 : 0xff8c3b35);
  final failure = Color(dark ? 0xffffb7ac : 0xff722820);
  final selected = Color(dark ? 0xff32363c : 0xffd9dfe6);
  final alert = Color(dark ? 0xff382424 : 0xfff7e7e4);
  final outline = Color(dark ? 0xff919aa5 : 0xff646c76);
  return ColorScheme(
    brightness: base.brightness,
    primary: ink,
    onPrimary: canvas,
    primaryContainer: selected,
    onPrimaryContainer: ink,
    primaryFixed: card,
    secondary: secondary,
    secondaryContainer: raised,
    onSecondaryContainer: ink,
    tertiary: muted,
    tertiaryContainer: block,
    onTertiaryContainer: ink,
    error: failure,
    onError: canvas,
    errorContainer: alert,
    onErrorContainer: failure,
    surface: canvas,
    onSurface: ink,
    surfaceBright: dark ? raised : card,
    surfaceContainerLowest: dark ? canvas : card,
    surfaceContainerLow: dark ? card : block,
    surfaceContainer: dark ? card : canvas,
    surfaceContainerHigh: block,
    surfaceContainerHighest: raised,
    onSurfaceVariant: muted,
    outline: outline,
    outlineVariant: Color(dark ? 0xff353a43 : 0xffc8cdd6),
    shadow: base.shadow,
    scrim: base.scrim,
    inverseSurface: ink,
    onInverseSurface: canvas,
    inversePrimary: canvas,
    glyphFills: GlyphFills(
      (tone) => switch (tone) {
        GlyphTone.connection => (ink, canvas),
        GlyphTone.data => (secondary, card),
        GlyphTone.settings => (muted, canvas),
        GlyphTone.system => (selected, ink),
      },
    ),
    statusFills: StatusFills(
      success: secondary,
      onSuccess: canvas,
      warning: warning,
      onWarning: canvas,
      error: failure,
      onError: canvas,
    ),
  ).toPureBlack(base.surface == Colors.black);
}
