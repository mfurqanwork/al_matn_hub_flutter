import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/hijri_date.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_settings.dart';
import '../../../../core/theme/app_palette.dart';

/// Home's title: the logo, the city (or the app's name until one is set) and
/// today's Hijri date there, with the user's adjustment.
class TodayTitle extends ConsumerWidget {
  const TodayTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(prayerSettingsProvider).value;
    final city = settings?.location?.name;
    final DateTime deviceDate = ref.watch(deviceDateProvider);
    final date = ref.watch(cityDateProvider) ?? deviceDate;
    final hijri = hijriFor(
      date,
      adjustment: settings?.hijriAdjustment ?? 0,
    ).label;
    return Row(
      children: [
        Image.asset('assets/icons/logo.png', width: 32, height: 32),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                city ?? 'Al-Matn Hub',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.palette.ink,
                ),
              ),
              Text(
                hijri,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: context.palette.mutedInk),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
