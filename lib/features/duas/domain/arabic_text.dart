/// Checks on the Arabic text of the duas.
library;

final _letters = RegExp('[ء-ي]');
final _harakat = RegExp('[ً-ْٰ]');

/// Quranic disjoined letters such as ﴿الم﴾, written without harakat.
final _disjoined = RegExp('﴿[ء-ي]{1,5}﴾');

/// Whether [arabic] has a word of three or more letters with no haraka,
/// apart from the Quran's disjoined letters.
bool hasBareWord(String arabic) {
  final text = arabic.replaceAll(_disjoined, ' ');
  for (final word in text.split(RegExp(r'\s+'))) {
    if (_letters.allMatches(word).length >= 3 && !_harakat.hasMatch(word)) {
      return true;
    }
  }
  return false;
}
