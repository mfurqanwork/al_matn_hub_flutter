// Builds assets/quran/page_letters.json: the letters on each of the 604
// mushaf pages, for the hasanat of a recited page (10 per letter).
//
//   dart run tool/build_quran_letters.dart
//
// Source: the Uthmani `aya_text` and `page` of qcf_quran_plus's data file,
// the same QCF pages the Quran reader shows.
import 'dart:convert';
import 'dart:io';

import 'package:al_matn_hub_flutter/features/hasanat/domain/letter_count.dart';

const _pages = 604;

/// Letters per page (index 0 is page 1) from the Dart source of
/// `package:qcf_quran_plus/src/data/quran_data.dart`.
List<int> pageLettersFromQcfSource(String dartSource) {
  final record = RegExp(
    r'"page":\s*(\d+),.*?"aya_text":\s*"([^"]*)"',
    dotAll: true,
  );
  final pages = List.filled(_pages, 0);
  for (final m in record.allMatches(dartSource)) {
    final page = int.parse(m.group(1)!);
    pages[page - 1] += countArabicLetters(m.group(2)!);
  }
  return pages;
}

/// The qcf_quran_plus data file, found through `.dart_tool/package_config.json`
/// (run from the project root).
File qcfDataFile() {
  final config = File('.dart_tool/package_config.json');
  final packages = (jsonDecode(config.readAsStringSync()) as Map)['packages'];
  final qcf = (packages as List).cast<Map>().firstWhere(
    (p) => p['name'] == 'qcf_quran_plus',
  );
  final rootUri = qcf['rootUri'] as String;
  final root = config.uri.resolve(
    rootUri.endsWith('/') ? rootUri : '$rootUri/',
  );
  return File.fromUri(
    root.resolve('${qcf['packageUri']}src/data/quran_data.dart'),
  );
}

Future<void> main() async {
  final pages = pageLettersFromQcfSource(qcfDataFile().readAsStringSync());
  final total = pages.reduce((a, b) => a + b);
  final asset = File('assets/quran/page_letters.json');
  asset.parent.createSync(recursive: true);
  asset.writeAsStringSync(
    jsonEncode({
      'source': 'qcf_quran_plus aya_text (Uthmani, KFGQPC Hafs)',
      'total': total,
      'pages': pages,
    }),
  );
  stdout.writeln(
    'Wrote ${asset.path}: $total letters on ${pages.length} pages',
  );
}
