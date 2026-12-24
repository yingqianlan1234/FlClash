import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:prism_ui/icons/icons.dart';

class NeonGlyph extends Glyph {
  const NeonGlyph(this.asset, super.shapes);

  final String asset;
}

class NeonIcon extends GlyphIcon {
  const NeonIcon(super.glyph, {super.key, super.fill, super.size, super.color});

  @override
  Widget build(BuildContext context) {
    final symbol = glyph;
    if (symbol is! NeonGlyph) return super.build(context);
    final theme = IconTheme.of(context);
    final ink = color ?? theme.color!;
    final side = size ?? theme.size ?? Glyph.size;
    return SvgPicture.asset(
      'assets/neon/${symbol.asset}.svg',
      width: side,
      height: side,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(
        ink.withValues(alpha: ink.a * (theme.opacity ?? 1)),
        BlendMode.srcIn,
      ),
      placeholderBuilder: (_) => super.build(context),
    );
  }
}
