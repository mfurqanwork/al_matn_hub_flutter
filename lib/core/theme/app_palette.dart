import 'package:flutter/material.dart';

/// The deep emerald behind white text: tap counters, today's timetable row,
/// the Now badge. The same in both themes, since the dark theme's primary is
/// too pale to carry white.
const emeraldFill = Color(0xFF176348);

/// The app's named colours, light and dark. Read with `context.palette`.
/// Colours that are the same in both modes (white on the emerald banners,
/// the banners themselves) stay where they are.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.card,
    required this.ink,
    required this.mutedInk,
    required this.divider,
    required this.emerald,
    required this.gold,
    required this.mushafPage,
    required this.mushafInk,
    required this.fill,
    required this.paper,
  });

  /// Behind every page.
  final Color background;

  /// Cards, app bars and sheets.
  final Color card;

  /// Main text and black icons.
  final Color ink;

  /// Secondary text.
  final Color mutedInk;
  final Color divider;

  /// The Islamic green for accents on a card.
  final Color emerald;
  final Color gold;

  /// The Quran page and its text.
  final Color mushafPage;
  final Color mushafInk;

  /// Text fields and chips on a card.
  final Color fill;

  /// The plain page behind lists of cards.
  final Color paper;

  static const light = AppPalette(
    background: Color(0xFFF6F5EF),
    card: Colors.white,
    ink: Color(0xFF1A1A1A),
    mutedInk: Color(0xFF757575), // grey.shade600
    divider: Color(0xFFE0E0E0), // grey.shade300
    emerald: Color(0xFF007A33),
    gold: Color(0xFFD4AF37),
    mushafPage: Colors.white,
    mushafInk: Color(0xFF1A1A1A),
    fill: Color(0xFFF5F5F5), // grey.shade100
    paper: Color(0xFFFAFAFA), // grey.shade50
  );

  static const dark = AppPalette(
    background: Color(0xFF101614),
    card: Color(0xFF1A221F),
    ink: Color(0xFFE8E6DF),
    mutedInk: Color(0xFFA3ABA6),
    divider: Color(0xFF2C3632),
    emerald: Color(0xFF4CC38A),
    gold: Color(0xFFD4AF37),
    mushafPage: Color(0xFF15130F),
    mushafInk: Color(0xFFEDE6D3),
    fill: Color(0xFF232C28),
    paper: Color(0xFF101614),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? card,
    Color? ink,
    Color? mutedInk,
    Color? divider,
    Color? emerald,
    Color? gold,
    Color? mushafPage,
    Color? mushafInk,
    Color? fill,
    Color? paper,
  }) => AppPalette(
    background: background ?? this.background,
    card: card ?? this.card,
    ink: ink ?? this.ink,
    mutedInk: mutedInk ?? this.mutedInk,
    divider: divider ?? this.divider,
    emerald: emerald ?? this.emerald,
    gold: gold ?? this.gold,
    mushafPage: mushafPage ?? this.mushafPage,
    mushafInk: mushafInk ?? this.mushafInk,
    fill: fill ?? this.fill,
    paper: paper ?? this.paper,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      card: mix(card, other.card),
      ink: mix(ink, other.ink),
      mutedInk: mix(mutedInk, other.mutedInk),
      divider: mix(divider, other.divider),
      emerald: mix(emerald, other.emerald),
      gold: mix(gold, other.gold),
      mushafPage: mix(mushafPage, other.mushafPage),
      mushafInk: mix(mushafInk, other.mushafInk),
      fill: mix(fill, other.fill),
      paper: mix(paper, other.paper),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppPalette &&
      other.background == background &&
      other.card == card &&
      other.ink == ink &&
      other.mutedInk == mutedInk &&
      other.divider == divider &&
      other.emerald == emerald &&
      other.gold == gold &&
      other.mushafPage == mushafPage &&
      other.mushafInk == mushafInk &&
      other.fill == fill &&
      other.paper == paper;

  @override
  int get hashCode => Object.hash(
    background,
    card,
    ink,
    mutedInk,
    divider,
    emerald,
    gold,
    mushafPage,
    mushafInk,
    fill,
    paper,
  );
}

extension PaletteX on BuildContext {
  /// The palette of the current theme; light when none is set (tests).
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
