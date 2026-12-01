import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:file_picker/file_picker.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

const _customBackgroundKey = 'custom_background_props';
const _wallpaperPrefix = 'custom_wallpaper_';
const _unset = Object();
const _allowedImageExts = {'.png', '.jpg', '.jpeg', '.webp', '.bmp', '.gif'};

bool _safeFileExists(String? path) {
  if (path == null || path.isEmpty) {
    return false;
  }
  try {
    return File(path).existsSync();
  } catch (_) {
    return false;
  }
}

@immutable
class CustomBackgroundProps {
  const CustomBackgroundProps({
    this.enabled = false,
    this.imagePath,
    this.blur = 0.0,
    this.maskOpacity = 0.08,
    this.cardOpacity = 0.62,
    this.cardGlass = true,
  });

  static const defaultBlur = 0.0;
  static const defaultMaskOpacity = 0.08;
  static const defaultCardOpacity = 0.62;
  static const defaultCardGlass = true;

  final bool enabled;
  final String? imagePath;
  final double blur;
  final double maskOpacity;
  final double cardOpacity;
  final bool cardGlass;

  bool get hasImage => imagePath != null && imagePath!.isNotEmpty;

  bool get isActive {
    return enabled && _safeFileExists(imagePath);
  }

  bool get isDefaultStyle =>
      blur == defaultBlur &&
      maskOpacity == defaultMaskOpacity &&
      cardOpacity == defaultCardOpacity &&
      cardGlass == defaultCardGlass;

  CustomBackgroundProps copyWith({
    bool? enabled,
    Object? imagePath = _unset,
    double? blur,
    double? maskOpacity,
    double? cardOpacity,
    bool? cardGlass,
  }) {
    return CustomBackgroundProps(
      enabled: enabled ?? this.enabled,
      imagePath: identical(imagePath, _unset)
          ? this.imagePath
          : imagePath as String?,
      blur: blur ?? this.blur,
      maskOpacity: maskOpacity ?? this.maskOpacity,
      cardOpacity: cardOpacity ?? this.cardOpacity,
      cardGlass: cardGlass ?? this.cardGlass,
    );
  }

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'imagePath': imagePath,
    'blur': blur,
    'maskOpacity': maskOpacity,
    'cardOpacity': cardOpacity,
    'cardGlass': cardGlass,
  };

  factory CustomBackgroundProps.fromJson(Map<String, dynamic> json) {
    double readDouble(String key, double fallback, double min, double max) {
      final raw = json[key];
      if (raw is num && raw.isFinite) {
        return raw.toDouble().clamp(min, max).toDouble();
      }
      return fallback;
    }

    final rawPath = json['imagePath'];
    return CustomBackgroundProps(
      enabled: json['enabled'] == true,
      imagePath: rawPath is String && rawPath.isNotEmpty ? rawPath : null,
      blur: readDouble('blur', defaultBlur, 0.0, 25.0),
      maskOpacity: readDouble('maskOpacity', defaultMaskOpacity, 0.0, 0.85),
      cardOpacity: readDouble('cardOpacity', defaultCardOpacity, 0.25, 1.0),
      cardGlass: json['cardGlass'] is bool
          ? json['cardGlass'] as bool
          : defaultCardGlass,
    );
  }

  static Future<CustomBackgroundProps> loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_customBackgroundKey);
      if (raw == null || raw.isEmpty) {
        return const CustomBackgroundProps();
      }
      final decoded = json.decode(raw);
      if (decoded is Map<String, dynamic>) {
        return CustomBackgroundProps.fromJson(decoded);
      }
      if (decoded is Map) {
        return CustomBackgroundProps.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (e) {
      commonPrint.log(
        'load custom background error: $e',
        logLevel: LogLevel.warning,
      );
    }
    return const CustomBackgroundProps();
  }

  static Future<void> saveToPreferences(CustomBackgroundProps props) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_customBackgroundKey, json.encode(props.toJson()));
    } catch (e) {
      commonPrint.log(
        'save custom background error: $e',
        logLevel: LogLevel.warning,
      );
    }
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CustomBackgroundProps &&
            other.enabled == enabled &&
            other.imagePath == imagePath &&
            other.blur == blur &&
            other.maskOpacity == maskOpacity &&
            other.cardOpacity == cardOpacity &&
            other.cardGlass == cardGlass;
  }

  @override
  int get hashCode => Object.hash(
    enabled,
    imagePath,
    blur,
    maskOpacity,
    cardOpacity,
    cardGlass,
  );
}

class CustomBackgroundNotifier extends Notifier<CustomBackgroundProps> {
  CustomBackgroundNotifier([this._initial = const CustomBackgroundProps()]);

  final CustomBackgroundProps _initial;

  @override
  CustomBackgroundProps build() => _initial;

  void update(
    CustomBackgroundProps Function(CustomBackgroundProps state) fn, {
    bool persist = true,
  }) {
    final next = fn(state);
    if (next == state) {
      return;
    }
    state = next;
    if (persist) {
      unawaited(CustomBackgroundProps.saveToPreferences(next));
    }
  }

  void persist() {
    unawaited(CustomBackgroundProps.saveToPreferences(state));
  }

  Future<bool> pickWallpaper() async {
    try {
      final picked = await FilePicker.pickFile(
        initialDirectory: await appPath.downloadDirPath,
      );
      if (picked == null) {
        return false;
      }
      final sourceName = picked.name;
      final ext = p.extension(sourceName).toLowerCase();
      if (!_allowedImageExts.contains(ext)) {
        return false;
      }
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        return false;
      }
      final homeDir = await appPath.homeDirPath;
      await _cleanupOldWallpapers(homeDir);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final destPath = p.join(homeDir, '$_wallpaperPrefix$timestamp$ext');
      await File(destPath).safeWriteAsBytes(bytes);
      update((s) => s.copyWith(enabled: true, imagePath: destPath));
      return true;
    } catch (e) {
      commonPrint.log('pick wallpaper error: $e', logLevel: LogLevel.warning);
      return false;
    }
  }

  Future<void> clearWallpaper() async {
    final oldPath = state.imagePath;
    update((s) => s.copyWith(enabled: false, imagePath: null));
    if (oldPath != null && oldPath.isNotEmpty) {
      try {
        final homeDir = await appPath.homeDirPath;
        if (p.isWithin(homeDir, oldPath)) {
          await safeDeletePath(oldPath);
        }
      } catch (_) {}
    }
  }

  void resetStyle() {
    update(
      (s) => s.copyWith(
        blur: CustomBackgroundProps.defaultBlur,
        maskOpacity: CustomBackgroundProps.defaultMaskOpacity,
        cardOpacity: CustomBackgroundProps.defaultCardOpacity,
        cardGlass: CustomBackgroundProps.defaultCardGlass,
      ),
    );
  }

  Future<void> _cleanupOldWallpapers(String homeDir) async {
    try {
      final dir = Directory(homeDir);
      if (!await dir.exists()) {
        return;
      }
      await for (final entity in dir.list()) {
        if (entity is File &&
            p.basename(entity.path).startsWith(_wallpaperPrefix)) {
          await entity.safeDelete();
        }
      }
    } catch (_) {}
  }
}

final customBackgroundProvider =
    NotifierProvider<CustomBackgroundNotifier, CustomBackgroundProps>(
      CustomBackgroundNotifier.new,
    );

ColorScheme applyCustomBackgroundToColorScheme(
  ColorScheme scheme,
  CustomBackgroundProps props,
) {
  if (!props.isActive) {
    return scheme;
  }
  final alpha = props.cardOpacity.clamp(0.25, 1.0).toDouble();
  if (scheme.brightness == Brightness.light) {
    return scheme.copyWith(
      surfaceBright: Color.lerp(
        Colors.white,
        scheme.surfaceBright,
        0.25,
      )!.withValues(alpha: alpha),
      surfaceContainerLow: Color.lerp(
        Colors.white,
        scheme.surfaceContainerLow,
        0.35,
      )!.withValues(alpha: (alpha * 0.92).clamp(0.2, 0.95)),
      surfaceContainer: Color.lerp(
        Colors.white,
        scheme.surfaceContainer,
        0.35,
      )!.withValues(alpha: (alpha * 0.85).clamp(0.18, 0.92)),
      surfaceContainerHigh: Color.lerp(
        Colors.white,
        scheme.surfaceContainerHigh,
        0.45,
      )!.withValues(alpha: (alpha * 0.92).clamp(0.22, 0.95)),
      surfaceContainerHighest: Color.lerp(
        Colors.white,
        scheme.surfaceContainerHighest,
        0.5,
      )!.withValues(alpha: (alpha * 0.96).clamp(0.25, 0.95)),
    );
  }
  return scheme.copyWith(
    surfaceBright: scheme.surfaceBright.withValues(alpha: alpha),
    surfaceContainerLow: scheme.surfaceContainerLow.withValues(
      alpha: (alpha * 0.92).clamp(0.2, 0.95),
    ),
    surfaceContainer: scheme.surfaceContainer.withValues(alpha: alpha),
    surfaceContainerHigh: scheme.surfaceContainerHigh.withValues(
      alpha: (alpha + 0.06).clamp(0.25, 0.96),
    ),
    surfaceContainerHighest: scheme.surfaceContainerHighest.withValues(
      alpha: (alpha + 0.1).clamp(0.28, 0.96),
    ),
  );
}

Widget buildCustomBackgroundLayer({
  required CustomBackgroundProps props,
  required Brightness brightness,
}) {
  final imagePath = props.imagePath;
  if (!props.enabled || imagePath == null || imagePath.isEmpty) {
    return const SizedBox.shrink();
  }
  final baseColor = brightness == Brightness.dark ? Colors.black : Colors.white;
  Widget image = Image.file(
    File(imagePath),
    key: ValueKey(imagePath),
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
  if (props.blur > 0.01) {
    image = ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: props.blur,
        sigmaY: props.blur,
        tileMode: TileMode.clamp,
      ),
      child: image,
    );
  }
  final maskAlpha = props.maskOpacity.clamp(0.0, 0.85).toDouble();
  return RepaintBoundary(
    child: Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: baseColor),
        image,
        if (maskAlpha > 0.001)
          ColoredBox(color: baseColor.withValues(alpha: maskAlpha)),
      ],
    ),
  );
}

ShapeBorder? _glassRimShape(ShapeBorder shape, Brightness brightness) {
  if (shape is! OutlinedBorder) {
    return null;
  }
  final isDark = brightness == Brightness.dark;
  return shape.copyWith(
    side: BorderSide(
      color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.58),
      width: isDark ? 0.9 : 1.0,
    ),
  );
}

Widget wrapGlassCard({
  required BuildContext context,
  required ShapeBorder shape,
  required bool active,
  required bool glass,
  required Widget child,
}) {
  if (!active) {
    return child;
  }
  final rimShape = _glassRimShape(shape, context.colorScheme.brightness);
  Widget result = child;
  if (rimShape != null) {
    result = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(shape: rimShape),
      child: result,
    );
  }
  if (!glass) {
    return result;
  }
  return ClipPath(
    clipper: ShapeBorderClipper(
      shape: shape,
      textDirection: Directionality.of(context),
    ),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
      child: result,
    ),
  );
}

class CustomBackgroundSection extends ConsumerWidget {
  const CustomBackgroundSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isZh = Localizations.localeOf(context).languageCode.startsWith('zh');
    final props = ref.watch(customBackgroundProvider);
    final notifier = ref.read(customBackgroundProvider.notifier);
    final hasImage = props.isActive || props.hasImage;
    final showReset = !props.isDefaultStyle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InfoHeader(
          info: Info(
            label: isZh ? '自定义壁纸' : 'Custom Wallpaper',
            glyph: AppGlyphs.photos,
          ),
          actions: [
            if (showReset)
              TonalButtonTheme(
                size: TonalButtonSize.section,
                child: ElasticPress(
                  child: IconButton(
                    tooltip: isZh ? '重置壁纸样式' : 'Reset wallpaper style',
                    onPressed: notifier.resetStyle,
                    icon: const GlyphIcon(AppGlyphs.reset),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: context.listInsets.page(top: infoSectionContentGap),
          child: Column(
            spacing: 8,
            children: [
              generateGroup([
                ListItem.toggle(
                  title: Text(isZh ? '启用自定义壁纸' : 'Enable custom wallpaper'),
                  value: props.enabled,
                  onChanged: (value) async {
                    if (value && !props.isActive) {
                      await notifier.pickWallpaper();
                    } else {
                      notifier.update((s) => s.copyWith(enabled: value));
                    }
                  },
                ),
                ListItem(
                  leading: _safeFileExists(props.imagePath)
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(
                            File(props.imagePath!),
                            key: ValueKey('thumb_${props.imagePath}'),
                            width: 44,
                            height: 28,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const GlyphIcon(AppGlyphs.photos),
                          ),
                        )
                      : const GlyphIcon(AppGlyphs.photos),
                  title: Text(
                    hasImage
                        ? (isZh ? '更换本地壁纸' : 'Change wallpaper')
                        : (isZh ? '选择本地壁纸' : 'Choose wallpaper'),
                  ),
                  subtitle: Text(
                    hasImage
                        ? p.basename(props.imagePath!)
                        : (isZh
                              ? '支持 PNG / JPG / WebP，建议浅色通透壁纸'
                              : 'PNG / JPG / WebP supported'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const GlyphIcon(AppGlyphs.chevronForward),
                  onTap: () => notifier.pickWallpaper(),
                ),
                if (hasImage)
                  ListItem(
                    leading: const GlyphIcon(AppGlyphs.delete),
                    title: Text(isZh ? '清除壁纸' : 'Clear wallpaper'),
                    onTap: () => notifier.clearWallpaper(),
                  ),
              ]),
              if (props.enabled && hasImage)
                _CustomBackgroundTuningCard(props: props, isZh: isZh),
            ],
          ),
        ),
      ],
    );
  }
}

class _CustomBackgroundTuningCard extends ConsumerWidget {
  const _CustomBackgroundTuningCard({required this.props, required this.isZh});

  final CustomBackgroundProps props;
  final bool isZh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(customBackgroundProvider.notifier);
    final colorScheme = context.colorScheme;
    final level = context.raisedSurfaceLevel;

    return Container(
      padding: EdgeInsets.all(context.listInsets.leading),
      decoration: ShapeDecoration(
        color: level.colorOf(colorScheme),
        shape: AppShape.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _SliderRow(
            label: isZh ? '背景模糊度' : 'Background blur',
            valueText: props.blur.round().toString(),
            value: props.blur,
            min: 0.0,
            max: 25.0,
            divisions: 25,
            badgeColor: level.next.colorOf(colorScheme),
            onChanged: (v) =>
                notifier.update((s) => s.copyWith(blur: v), persist: false),
            onChangeEnd: (_) => notifier.persist(),
          ),
          _SliderRow(
            label: isZh ? '遮罩浓度' : 'Overlay tint',
            valueText: '${(props.maskOpacity * 100).round()}%',
            value: props.maskOpacity,
            min: 0.0,
            max: 0.85,
            divisions: 17,
            badgeColor: level.next.colorOf(colorScheme),
            onChanged: (v) => notifier.update(
              (s) => s.copyWith(maskOpacity: v),
              persist: false,
            ),
            onChangeEnd: (_) => notifier.persist(),
          ),
          _SliderRow(
            label: isZh ? '卡片不透明度' : 'Card opacity',
            valueText: '${(props.cardOpacity * 100).round()}%',
            value: props.cardOpacity,
            min: 0.25,
            max: 1.0,
            divisions: 15,
            badgeColor: level.next.colorOf(colorScheme),
            onChanged: (v) => notifier.update(
              (s) => s.copyWith(cardOpacity: v),
              persist: false,
            ),
            onChangeEnd: (_) => notifier.persist(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isZh ? '卡片毛玻璃模糊' : 'Card frosted glass',
                style: AppTextStyle.subheadline.of(context),
              ),
              Switch(
                value: props.cardGlass,
                onChanged: (value) =>
                    notifier.update((s) => s.copyWith(cardGlass: value)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.badgeColor,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final Color badgeColor;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyle.subheadline.of(context)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: ShapeDecoration(
                color: badgeColor,
                shape: AppShape.full,
              ),
              child: Text(
                valueText,
                style: AppTextStyle.footnote
                    .of(context, emphasized: true)
                    .copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ],
        ),
        MediaQuery.withNoTextScaling(
          child: Slider(
            min: min,
            max: max,
            divisions: divisions,
            value: value.clamp(min, max).toDouble(),
            label: valueText,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
      ],
    );
  }
}
