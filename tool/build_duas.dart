// Builds assets/duas/hisnul_muslim.json from Hisnul Muslim.
//
//   dart run tool/build_duas.dart --fetch   # download into tool/duas/source/
//   dart run tool/build_duas.dart           # convert and write the asset
//
// Sources: hisnmuslim.com's API (chapters, Arabic, English, repeat counts)
// and the Hugging Face set M-AI-C/hisnulmuslim (references). Categories and
// the book's evening variants are configured in tool/duas/*.json, as are the
// split tasbih counters, the words recited for repeated duas and English
// fixes, and the notes that move instructions out of the Arabic
// (tool/duas/notes.json). Transliteration comes from the Hugging Face rows,
// with cuts and hand-written lines in tool/duas/transliteration.json.
// Quranic verses come from qcf_quran_plus. Writes tool/duas_*_review.md
// for a person to check.
import 'dart:convert';
import 'dart:io';

import 'build_quran_letters.dart' show qcfDataFile;
import 'duas/convert.dart';

const _api = 'http://www.hisnmuslim.com/api';
const _hf =
    'https://datasets-server.huggingface.co/rows?dataset=M-AI-C/hisnulmuslim'
    '&config=default&split=train';
final _source = Directory('tool/duas/source');

Future<void> main(List<String> args) async {
  if (args.contains('--fetch')) await _fetch();
  _build();
}

Future<void> _fetch() async {
  final client = HttpClient();
  Future<String> get(String url) async {
    final response = await (await client.getUrl(Uri.parse(url))).close();
    if (response.statusCode != 200) {
      throw HttpException('${response.statusCode} for $url');
    }
    return utf8.decode(await response.expand((b) => b).toList());
  }

  Future<void> save(String name, String url) async {
    final file = File('${_source.path}/$name');
    await file.parent.create(recursive: true);
    await file.writeAsString(await get(url));
  }

  await save('en_index.json', '$_api/en/husn_en.json');
  final index = decodeLenient(
    File('${_source.path}/en_index.json').readAsStringSync(),
  );
  for (final c in (index.values.first as List)) {
    final id = c['ID'];
    await save('en/$id.json', '$_api/en/$id.json');
    await save('ar/$id.json', '$_api/ar/$id.json');
  }
  for (var offset = 0; offset < 300; offset += 100) {
    await save('hf_$offset.json', '$_hf&offset=$offset&length=100');
  }
  client.close();
  stdout.writeln('Fetched into ${_source.path}');
}

void _build() {
  Map<String, dynamic> read(String path) =>
      decodeLenient(File(path).readAsStringSync());

  final index = read('${_source.path}/en_index.json');
  final ids = [for (final c in (index.values.first as List)) c['ID'] as int];
  final references = <Map<String, dynamic>>[
    for (final f in _source.listSync().whereType<File>())
      if (f.uri.pathSegments.last.startsWith('hf_'))
        for (final r in (read(f.path)['rows'] as List))
          (r['row'] as Map).cast<String, dynamic>(),
  ];

  final result = convertDuaBook(
    enIndex: index,
    en: {for (final id in ids) id: read('${_source.path}/en/$id.json')},
    ar: {for (final id in ids) id: read('${_source.path}/ar/$id.json')},
    references: references,
    config: read('tool/duas/categories.json'),
    eveningOverrides: read('tool/duas/evening_overrides.json'),
    splits: read('tool/duas/splits.json'),
    recited: read('tool/duas/recited.json'),
    englishFixes: read('tool/duas/english_fixes.json'),
    notes: read('tool/duas/notes.json'),
    transliterations: read('tool/duas/transliteration.json'),
    harakat: read('tool/duas/harakat.json'),
    verses: versesFromQcfSource(qcfDataFile().readAsStringSync()),
  );
  if (result.missingRecited.isNotEmpty) {
    throw StateError(
      'Repeated duas with no entry in tool/duas/recited.json: '
      '${result.missingRecited.join(', ')}',
    );
  }

  if (result.missingTransliteration.isNotEmpty) {
    throw StateError(
      'Duas with no transliteration (add them to '
      'tool/duas/transliteration.json): '
      '${result.missingTransliteration.join(', ')}',
    );
  }

  final asset = File('assets/duas/hisnul_muslim.json');
  asset.parent.createSync(recursive: true);
  asset.writeAsStringSync(jsonEncode(result.json));
  File('tool/duas_evening_review.md').writeAsStringSync(result.eveningReview);
  File('tool/duas_quranic_review.md').writeAsStringSync(result.quranicReview);
  File('tool/duas_notes_review.md').writeAsStringSync(result.notesReview);
  File('tool/duas_harakat_review.md').writeAsStringSync(result.harakatReview);
  File(
    'tool/duas_transliteration_review.md',
  ).writeAsStringSync(result.transliterationReview);

  final duas = (result.json['duas'] as List).length;
  stdout
    ..writeln('Wrote ${asset.path}: $duas duas')
    ..writeln(
      'No reference (${result.unmatchedReferences.length}): '
      '${result.unmatchedReferences.join(', ')}',
    )
    ..writeln(
      'Reference Arabic starts differently '
      '(${result.mismatchedReferences.length}): '
      '${result.mismatchedReferences.join(', ')}',
    );
}
