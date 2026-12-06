import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/prayer_location.dart';

/// A city from the bundled GeoNames list (`assets/geo/cities.tsv`).
class City {
  const City({
    required this.name,
    required this.asciiName,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.population,
  });

  final String name;
  final String asciiName;
  final String countryCode;
  final double latitude;
  final double longitude;
  final String timezone;
  final int population;
}

/// Offline search and nearest-city lookup over the bundled city list.
class CityRepository {
  CityRepository(List<City> cities, Map<String, String> countryNames)
    : _cities = [...cities]
        ..sort((a, b) => b.population.compareTo(a.population)),
      _countryNames = countryNames {
    _names = [for (final c in _cities) foldDiacritics(c.name)];
    _ascii = [for (final c in _cities) c.asciiName.toLowerCase()];
  }

  final List<City> _cities;
  final Map<String, String> _countryNames;
  late final List<String> _names;
  late final List<String> _ascii;

  static CityRepository parse(String citiesTsv, String countriesTsv) {
    final cities = <City>[];
    for (final line in citiesTsv.split('\n')) {
      if (line.trim().isEmpty) continue;
      final c = line.split('\t');
      cities.add(
        City(
          name: c[0],
          asciiName: c[1],
          countryCode: c[2],
          latitude: double.parse(c[3]),
          longitude: double.parse(c[4]),
          timezone: c[5],
          population: int.parse(c[6].trim()),
        ),
      );
    }
    final countries = <String, String>{};
    for (final line in countriesTsv.split('\n')) {
      if (line.trim().isEmpty) continue;
      final c = line.split('\t');
      countries[c[0]] = c[1].trim();
    }
    return CityRepository(cities, countries);
  }

  /// Exact matches first, then prefix, then contains; each tier by
  /// population. Matches either the local or the ASCII name, ignoring case.
  List<City> search(String query, {int limit = 50}) {
    final q = foldDiacritics(query.trim());
    // GeoNames spells the holy cities "Makkah" / "Madinah"; accept the
    // common English spellings too.
    final alias = _aliases[q] ?? q;
    if (q.isEmpty) return _cities.take(limit).toList();
    final exact = <City>[], prefix = <City>[], contains = <City>[];
    for (var i = 0; i < _cities.length; i++) {
      final n = _names[i], a = _ascii[i];
      if (n == q || a == q || n == alias) {
        exact.add(_cities[i]);
      } else if (n.startsWith(q) || a.startsWith(q)) {
        prefix.add(_cities[i]);
      } else if (n.contains(q) || a.contains(q)) {
        contains.add(_cities[i]);
      }
    }
    return [...exact, ...prefix, ...contains].take(limit).toList();
  }

  City nearest(double latitude, double longitude) {
    var best = _cities.first;
    var bestDistance = double.infinity;
    for (final c in _cities) {
      final d = _haversine(latitude, longitude, c.latitude, c.longitude);
      if (d < bestDistance) {
        bestDistance = d;
        best = c;
      }
    }
    return best;
  }

  String countryName(String countryCode) =>
      _countryNames[countryCode] ?? countryCode;

  PrayerLocation toLocation(
    City city, {
    double? latitude,
    double? longitude,
    bool fromGps = false,
  }) => PrayerLocation(
    name: city.name,
    countryCode: city.countryCode,
    countryName: countryName(city.countryCode),
    latitude: latitude ?? city.latitude,
    longitude: longitude ?? city.longitude,
    timezone: city.timezone,
    fromGps: fromGps,
  );
}

const _aliases = {'mecca': 'makkah', 'medina': 'madinah'};

const _fold = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ă': 'a',
  'ą': 'a',
  'æ': 'ae',
  'ç': 'c',
  'ć': 'c',
  'č': 'c',
  'ď': 'd',
  'đ': 'd',
  'ð': 'd',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ė': 'e',
  'ę': 'e',
  'ě': 'e',
  'ğ': 'g',
  'ģ': 'g',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'į': 'i',
  'ı': 'i',
  'ķ': 'k',
  'ł': 'l',
  'ľ': 'l',
  'ļ': 'l',
  'ñ': 'n',
  'ń': 'n',
  'ň': 'n',
  'ņ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ő': 'o',
  'œ': 'oe',
  'ŕ': 'r',
  'ř': 'r',
  'ś': 's',
  'š': 's',
  'ş': 's',
  'ș': 's',
  'ß': 'ss',
  'ť': 't',
  'ţ': 't',
  'ț': 't',
  'þ': 'th',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ů': 'u',
  'ű': 'u',
  'ų': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
};

/// Lower-cases [s] and strips common Latin diacritics (ü→u, ł→l, ß→ss), so
/// "zurich" finds Zürich even though GeoNames spells it "Zuerich" in ASCII.
String foldDiacritics(String s) {
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    out.write(_fold[ch] ?? ch);
  }
  return out.toString();
}

double _haversine(double lat1, double lng1, double lat2, double lng2) {
  const toRad = math.pi / 180;
  final dLat = (lat2 - lat1) * toRad;
  final dLng = (lng2 - lng1) * toRad;
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1 * toRad) *
          math.cos(lat2 * toRad) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * math.asin(math.sqrt(a));
}

CityRepository _parseAssets((String, String) assets) =>
    CityRepository.parse(assets.$1, assets.$2);

/// The bundled city list, loaded and parsed off the UI thread on first use.
final cityRepositoryProvider = FutureProvider<CityRepository>((ref) async {
  final cities = await rootBundle.loadString('assets/geo/cities.tsv');
  final countries = await rootBundle.loadString('assets/geo/countries.tsv');
  return compute(_parseAssets, (cities, countries));
});
