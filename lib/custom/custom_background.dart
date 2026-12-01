import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

const wallpaperGlassSigma = 28.0;

const _customBackgroundKey = 'custom_background_props';
const _wallpaperPrefix = 'custom_wallpaper_';
const _unset = Object();
const _allowedImageExts = {'.png', '.jpg', '.jpeg', '.webp', '.bmp', '.gif'};
const _blurRange = (min: 0.0, max: 25.0, divisions: 25);
const _maskOpacityRange = (min: 0.0, max: 0.85, divisions: 17);
const _cardOpacityRange = (min: 0.25, max: 1.0, divisions: 15);
const _wallpaperSampleSize = Size.square(32);
const _thumbnailCorner = 6.0;

typedef _SliderRange = ({double min, double max, int divisions});
typedef _WallpaperBlurKey = ({String path, double sigma});
typedef _BlurredWallpaper = ({_WallpaperBlurKey key, ui.Image image});
typedef _WallpaperSample = ({Size size, double? brightness, double opacity});

@immutable
class CustomBackgroundProps {
  const CustomBackgroundProps({
    this.enabled = false,
    this.imagePath,
    this.blur = defaultBlur,
    this.maskOpacity = defaultMaskOpacity,
    this.cardOpacity = defaultCardOpacity,
    this.cardGlass = defaultCardGlass,
  }) : _wallpaper = null,
       _blurredWallpaper = null;

  const CustomBackgroundProps._({
    required this.enabled,
    required this.imagePath,
    required this.blur,
    required this.maskOpacity,
    required this.cardOpacity,
    required this.cardGlass,
    required _WallpaperSample? wallpaper,
    _BlurredWallpaper? blurredWallpaper,
  }) : _wallpaper = wallpaper,
       _blurredWallpaper = blurredWallpaper;

  static const defaultBlur = 0.0;
  static const defaultMaskOpacity = 0.08;
  static const defaultCardOpacity = 0.55;
  static const defaultCardGlass = true;

  final bool enabled;
  final String? imagePath;
  final double blur;
  final double maskOpacity;
  final double cardOpacity;
  final bool cardGlass;
  final _WallpaperSample? _wallpaper;
  final _BlurredWallpaper? _blurredWallpaper;

  bool get hasImage => imagePath != null && imagePath!.isNotEmpty;
  bool get imageAvailable => _wallpaper != null;
  bool get isActive => enabled && imageAvailable;

  double get _effectiveBlur =>
      isActive && cardGlass ? math.max(blur, wallpaperGlassSigma) : blur;

  _WallpaperBlurKey? get _blurKey {
    final path = imagePath;
    final sigma = _effectiveBlur;
    return isActive && path != null && sigma > 0.01
        ? (path: path, sigma: sigma)
        : null;
  }

  Color? maskedWallpaperColor(Brightness brightness) {
    final sample = _wallpaper;
    final average = sample?.brightness;
    if (!isActive || sample == null || average == null) {
      return null;
    }
    final baseColor = _wallpaperMaskColor(brightness);
    final overBase = average + baseColor.r * (1 - sample.opacity);
    final alpha = maskOpacity
        .clamp(_maskOpacityRange.min, _maskOpacityRange.max)
        .toDouble();
    final tint = (overBase * (1 - alpha) + baseColor.r * alpha)
        .clamp(0.0, 1.0)
        .toDouble();
    return Color.from(alpha: 1, red: tint, green: tint, blue: tint);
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
    return CustomBackgroundProps._(
      enabled: enabled ?? this.enabled,
      imagePath: identical(imagePath, _unset)
          ? this.imagePath
          : imagePath as String?,
      blur: blur ?? this.blur,
      maskOpacity: maskOpacity ?? this.maskOpacity,
      cardOpacity: cardOpacity ?? this.cardOpacity,
      cardGlass: cardGlass ?? this.cardGlass,
      wallpaper: identical(imagePath, _unset) || imagePath == this.imagePath
          ? _wallpaper
          : null,
      blurredWallpaper: _blurredWallpaper,
    );
  }

  CustomBackgroundProps _withWallpaper(
    _WallpaperSample? wallpaper, {
    _BlurredWallpaper? blurred,
  }) => CustomBackgroundProps._(
    enabled: enabled,
    imagePath: imagePath,
    blur: blur,
    maskOpacity: maskOpacity,
    cardOpacity: cardOpacity,
    cardGlass: cardGlass,
    wallpaper: wallpaper,
    blurredWallpaper: blurred,
  );

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'imagePath': imagePath,
    'blur': blur,
    'maskOpacity': maskOpacity,
    'cardOpacity': cardOpacity,
    'cardGlass': cardGlass,
  };

  factory CustomBackgroundProps.fromJson(Map<String, dynamic> json) {
    double readDouble(String key, double fallback, _SliderRange range) {
      final raw = json[key];
      if (raw is num && raw.isFinite) {
        return raw.toDouble().clamp(range.min, range.max).toDouble();
      }
      return fallback;
    }

    final rawPath = json['imagePath'];
    return CustomBackgroundProps(
      enabled: json['enabled'] == true,
      imagePath: rawPath is String && rawPath.isNotEmpty ? rawPath : null,
      blur: readDouble('blur', defaultBlur, _blurRange),
      maskOpacity: readDouble(
        'maskOpacity',
        defaultMaskOpacity,
        _maskOpacityRange,
      ),
      cardOpacity: readDouble(
        'cardOpacity',
        defaultCardOpacity,
        _cardOpacityRange,
      ),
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
            other.cardGlass == cardGlass &&
            other._wallpaper == _wallpaper &&
            other._blurredWallpaper == _blurredWallpaper;
  }

  @override
  int get hashCode => Object.hash(
    enabled,
    imagePath,
    blur,
    maskOpacity,
    cardOpacity,
    cardGlass,
    _wallpaper,
    _blurredWallpaper,
  );
}

Future<_WallpaperSample?> _readWallpaper(
  String? path, {
  _WallpaperSample? previous,
}) async {
  if (path == null || path.isEmpty) {
    return null;
  }
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  try {
    if (!await File(path).exists()) {
      return null;
    }
    if (previous != null) {
      return previous;
    }
    buffer = await ui.ImmutableBuffer.fromFilePath(path);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final size = Size(
      descriptor.width.toDouble(),
      descriptor.height.toDouble(),
    );
    final sampleSize = _decodeSize(size, _wallpaperSampleSize, BoxFit.contain);
    if (sampleSize.isEmpty) {
      return (size: size, brightness: null, opacity: 1.0);
    }
    codec = await descriptor.instantiateCodec(
      targetWidth: sampleSize.width.ceil(),
      targetHeight: sampleSize.height.ceil(),
    );
    image = (await codec.getNextFrame()).image;
    final pixels = await image.toByteData().onError<Exception>((_, _) => null);
    if (pixels == null) {
      return (size: size, brightness: null, opacity: 1.0);
    }
    var red = 0;
    var green = 0;
    var blue = 0;
    var alpha = 0;
    for (var offset = 0; offset < pixels.lengthInBytes; offset += 4) {
      red += pixels.getUint8(offset);
      green += pixels.getUint8(offset + 1);
      blue += pixels.getUint8(offset + 2);
      alpha += pixels.getUint8(offset + 3);
    }
    final total = image.width * image.height * 255;
    if (total == 0) {
      return (size: size, brightness: null, opacity: 1.0);
    }
    return (
      size: size,
      brightness: (0.2126 * red + 0.7152 * green + 0.0722 * blue) / total,
      opacity: alpha / total,
    );
  } on Exception {
    return null;
  } finally {
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

Future<ui.Image> _renderBlurredWallpaper(
  _WallpaperBlurKey key,
  Size sourceSize,
) async {
  final view = ui.PlatformDispatcher.instance.views.firstOrNull;
  final viewport = view == null
      ? Size.zero
      : view.physicalSize / view.devicePixelRatio;
  const maxSize = Size.square(2048);
  final fittedSize = _decodeSize(
    sourceSize,
    viewport.isEmpty ? maxSize : viewport,
    BoxFit.cover,
  );
  final decodeSize = _decodeSize(fittedSize, maxSize, BoxFit.contain);
  final buffer = await ui.ImmutableBuffer.fromFilePath(key.path);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  ui.Picture? picture;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    codec = await descriptor.instantiateCodec(
      targetWidth: decodeSize.width.ceil(),
      targetHeight: decodeSize.height.ceil(),
    );
    image = (await codec.getNextFrame()).image;
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, imageSize, viewport);
    final scale = viewport.isEmpty
        ? 1.0
        : fitted.destination.width / fitted.source.width;
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..scale(1 / scale)
      ..drawImageRect(
        image,
        Offset.zero & imageSize,
        Offset.zero & (imageSize * scale),
        ui.Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: key.sigma,
            sigmaY: key.sigma,
            tileMode: TileMode.clamp,
          ),
      );
    picture = recorder.endRecording();
    return await picture.toImage(image.width, image.height);
  } finally {
    picture?.dispose();
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

class CustomBackgroundNotifier extends Notifier<CustomBackgroundProps> {
  CustomBackgroundNotifier([this._initial = const CustomBackgroundProps()]);

  final CustomBackgroundProps _initial;
  StreamSubscription<FileSystemEvent>? _wallpaperEvents;
  Timer? _blurTimer;
  _BlurredWallpaper? _blurredWallpaper;
  var _validation = 0;
  var _blurGeneration = 0;
  var _picking = false;

  static Future<CustomBackgroundProps> loadInitial() async {
    final props = await CustomBackgroundProps.loadFromPreferences();
    return props._withWallpaper(await _readWallpaper(props.imagePath));
  }

  @override
  CustomBackgroundProps build() {
    ref.onDispose(() {
      _validation++;
      _blurGeneration++;
      _blurTimer?.cancel();
      _blurredWallpaper?.image.dispose();
      _blurredWallpaper = null;
      unawaited(_wallpaperEvents?.cancel());
    });
    _watchWallpaper(_initial.imagePath);
    _scheduleBlur(_initial, Duration.zero);
    if (_initial.hasImage) {
      scheduleMicrotask(() {
        if (ref.mounted) {
          unawaited(_validateWallpaper());
        }
      });
    }
    return _initial;
  }

  void _scheduleBlur(CustomBackgroundProps props, Duration delay) {
    final generation = ++_blurGeneration;
    _blurTimer?.cancel();
    final key = props._blurKey;
    final size = props._wallpaper?.size;
    if (key != null && size != null && !size.isEmpty) {
      _blurTimer = Timer(
        delay,
        () => unawaited(_generateBlur(key, size, generation)),
      );
    }
  }

  Future<void> _generateBlur(
    _WallpaperBlurKey key,
    Size size,
    int generation,
  ) async {
    try {
      final image = await _renderBlurredWallpaper(key, size);
      if (!ref.mounted || generation != _blurGeneration) {
        image.dispose();
        return;
      }
      final blurred = (key: key, image: image);
      _blurredWallpaper = blurred;
      state = state._withWallpaper(state._wallpaper, blurred: blurred);
    } on Exception catch (error) {
      commonPrint.log(
        'blur wallpaper error: $error',
        logLevel: LogLevel.warning,
      );
    }
  }

  void _setWallpaperState(
    CustomBackgroundProps next, {
    Duration blurDelay = Duration.zero,
  }) {
    if (next._blurKey == state._blurKey &&
        next._wallpaper == state._wallpaper) {
      state = next;
      return;
    }
    final oldImage = _blurredWallpaper?.image;
    _blurredWallpaper = null;
    _scheduleBlur(next, blurDelay);
    state = next._withWallpaper(next._wallpaper);
    oldImage?.dispose();
  }

  void _watchWallpaper(String? path) {
    unawaited(_wallpaperEvents?.cancel());
    _wallpaperEvents = null;
    if (path == null || path.isEmpty || !FileSystemEntity.isWatchSupported) {
      return;
    }
    final file = File(p.absolute(path));
    void validate() {
      if (ref.mounted && state.imagePath == path) {
        unawaited(_validateWallpaper());
      }
    }

    try {
      final directory = file.parent;
      _wallpaperEvents = directory
          .watch(events: FileSystemEvent.delete | FileSystemEvent.move)
          .listen(
            (event) {
              if (p.equals(event.path, file.path) ||
                  p.equals(event.path, directory.path)) {
                validate();
              }
            },
            onError: (Object _) => validate(),
            onDone: validate,
          );
    } on FileSystemException {
      // Initial and explicit changes still validate the path.
    }
  }

  Future<void> _validateWallpaper() async {
    final validation = ++_validation;
    final wallpaper = await _readWallpaper(
      state.imagePath,
      previous: state._wallpaper,
    );
    if (ref.mounted &&
        validation == _validation &&
        wallpaper != state._wallpaper) {
      _setWallpaperState(state._withWallpaper(wallpaper));
    }
  }

  void _imageFailedAfterFrame(String path) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.mounted && state.imagePath == path && state.imageAvailable) {
        _validation++;
        _setWallpaperState(state._withWallpaper(null));
      }
    });
  }

  void update(
    CustomBackgroundProps Function(CustomBackgroundProps state) fn, {
    bool persist = true,
  }) {
    final previous = state;
    final next = fn(previous);
    if (next == previous) {
      return;
    }
    _setWallpaperState(
      next,
      blurDelay: persist ? Duration.zero : const Duration(milliseconds: 180),
    );
    final pathChanged = next.imagePath != previous.imagePath;
    if (pathChanged) {
      _watchWallpaper(next.imagePath);
    }
    if (pathChanged || next.enabled != previous.enabled) {
      unawaited(_validateWallpaper());
    }
    if (persist) {
      unawaited(CustomBackgroundProps.saveToPreferences(next));
    }
  }

  void persist() {
    unawaited(CustomBackgroundProps.saveToPreferences(state));
  }

  Future<bool> pickWallpaper() async {
    if (_picking) {
      return false;
    }
    _picking = true;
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
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final destPath = p.join(homeDir, '$_wallpaperPrefix$timestamp$ext');
      final file = await File(destPath).safeWriteAsBytes(bytes);
      final wallpaper = await _readWallpaper(destPath);
      if (wallpaper == null || !ref.mounted) {
        await file.safeDelete();
        return false;
      }
      update(
        (s) => s
            .copyWith(enabled: true, imagePath: destPath)
            ._withWallpaper(wallpaper),
      );
      await _cleanupOldWallpapers(homeDir, keep: destPath);
      return true;
    } catch (e) {
      commonPrint.log('pick wallpaper error: $e', logLevel: LogLevel.warning);
      return false;
    } finally {
      _picking = false;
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

  Future<void> _cleanupOldWallpapers(
    String homeDir, {
    required String keep,
  }) async {
    try {
      final dir = Directory(homeDir);
      if (!await dir.exists()) {
        return;
      }
      await for (final entity in dir.list()) {
        if (entity is File &&
            !p.equals(entity.path, keep) &&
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
  double cardOpacity,
) {
  final alpha = cardOpacity
      .clamp(_cardOpacityRange.min, _cardOpacityRange.max)
      .toDouble();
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

Color _wallpaperMaskColor(Brightness brightness) =>
    brightness == Brightness.dark ? Colors.black : Colors.white;

Color wallpaperScrimColor(ColorScheme scheme) =>
    (scheme.brightness == Brightness.dark ? scheme.scrim : scheme.surface)
        .withValues(alpha: 0.38);

Size _decodeSize(Size source, Size target, BoxFit fit) {
  if (source.isEmpty || target.isEmpty) {
    return Size.zero;
  }
  final fitted = applyBoxFit(fit, source, target);
  return source * math.min(1.0, fitted.destination.width / fitted.source.width);
}

class CustomBackgroundLayer extends ConsumerWidget {
  const CustomBackgroundLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallpaper = ref.watch(
      customBackgroundProvider.select(
        (state) => (
          path: state.imagePath,
          size: state._wallpaper?.size,
          blur: state._effectiveBlur,
          blurredImage: state._blurredWallpaper?.key == state._blurKey
              ? state._blurredWallpaper?.image
              : null,
          maskOpacity: state.maskOpacity,
        ),
      ),
    );
    final path = wallpaper.path;
    final size = wallpaper.size;
    final viewport = MediaQuery.sizeOf(context);
    if (path == null || size == null || viewport.isEmpty) {
      return const SizedBox.shrink();
    }
    final decodeSize = _decodeSize(
      size,
      viewport * MediaQuery.devicePixelRatioOf(context),
      BoxFit.cover,
    );
    final notifier = ref.read(customBackgroundProvider.notifier);
    final baseColor = _wallpaperMaskColor(context.colorScheme.brightness);
    final blurredImage = wallpaper.blurredImage;
    final image = blurredImage != null
        ? RawImage(
            image: blurredImage,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          )
        : Image.file(
            File(path),
            key: ValueKey(path),
            cacheWidth: decodeSize.width.ceil(),
            cacheHeight: decodeSize.height.ceil(),
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) {
              notifier._imageFailedAfterFrame(path);
              return const SizedBox.shrink();
            },
          );
    final blur = wallpaper.blur;
    final maskAlpha = wallpaper.maskOpacity
        .clamp(_maskOpacityRange.min, _maskOpacityRange.max)
        .toDouble();
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: baseColor),
          if (blurredImage == null && blur > 0.01)
            ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: blur,
                sigmaY: blur,
                tileMode: TileMode.clamp,
              ),
              child: image,
            )
          else
            image,
          if (maskAlpha > 0.001)
            ColoredBox(color: baseColor.withValues(alpha: maskAlpha)),
        ],
      ),
    );
  }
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
    child: result,
  );
}

class CustomBackgroundSection extends ConsumerWidget {
  const CustomBackgroundSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isZh = Localizations.localeOf(context).languageCode.startsWith('zh');
    final props = ref.watch(customBackgroundProvider);
    final notifier = ref.read(customBackgroundProvider.notifier);
    final hasImage = props.hasImage;
    final path = props.imagePath;
    final size = props._wallpaper?.size;
    const thumbnailSize = Size(44, 28);
    final thumbnailDecodeSize = size == null
        ? null
        : _decodeSize(
            size,
            thumbnailSize * MediaQuery.devicePixelRatioOf(context),
            BoxFit.cover,
          );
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
                    if (value && !props.imageAvailable) {
                      await notifier.pickWallpaper();
                    } else {
                      notifier.update((s) => s.copyWith(enabled: value));
                    }
                  },
                ),
                ListItem(
                  leading: path != null && thumbnailDecodeSize != null
                      ? ClipRSuperellipse(
                          borderRadius: AppRadius.all(_thumbnailCorner),
                          child: Image.file(
                            File(path),
                            key: ValueKey(path),
                            width: thumbnailSize.width,
                            height: thumbnailSize.height,
                            cacheWidth: thumbnailDecodeSize.width.ceil(),
                            cacheHeight: thumbnailDecodeSize.height.ceil(),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) {
                              notifier._imageFailedAfterFrame(path);
                              return const GlyphIcon(AppGlyphs.photos);
                            },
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
              if (props.isActive)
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
            label: _SliderLabel.blur,
            value: props.blur,
            onChanged: (v) =>
                notifier.update((s) => s.copyWith(blur: v), persist: false),
          ),
          _SliderRow(
            label: _SliderLabel.maskOpacity,
            value: props.maskOpacity,
            onChanged: (v) => notifier.update(
              (s) => s.copyWith(maskOpacity: v),
              persist: false,
            ),
          ),
          _SliderRow(
            label: _SliderLabel.cardOpacity,
            value: props.cardOpacity,
            onChanged: (v) => notifier.update(
              (s) => s.copyWith(cardOpacity: v),
              persist: false,
            ),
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

enum _SliderLabel {
  blur('背景模糊度', 'Background blur', _blurRange),
  maskOpacity('遮罩浓度', 'Overlay tint', _maskOpacityRange),
  cardOpacity('卡片不透明度', 'Card opacity', _cardOpacityRange);

  const _SliderLabel(this.zh, this.en, this.range);

  final String zh;
  final String en;
  final _SliderRange range;
}

class _SliderRow extends ConsumerWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final _SliderLabel label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = context.colorScheme;
    final isZh = Localizations.localeOf(context).languageCode.startsWith('zh');
    final range = label.range;
    final valueText = label == _SliderLabel.blur
        ? value.round().toString()
        : '${(value * 100).round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isZh ? label.zh : label.en,
              style: AppTextStyle.subheadline.of(context),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: ShapeDecoration(
                color: context.raisedSurfaceLevel.next.colorOf(colorScheme),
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
            min: range.min,
            max: range.max,
            divisions: range.divisions,
            value: value.clamp(range.min, range.max).toDouble(),
            label: valueText,
            onChanged: onChanged,
            onChangeEnd: (_) =>
                ref.read(customBackgroundProvider.notifier).persist(),
          ),
        ),
      ],
    );
  }
}
