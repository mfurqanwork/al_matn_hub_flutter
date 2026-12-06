/// A place prayer times are calculated for: a bundled city, or the user's
/// GPS position labelled with the nearest bundled city.
class PrayerLocation {
  const PrayerLocation({
    required this.name,
    required this.countryCode,
    required this.countryName,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.fromGps,
  });

  final String name;
  final String countryCode;
  final String countryName;
  final double latitude;
  final double longitude;

  /// IANA time zone name, e.g. `Asia/Karachi`.
  final String timezone;

  /// True when [latitude]/[longitude] came from the device's GPS.
  final bool fromGps;

  String get label => '$name, $countryName';

  Map<String, Object?> toJson() => {
        'name': name,
        'countryCode': countryCode,
        'countryName': countryName,
        'latitude': latitude,
        'longitude': longitude,
        'timezone': timezone,
        'fromGps': fromGps,
      };

  static PrayerLocation fromJson(Map<String, Object?> j) => PrayerLocation(
        name: j['name']! as String,
        countryCode: j['countryCode']! as String,
        countryName: j['countryName']! as String,
        latitude: (j['latitude']! as num).toDouble(),
        longitude: (j['longitude']! as num).toDouble(),
        timezone: j['timezone']! as String,
        fromGps: j['fromGps']! as bool,
      );

  @override
  bool operator ==(Object other) =>
      other is PrayerLocation &&
      other.name == name &&
      other.countryCode == countryCode &&
      other.countryName == countryName &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.timezone == timezone &&
      other.fromGps == fromGps;

  @override
  int get hashCode => Object.hash(
        name,
        countryCode,
        countryName,
        latitude,
        longitude,
        timezone,
        fromGps,
      );
}
