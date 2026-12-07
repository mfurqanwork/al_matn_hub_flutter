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
}
