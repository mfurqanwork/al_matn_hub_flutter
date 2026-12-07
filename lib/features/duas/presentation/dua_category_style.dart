import 'package:flutter/material.dart';

/// Card fills for the `style` keys in `tool/duas/categories.json`. Muted, so
/// white text reads on all of them.
const duaCategoryColors = <String, Color>{
  'teal': Color(0xFF2E6B73),
  'plum': Color(0xFF5B4E7A),
  'forest': Color(0xFF2F5D50),
  'ochre': Color(0xFF8A6A2F),
  'navy': Color(0xFF34466E),
  'wine': Color(0xFF6E3B4A),
  'olive': Color(0xFF5E6B3A),
  'slate': Color(0xFF4A5A6A),
  'clay': Color(0xFF7A5446),
  'moss': Color(0xFF3F6B4E),
};

/// Icons for the `icon` keys in `tool/duas/categories.json`.
const duaCategoryIcons = <String, IconData>{
  'wb_sunny_rounded': Icons.wb_sunny_rounded,
  'nights_stay_rounded': Icons.nights_stay_rounded,
  'wb_twilight_rounded': Icons.wb_twilight_rounded,
  'bedtime_rounded': Icons.bedtime_rounded,
  'mosque_rounded': Icons.mosque_rounded,
  'campaign_rounded': Icons.campaign_rounded,
  'water_drop_rounded': Icons.water_drop_rounded,
  'home_rounded': Icons.home_rounded,
  'checkroom_rounded': Icons.checkroom_rounded,
  'sentiment_dissatisfied_rounded': Icons.sentiment_dissatisfied_rounded,
  'gavel_rounded': Icons.gavel_rounded,
  'shield_rounded': Icons.shield_rounded,
  'visibility_rounded': Icons.visibility_rounded,
  'account_balance_wallet_rounded': Icons.account_balance_wallet_rounded,
  'replay_rounded': Icons.replay_rounded,
  'psychology_rounded': Icons.psychology_rounded,
  'healing_rounded': Icons.healing_rounded,
  'spa_rounded': Icons.spa_rounded,
  'child_care_rounded': Icons.child_care_rounded,
  'favorite_rounded': Icons.favorite_rounded,
  'thunderstorm_rounded': Icons.thunderstorm_rounded,
  'dark_mode_rounded': Icons.dark_mode_rounded,
  'restaurant_rounded': Icons.restaurant_rounded,
  'sick_rounded': Icons.sick_rounded,
  'groups_rounded': Icons.groups_rounded,
  'volunteer_activism_rounded': Icons.volunteer_activism_rounded,
  'flight_rounded': Icons.flight_rounded,
  'place_rounded': Icons.place_rounded,
  'pets_rounded': Icons.pets_rounded,
  'auto_awesome_rounded': Icons.auto_awesome_rounded,
};

Color duaCategoryColor(String style) =>
    duaCategoryColors[style] ?? duaCategoryColors['teal']!;

IconData duaCategoryIcon(String icon) =>
    duaCategoryIcons[icon] ?? Icons.menu_book_rounded;
