import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

ColorScheme irisScheme(ColorScheme base) {
  final dark = base.brightness == Brightness.dark;
  final canvas = Color(dark ? 0xff0b0c0e : 0xfff4f5f7);
  final card = Color(dark ? 0xff111215 : 0xffffffff);
  final block = Color(dark ? 0xff16181c : 0xffeceef2);
  final raised = Color(dark ? 0xff23272e : 0xffdde1e8);
  final ink = Color(dark ? 0xfff4f5f7 : 0xff111214);
  final secondary = Color(dark ? 0xffb9bec7 : 0xff464c56);
  final muted = Color(dark ? 0xff9ca3af : 0xff555e6a);
  final warning = Color(dark ? 0xffd18c85 : 0xff8c3b35);
  return ColorScheme(
    brightness: base.brightness,
    primary: ink,
    onPrimary: canvas,
    primaryContainer: raised,
    onPrimaryContainer: ink,
    primaryFixed: card,
    secondary: secondary,
    secondaryContainer: raised,
    onSecondaryContainer: ink,
    tertiary: muted,
    tertiaryContainer: raised,
    onTertiaryContainer: ink,
    error: warning,
    onError: canvas,
    errorContainer: raised,
    onErrorContainer: warning,
    surface: canvas,
    onSurface: ink,
    surfaceBright: dark ? raised : card,
    surfaceContainerLowest: dark ? canvas : card,
    surfaceContainerLow: dark ? card : block,
    surfaceContainer: dark ? card : canvas,
    surfaceContainerHigh: block,
    surfaceContainerHighest: raised,
    onSurfaceVariant: muted,
    outline: muted,
    outlineVariant: Color(dark ? 0xff343841 : 0xffc4c9d1),
    shadow: base.shadow,
    scrim: base.scrim,
    inverseSurface: ink,
    onInverseSurface: canvas,
    inversePrimary: canvas,
    glyphFills: base.glyphFills,
    statusFills: base.statusFills,
  );
}
