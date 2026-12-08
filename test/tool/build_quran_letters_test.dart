import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/build_quran_letters.dart';

Future<String> qcfSource() async => qcfDataFile().readAsStringSync();

void main() {
  test('qcf source gives 604 pages totalling 325387', () async {
    final pages = pageLettersFromQcfSource(await qcfSource());
    expect(pages.length, 604);
    expect(pages.reduce((a, b) => a + b), 325387);
    expect(pages[0], 139);
    expect(pages[551], 693);
    expect(pages[603], 198);
  });

  test('committed asset matches the generator', () async {
    final asset =
        jsonDecode(File('assets/quran/page_letters.json').readAsStringSync())
            as Map<String, dynamic>;
    final pages = pageLettersFromQcfSource(await qcfSource());
    expect((asset['pages'] as List).cast<int>(), pages);
    expect(asset['total'], 325387);
  });
}
