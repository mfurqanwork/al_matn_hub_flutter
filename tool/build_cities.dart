// Builds the bundled city list used by the prayer-times feature.
//
// Usage:
//   dart run tool/build_cities.dart <cities15000.txt> <countryInfo.txt>
//
// Inputs come from https://download.geonames.org/export/dump/ (CC BY 4.0).
// Outputs:
//   assets/geo/cities.tsv     name, asciiName, countryCode, latitude,
//                             longitude, timezone, population (no header,
//                             sorted by population, descending)
//   assets/geo/countries.tsv  countryCode, countryName
import 'dart:io';

import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'Usage: dart run tool/build_cities.dart <cities15000.txt> <countryInfo.txt>',
    );
    exit(64);
  }
  tzdata.initializeTimeZones();

  final rows = <List<String>>[];
  var skipped = 0;
  for (final line in File(args[0]).readAsLinesSync()) {
    if (line.isEmpty) continue;
    final c = line.split('\t');
    final timezone = c[17];
    try {
      tz.getLocation(timezone);
    } catch (_) {
      skipped++;
      continue;
    }
    rows.add([
      _clean(c[1]),
      _clean(c[2]),
      c[8],
      double.parse(c[4]).toStringAsFixed(4),
      double.parse(c[5]).toStringAsFixed(4),
      timezone,
      c[14],
    ]);
  }
  rows.sort((a, b) => int.parse(b[6]).compareTo(int.parse(a[6])));

  final countries = <String>[];
  for (final line in File(args[1]).readAsLinesSync()) {
    if (line.isEmpty || line.startsWith('#')) continue;
    final c = line.split('\t');
    countries.add('${c[0]}\t${_clean(c[4])}');
  }

  Directory('assets/geo').createSync(recursive: true);
  File(
    'assets/geo/cities.tsv',
  ).writeAsStringSync('${rows.map((r) => r.join('\t')).join('\n')}\n');
  File(
    'assets/geo/countries.tsv',
  ).writeAsStringSync('${countries.join('\n')}\n');

  stdout.writeln(
    'kept ${rows.length}, skipped $skipped (unknown tz), '
    '${countries.length} countries',
  );
}

String _clean(String s) => s.replaceAll(RegExp(r'[\t\r\n]'), ' ').trim();
