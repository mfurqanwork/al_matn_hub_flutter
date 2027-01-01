import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// A quieter companion to the main adhkar banner. Text determines the height.
class CompactBannerTile extends StatelessWidget {
  const CompactBannerTile({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.palette;
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.divider),
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: emeraldFill,
                    child: icon,
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: colors.mutedInk,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  color: colors.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (value != null)
                Text(
                  value!,
                  style: TextStyle(
                    color: colors.emerald,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    subtitle!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
