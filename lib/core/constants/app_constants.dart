/// App-wide compile-time constants.
abstract final class AppConstants {
  /// Total readable Mushaf pages (1–604).
  static const int totalPages = 604;

  /// Total Juz count in the Quran.
  static const int totalJuz = 30;

  /// Total Surah count in the Quran.
  static const int totalSurahs = 114;

  // ── SharedPreferences keys ──────────────────────────────────────────────
  static const String prefLastReadPage = 'last_read_page';
  static const String prefBookmarks = 'bookmarks';
  static const String prefQuranAutoTracing = 'quran_auto_tracing';
  static const String prefHadithAutoTracing = 'hadith_auto_tracing';
  static const String prefPrayerAutoDetect = 'prayer_auto_detect';
  static const String prefPrayerLocation = 'prayer_location';
  static const String prefPrayerMethod = 'prayer_method';
  static const String prefPrayerAsr = 'prayer_asr';
  static const String prefHijriAdjustment = 'prayer_hijri_adjustment';
  static const String prefNotificationsAllowed = 'notifications_allowed';
  static const String prefNotificationsExact = 'notifications_exact';

  /// Followed by a NotificationKind name, e.g. `notification_kind_dhuhr`.
  static const String prefNotificationKindPrefix = 'notification_kind_';

  /// Followed by an AdhkarKind name, e.g. `adhkar_progress_morning`.
  static const String prefAdhkarProgressPrefix = 'adhkar_progress_';
  static const String prefDuaFavourites = 'dua_favourites';
  static const String prefDuaFontScale = 'dua_font_scale';
  static const String prefDuaShowTransliteration = 'dua_show_transliteration';
  static const String prefMasjidSettings = 'masjid_settings';
  static const String prefShowHasanatNote = 'hasanat_show_while_reading';
  static const String prefHabitGoals = 'habit_goals';
  static const String prefThemeMode = 'theme_mode';
}
