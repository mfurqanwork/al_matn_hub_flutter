import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/city_repository.dart';
import '../data/location_service.dart';
import 'prayer_settings.dart';

sealed class LocationSyncOutcome {}

/// Auto-detect is off and the user didn't ask.
final class SyncSkipped extends LocationSyncOutcome {}

/// Still in the same city (coordinates may have been refreshed).
final class SyncUnchanged extends LocationSyncOutcome {}

final class SyncUpdated extends LocationSyncOutcome {
  SyncUpdated(this.cityName);
  final String cityName;
}

/// Permission was denied, so auto-detect was switched off.
final class SyncTurnedOff extends LocationSyncOutcome {}

/// GPS failed; the last location is kept.
final class SyncFailed extends LocationSyncOutcome {}

/// Keeps the prayer location in step with GPS while auto-detect is on.
class LocationSync {
  LocationSync(this.ref);

  final Ref ref;

  Future<LocationSyncOutcome> sync({required bool userInitiated}) async {
    final settings = await ref.read(prayerSettingsProvider.future);
    final notifier = ref.read(prayerSettingsProvider.notifier);
    if (!userInitiated && !settings.autoDetect) return SyncSkipped();

    final result = await ref
        .read(locationServiceProvider)
        .locate(requestPermission: userInitiated);
    // The user may have picked a city or flipped the switch while GPS was
    // working; never let a stale GPS result overwrite that.
    if (!identical(ref.read(prayerSettingsProvider).value, settings)) {
      return SyncSkipped();
    }
    switch (result) {
      case LocationFound(:final latitude, :final longitude):
        final repo = await ref.read(cityRepositoryProvider.future);
        if (!identical(ref.read(prayerSettingsProvider).value, settings)) {
          return SyncSkipped();
        }
        final city = repo.nearest(latitude, longitude);
        final location = repo.toLocation(
          city,
          latitude: latitude,
          longitude: longitude,
          fromGps: true,
        );
        final previous = settings.location;
        await notifier.applyDetected(location);
        final same =
            previous != null &&
            previous.fromGps &&
            previous.name == location.name &&
            previous.countryCode == location.countryCode;
        return same ? SyncUnchanged() : SyncUpdated(location.label);
      case LocationDenied():
        await notifier.setAutoDetect(false);
        return SyncTurnedOff();
      case LocationUnavailable():
        return SyncFailed();
    }
  }
}

final locationSyncProvider = Provider<LocationSync>((ref) => LocationSync(ref));

/// The message to show the user for [outcome], or null for none.
String? syncMessage(
  LocationSyncOutcome outcome, {
  required bool userInitiated,
}) => switch (outcome) {
  SyncUpdated(:final cityName) => 'Location updated to $cityName',
  SyncTurnedOff() => 'Location access is off — choose a city or allow location',
  SyncFailed() => userInitiated ? "Couldn't get your location" : null,
  SyncSkipped() || SyncUnchanged() => null,
};
