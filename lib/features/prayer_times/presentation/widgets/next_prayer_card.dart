import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/continue_reading_banner.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../../domain/prayer_settings.dart';
import 'location_setup_sheet.dart';

/// Home's hero card: the next prayer with a live countdown, or an invitation
/// to set a location.
class NextPrayerCard extends ConsumerWidget {
  const NextPrayerCard({super.key});

  static const _icon = Icon(
    Icons.mosque_rounded,
    color: Colors.white,
    size: 24,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = ref.watch(prayerSettingsProvider).value?.location;
    final next = ref.watch(nextPrayerProvider);

    if (location == null || next == null) {
      return ContinueReadingBanner(
        title: 'Prayer Times',
        subtitle: 'Tap to set your location',
        leading: _icon,
        onTap: () => showLocationSetupSheet(context, ref),
      );
    }
    final time = TimeOfDay.fromDateTime(next.time).format(context);
    return ContinueReadingBanner(
      title: 'Next: ${next.slot.label} · $time',
      subtitle: '${formatCountdown(next.remaining)} · ${location.name}',
      leading: _icon,
      onTap: () => context.push('/prayer-times'),
    );
  }
}
