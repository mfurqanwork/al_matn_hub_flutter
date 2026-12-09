import 'package:flutter/material.dart';
import '../../../../core/theme/app_palette.dart';

/// A row of dots under a pager; the dot at [index] is larger and coloured.
class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 8 : 6,
            height: i == index ? 8 : 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == index ? primary : context.palette.divider,
            ),
          ),
      ],
    );
  }
}
