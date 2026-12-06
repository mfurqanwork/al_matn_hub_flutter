import 'dart:io';

import 'package:al_matn_hub_flutter/features/prayer_times/data/city_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const citiesTsv =
    'Karachi\tKarachi\tPK\t24.8608\t67.0104\tAsia/Karachi\t14000000\n'
    'Lahore\tLahore\tPK\t31.5580\t74.3507\tAsia/Karachi\t13004135\n'
    'São Paulo\tSao Paulo\tBR\t-23.5475\t-46.6361\tAmerica/Sao_Paulo\t12400232\n'
    'Dubai\tDubai\tAE\t25.0772\t55.3093\tAsia/Dubai\t3790000\n'
    'Lahore Cantonment\tLahore Cantonment\tPK\t31.5200\t74.3900\tAsia/Karachi\t300000\n';
const countriesTsv = 'BR\tBrazil\nPK\tPakistan\nAE\tUnited Arab Emirates\n';

void main() {
  final repo = CityRepository.parse(citiesTsv, countriesTsv);

  test('search ignores accents', () {
    expect(repo.search('sao paulo').first.name, 'São Paulo');
  });

  test('search ranks exact before prefix and ignores case', () {
    expect(repo.search('LAHORE').map((c) => c.name).toList(), [
      'Lahore',
      'Lahore Cantonment',
    ]);
  });

  test('empty search returns cities by population', () {
    final all = repo.search('');
    expect(all.length, 5);
    expect(all.first.name, 'Karachi');
    expect(all.last.name, 'Lahore Cantonment');
  });

  test('nearest finds the closest city', () {
    expect(repo.nearest(31.56, 74.34).name, 'Lahore');
    expect(repo.nearest(25.2, 55.27).name, 'Dubai');
  });

  test('toLocation keeps GPS coordinates and labels with the city', () {
    final lahore = repo.search('Lahore').first;
    final loc = repo.toLocation(
      lahore,
      latitude: 31.6,
      longitude: 74.4,
      fromGps: true,
    );
    expect(loc.latitude, 31.6);
    expect(loc.longitude, 74.4);
    expect(loc.label, 'Lahore, Pakistan');
    expect(loc.timezone, 'Asia/Karachi');
    expect(loc.fromGps, isTrue);
  });

  test('toLocation without GPS uses the city coordinates', () {
    final dubai = repo.search('dubai').first;
    final loc = repo.toLocation(dubai);
    expect(loc.latitude, 25.0772);
    expect(loc.fromGps, isFalse);
  });

  test('search folds umlauts that GeoNames spells out', () {
    final r = CityRepository.parse(
      'Lake Zurich\tLake Zurich\tUS\t42.19\t-88.09\tAmerica/Chicago\t20000\n'
          'Zürich\tZuerich\tCH\t47.3667\t8.55\tEurope/Zurich\t341730\n'
          'Köln\tKoeln\tDE\t50.9333\t6.95\tEurope/Berlin\t963395\n',
      'CH\tSwitzerland\nDE\tGermany\nUS\tUnited States\n',
    );
    expect(r.search('zurich').first.name, 'Zürich');
    expect(r.search('koln').map((c) => c.name), ['Köln']);
  });

  test('common English spellings find the holy cities', () {
    final r = CityRepository.parse(
      'Medina\tMedina\tUS\t41.1\t-81.8\tAmerica/New_York\t26000\n'
      'Makkah\tMakkah\tSA\t21.4266\t39.8256\tAsia/Riyadh\t1578722\n'
      'Madinah\tMadinah\tSA\t24.4686\t39.6142\tAsia/Riyadh\t1300000\n',
      'SA\tSaudi Arabia\nUS\tUnited States\n',
    );
    expect(r.search('mecca').first.name, 'Makkah');
    expect(r.search('Medina').first.name, 'Madinah');
  });

  test('unknown country falls back to its code', () {
    expect(repo.countryName('XX'), 'XX');
  });

  test('bundled asset parses', () {
    final real = CityRepository.parse(
      File('assets/geo/cities.tsv').readAsStringSync(),
      File('assets/geo/countries.tsv').readAsStringSync(),
    );
    expect(real.search('', limit: 100000).length, greaterThan(20000));
    expect(real.search('Lahore').first.countryCode, 'PK');
    expect(real.countryName('PK'), 'Pakistan');
  });
}
