import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/custom/custom_background.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/state.dart';

/// A rebuilt ThemeData never equals the last, and ThemeCrossFade fades on that.
final _appThemes = <Brightness, ({Object inputs, ThemeData theme})>{};

ThemeData watchAppTheme(WidgetRef ref, Brightness brightness) {
  final locale = ref.watch(appSettingProvider.select((state) => state.locale));
  final fontFamily = ref.watch(
    themeSettingProvider.select((state) => state.fontFamily),
  );
  final colorScheme = ref.watch(genColorSchemeProvider(brightness));
  final cardOpacity = ref.watch(
    customBackgroundProvider.select(
      (state) => state.isActive ? state.cardOpacity : null,
    ),
  );
  final locales = [
    ?getLocaleForString(locale),
    ...WidgetsBinding.instance.platformDispatcher.locales,
  ];
  final inputs = (
    platform: defaultTargetPlatform,
    fontFamily: fontFamily,
    colorScheme: colorScheme,
    locales: locales.join(','),
    cardOpacity: cardOpacity,
  );
  if (_appThemes[brightness] case (
    inputs: final cached,
    :final theme,
  ) when cached == inputs) {
    return theme;
  }
  final effectiveScheme = cardOpacity != null
      ? applyCustomBackgroundToColorScheme(colorScheme, cardOpacity)
      : colorScheme;
  final theme = ThemeData(
    colorScheme: effectiveScheme,
    fontFamily: fontFamily,
    fontFamilyFallback: appFontFamilyFallback(
      platform: defaultTargetPlatform,
      locales: locales,
      fontFamily: fontFamily,
    ),
    scaffoldBackgroundColor: cardOpacity != null ? Colors.transparent : null,
    elevatedColorScheme: brightness == Brightness.dark
        ? colorScheme.elevated
        : null,
  );
  _appThemes[brightness] = (inputs: inputs, theme: theme);
  return theme;
}

class ThemeManager extends ConsumerWidget {
  final Widget child;

  const ThemeManager({super.key, required this.child});

  Widget _buildSystemUi(Widget child) {
    if (!system.isAndroid) {
      return child;
    }
    return Consumer(
      builder: (context, ref, _) {
        final themeMode = ref.watch(
          themeSettingProvider.select((state) => state.themeMode),
        );
        final brightness = switch (themeMode) {
          ThemeMode.system => MediaQuery.platformBrightnessOf(context),
          ThemeMode.light => Brightness.light,
          ThemeMode.dark => Brightness.dark,
        };
        final iconBrightness = brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light;
        final defaultStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: iconBrightness,
          systemNavigationBarIconBrightness: iconBrightness,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          // Pages scroll under the navigation bar. Android scrims only a
          // three-button bar for it; the gesture handle stays clear.
          systemNavigationBarContrastEnforced: true,
        );
        final wallpaper = ref.watch(
          customBackgroundProvider.select(
            (state) => state.maskedWallpaperColor(brightness),
          ),
        );
        SystemUiOverlayStyle? wallpaperStyle;
        if (wallpaper != null) {
          final scheme = ref.watch(genColorSchemeProvider(brightness));
          // FloatingHeader paints the bar scrim at a fixed 0.9 alpha.
          final barColor = Color.alphaBlend(
            wallpaperScrimColor(scheme).withValues(alpha: 0.9),
            wallpaper,
          );
          var navigationColor = wallpaper;
          if (ref.watch(isMobileViewProvider)) {
            navigationColor = barColor;
            final floating = ref.watch(
              appSettingProvider.select((state) => state.floatingNavigationBar),
            );
            if (!floating) {
              final cardOpacity = ref.watch(
                customBackgroundProvider.select((state) => state.cardOpacity),
              );
              final navigationScheme = applyCustomBackgroundToColorScheme(
                scheme,
                cardOpacity,
              );
              final fill = SurfaceLevel.floatingOf(
                navigationScheme,
              ).colorOf(navigationScheme);
              navigationColor = Color.alphaBlend(fill, barColor);
            }
          }
          wallpaperStyle = defaultStyle.copyWith(
            statusBarIconBrightness: _iconBrightnessOn(barColor),
            systemNavigationBarIconBrightness: _iconBrightnessOn(
              navigationColor,
            ),
          );
        }
        return _WallpaperOverlayStyle(
          style: wallpaperStyle,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: defaultStyle,
            sized: false,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, ref) {
    globalState.measure = MeasureScope.of(context);
    return AppViewScope(
      child: _AppMediaQuery(
        // Every rebuild outside a nearer LayoutBuilder, a route transition's
        // on each of its frames, relays this one out; the boundaries keep
        // that from repainting the app from the root.
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (_, constraints) {
              ref
                  .read(themeActionProvider.notifier)
                  .updateViewSize(
                    Size(constraints.maxWidth, constraints.maxHeight),
                  );
              return RepaintBoundary(child: _buildSystemUi(child));
            },
          ),
        ),
      ),
    );
  }
}

// Black and white have the same WCAG contrast at this luminance.
Brightness _iconBrightnessOn(Color color) =>
    color.computeLuminance() > 0.179 ? Brightness.dark : Brightness.light;

class WallpaperSystemUiRegion extends StatelessWidget {
  const WallpaperSystemUiRegion({super.key, required this.child});

  final Widget child;

  static bool isPresentOf(BuildContext context) =>
      context.findAncestorWidgetOfExactType<WallpaperSystemUiRegion>() != null;

  static SystemUiOverlayStyle? styleOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_WallpaperOverlayStyle>()
      ?.style;

  @override
  Widget build(BuildContext context) {
    final style = styleOf(context);
    return style == null
        ? child
        : AnnotatedRegion<SystemUiOverlayStyle>(value: style, child: child);
  }
}

class _WallpaperOverlayStyle extends InheritedWidget {
  const _WallpaperOverlayStyle({required this.style, required super.child});

  final SystemUiOverlayStyle? style;

  @override
  bool updateShouldNotify(_WallpaperOverlayStyle oldWidget) =>
      oldWidget.style != style;
}

class AppViewScope extends ConsumerWidget {
  const AppViewScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = ref.watch(isMobileViewProvider);
    return ViewScope(
      size: ref.watch(viewSizeProvider),
      isMobile: isMobile,
      windowControls: windowControlsOverPage(
        isMacOS: system.isMacOS,
        version: ref.watch(versionProvider),
        isMobileView: isMobile,
      ),
      child: child,
    );
  }
}

class _AppMediaQuery extends StatelessWidget {
  const _AppMediaQuery({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final padding = data.padding;
    return MediaQuery(
      data: data.copyWith(
        padding: padding.copyWith(
          top: padding.top > data.size.height * 0.3 ? 20.0 : padding.top,
        ),
      ),
      child: child,
    );
  }
}
