import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum BrandGlyph { home, quran, hadith, duas, bookmarks, settings, search }

class BrandIcon extends StatelessWidget {
  const BrandIcon(this.glyph, {super.key, this.size = 24, this.color});
  final BrandGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/${glyph.name}.svg',
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(
      color ??
          IconTheme.of(context).color ??
          Theme.of(context).colorScheme.onSurfaceVariant,
      BlendMode.srcIn,
    ),
  );
}
