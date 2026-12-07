import 'dart:convert';

/// A stable notification id from what the alert is, when it fires and what it
/// says, so an edited time or text becomes a new id (the old one is
/// cancelled) while unchanged input keeps its id. FNV-1a 32-bit, kept positive
/// and non-zero. `String.hashCode` is not used: it isn't stable across runs.
int alertId(String key, DateTime atUtc, String title, String body) {
  final bytes = utf8.encode(
    '$key|${atUtc.millisecondsSinceEpoch}|$title|$body',
  );
  var hash = 0x811c9dc5;
  for (final b in bytes) {
    hash ^= b;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  final id = hash & 0x7fffffff;
  return id == 0 ? 1 : id;
}
