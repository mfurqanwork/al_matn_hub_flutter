import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/day_totals.dart';

/// The app's own icon for a deed source: the Quran, the raised hands, the
/// scroll.
class SourceIcon extends StatelessWidget {
  const SourceIcon(this.source, {super.key, this.size = 32});

  final DeedSource source;
  final double size;

  @override
  Widget build(BuildContext context) => switch (source) {
    DeedSource.quran => Image.asset(
      'assets/icons/ic_quran.png',
      width: size,
      height: size,
    ),
    DeedSource.duas => SvgPicture.asset(
      'assets/icons/duas.svg',
      width: size,
      height: size,
    ),
    DeedSource.hadith => SvgPicture.asset(
      'assets/icons/hadith.svg',
      width: size,
      height: size,
    ),
  };
}
