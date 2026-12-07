import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';

import '../../domain/dua_models.dart';
import '../dua_category_style.dart';

/// A coloured tile on the Duas home grid: icon top right, title bottom left.
class DuaCategoryCard extends StatelessWidget {
  const DuaCategoryCard({
    super.key,
    required this.category,
    required this.onTap,
  });

  final DuaCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: duaCategoryColor(category.style),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: SvgPicture.asset(
                  'assets/images/dua_categories/${category.id}.svg',
                  width: 64,
                  height: 48,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stack) => Icon(
                    duaCategoryIcon(category.icon),
                    size: 48,
                    color: Colors.white70,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                category.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
