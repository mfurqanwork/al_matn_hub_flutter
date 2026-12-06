import 'package:adhan_dart/adhan_dart.dart';

/// Calculation methods offered to the user, one per `adhan_dart` preset.
enum PrayerMethod {
  muslimWorldLeague('Muslim World League'),
  egyptian('Egyptian'),
  karachi('Karachi'),
  ummAlQura('Umm al-Qura'),
  dubai('Dubai'),
  qatar('Qatar'),
  kuwait('Kuwait'),
  moonsightingCommittee('Moonsighting Committee'),
  northAmerica('North America (ISNA)'),
  singapore('Singapore'),
  turkiye('Turkey'),
  tehran('Tehran'),
  algerian('Algeria'),
  france('France'),
  gulfRegion('Gulf Region'),
  indonesian('Indonesia'),
  jafari('Jafari'),
  jordan('Jordan'),
  morocco('Morocco'),
  portugal('Portugal'),
  russia('Russia'),
  tunisia('Tunisia');

  const PrayerMethod(this.label);

  final String label;

  CalculationParameters parameters() => switch (this) {
        muslimWorldLeague => CalculationMethodParameters.muslimWorldLeague(),
        egyptian => CalculationMethodParameters.egyptian(),
        karachi => CalculationMethodParameters.karachi(),
        ummAlQura => CalculationMethodParameters.ummAlQura(),
        dubai => CalculationMethodParameters.dubai(),
        qatar => CalculationMethodParameters.qatar(),
        kuwait => CalculationMethodParameters.kuwait(),
        moonsightingCommittee =>
          CalculationMethodParameters.moonsightingCommittee(),
        northAmerica => CalculationMethodParameters.northAmerica(),
        singapore => CalculationMethodParameters.singapore(),
        turkiye => CalculationMethodParameters.turkiye(),
        tehran => CalculationMethodParameters.tehran(),
        algerian => CalculationMethodParameters.algerian(),
        france => CalculationMethodParameters.france(),
        gulfRegion => CalculationMethodParameters.gulfRegion(),
        indonesian => CalculationMethodParameters.indonesian(),
        jafari => CalculationMethodParameters.jafari(),
        jordan => CalculationMethodParameters.jordan(),
        morocco => CalculationMethodParameters.morocco(),
        portugal => CalculationMethodParameters.portugal(),
        russia => CalculationMethodParameters.russia(),
        tunisia => CalculationMethodParameters.tunisia(),
      };
}

/// Asr calculation: standard (Shafi'i, Maliki, Hanbali) or Hanafi.
enum AsrMadhab {
  standard("Shafi'i, Maliki, Hanbali"),
  hanafi('Hanafi');

  const AsrMadhab(this.label);

  final String label;

  Madhab get madhab => this == hanafi ? Madhab.hanafi : Madhab.shafi;
}

const _methodByCountry = <String, PrayerMethod>{
  'PK': PrayerMethod.karachi,
  'IN': PrayerMethod.karachi,
  'BD': PrayerMethod.karachi,
  'AF': PrayerMethod.karachi,
  'SA': PrayerMethod.ummAlQura,
  'YE': PrayerMethod.ummAlQura,
  'AE': PrayerMethod.dubai,
  'QA': PrayerMethod.qatar,
  'KW': PrayerMethod.kuwait,
  'EG': PrayerMethod.egyptian,
  'SD': PrayerMethod.egyptian,
  'LY': PrayerMethod.egyptian,
  'SY': PrayerMethod.egyptian,
  'LB': PrayerMethod.egyptian,
  'IQ': PrayerMethod.egyptian,
  'JO': PrayerMethod.egyptian,
  'PS': PrayerMethod.egyptian,
  'TR': PrayerMethod.turkiye,
  'IR': PrayerMethod.tehran,
  'SG': PrayerMethod.singapore,
  'MY': PrayerMethod.singapore,
  'ID': PrayerMethod.singapore,
  'BN': PrayerMethod.singapore,
  'US': PrayerMethod.northAmerica,
  'CA': PrayerMethod.northAmerica,
};

const _hanafiCountries = {'PK', 'IN', 'BD', 'AF', 'TR'};

PrayerMethod recommendedMethodFor(String countryCode) =>
    _methodByCountry[countryCode.toUpperCase()] ??
    PrayerMethod.muslimWorldLeague;

AsrMadhab recommendedAsrFor(String countryCode) =>
    _hanafiCountries.contains(countryCode.toUpperCase())
        ? AsrMadhab.hanafi
        : AsrMadhab.standard;
