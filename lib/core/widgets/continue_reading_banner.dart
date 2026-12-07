import 'package:flutter/material.dart';

class ContinueReadingBanner extends StatelessWidget {
  const ContinueReadingBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.onTap,
    this.background,
    this.foreground,
  });

  final String title;
  final String subtitle;
  final Widget leading;
  final VoidCallback onTap;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = foreground ?? theme.colorScheme.onSurface;
    return Material(
      color: background ?? theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: ink.withValues(alpha: 0.09)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        leading: IconTheme(
          data: IconThemeData(color: ink),
          child: leading,
        ),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(color: ink),
        ),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(color: ink),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: ink),
      ),
    );
  }
}
