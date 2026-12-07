/// Arabic reduced to bare letters for matching and search: harakat, tatweel
/// and punctuation dropped; alef forms, alef maqsura and ta marbuta unified.
/// Pure Dart (no Flutter), so the `tool/` converter can use it too.
String normalizeArabic(String s) {
  final bare = s
      .replaceAll(RegExp('[ً-ٰٟـ]'), '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp('[^ء-ي ]'), ' ');
  return bare.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).join(' ');
}
