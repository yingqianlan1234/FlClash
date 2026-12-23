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
  return base.copyWith(
    surface: canvas,
    surfaceDim: dark ? canvas : raised,
    surfaceBright: dark ? raised : card,
    surfaceContainerLowest: dark ? canvas : card,
    surfaceContainerLow: dark ? card : block,
    surfaceContainer: dark ? card : canvas,
    surfaceContainerHigh: block,
    surfaceContainerHighest: raised,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: muted,
    outlineVariant: Color(dark ? 0xff343841 : 0xffc4c9d1),
    inverseSurface: ink,
    onInverseSurface: canvas,
    inversePrimary: canvas,
    surfaceTint: ink,
    error: warning,
    onError: canvas,
    errorContainer: raised,
    onErrorContainer: warning,
    primary: ink,
    onPrimary: canvas,
    primaryContainer: raised,
    onPrimaryContainer: ink,
    primaryFixed: card,
    primaryFixedDim: raised,
    onPrimaryFixed: ink,
    onPrimaryFixedVariant: secondary,
    secondary: secondary,
    onSecondary: canvas,
    secondaryContainer: raised,
    onSecondaryContainer: ink,
    secondaryFixed: card,
    secondaryFixedDim: raised,
    onSecondaryFixed: ink,
    onSecondaryFixedVariant: secondary,
    tertiary: muted,
    onTertiary: canvas,
    tertiaryContainer: raised,
    onTertiaryContainer: ink,
    tertiaryFixed: card,
    tertiaryFixedDim: raised,
    onTertiaryFixed: ink,
    onTertiaryFixedVariant: secondary,
  );
}
