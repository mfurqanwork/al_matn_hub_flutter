import 'package:flutter/material.dart';

import '../../domain/hijri_date.dart';
import '../../domain/masjid_settings.dart';
import '../../domain/masjid_time.dart';
import '../../domain/prayer_schedule.dart';
import '../../../../core/theme/app_palette.dart';

extension PrayerSlotIcon on PrayerSlot {
  IconData get icon => switch (this) {
    PrayerSlot.fajr => Icons.wb_twilight_rounded,
    PrayerSlot.sunrise => Icons.wb_sunny_outlined,
    PrayerSlot.dhuhr => Icons.light_mode_outlined,
    PrayerSlot.asr => Icons.cloud_outlined,
    PrayerSlot.maghrib => Icons.brightness_6_outlined,
    PrayerSlot.isha => Icons.nights_stay_outlined,
    PrayerSlot.qiyam => Icons.dark_mode_outlined,
  };
}

/// One day on the Prayer Times page: its date, Hijri date and seven times,
/// with the masjid's time under each that has one while [masjid] is on. Only
/// today's page marks the next prayer and the ones already past.
class PrayerDayView extends StatelessWidget {
  const PrayerDayView({
    super.key,
    required this.day,
    required this.hijriAdjustment,
    this.now,
    this.next,
    this.masjid = const MasjidSettings(),
  });

  final PrayerDay day;
  final int hijriAdjustment;
  final MasjidSettings masjid;

  /// Set on today's page only.
  final DateTime? now;
  final NextPrayer? next;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = this.now;
    final next = this.next;
    final isToday = now != null;
    final showMasjid = masjid.enabled && masjid.anySet;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: [
        Text(
          MaterialLocalizations.of(context).formatFullDate(day.date),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: context.palette.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hijriFor(day.date, adjustment: hijriAdjustment).label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: context.palette.mutedInk),
        ),
        const SizedBox(height: 16),
        for (final slot in PrayerSlot.values) ...[
          _PrayerRow(
            slot: slot,
            label: isJumuah(day, slot) ? "Jumu'ah" : slot.label,
            time: day.times[slot]!,
            masjidTime: showMasjid ? masjidTime(masjid, day, slot) : null,
            isPast: isToday && slot.isPrayer && !day.times[slot]!.isAfter(now),
            countdown: isToday && next != null && next.time == day.times[slot]
                ? formatCountdown(next.remaining)
                : null,
          ),
          const SizedBox(height: 8),
        ],
        // The next prayer isn't one of today's rows: tomorrow's Fajr, or
        // (far north in summer) last night's Maghrib/Isha after midnight.
        if (isToday && next != null && !day.times.containsValue(next.time)) ...[
          Text(
            'Next: ${next.slot.label} '
            '${next.time.day != day.date.day ? 'tomorrow ' : ''}at '
            '${TimeOfDay.fromDateTime(next.time).format(context)} · '
            '${formatCountdown(next.remaining)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.slot,
    required this.label,
    required this.time,
    required this.masjidTime,
    required this.isPast,
    required this.countdown,
  });

  final PrayerSlot slot;
  final String label;
  final DateTime time;
  final bool isPast;

  /// The masjid's time, shown under the adhan; null when none.
  final DateTime? masjidTime;

  /// Non-null only on the next prayer's row.
  final String? countdown;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isNext = countdown != null;
    final textColor = isNext ? primary : context.palette.ink;
    final weight = isNext ? FontWeight.bold : FontWeight.w500;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNext ? primary : context.palette.fill,
          width: isNext ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            slot.icon,
            size: 20,
            color: isNext ? primary : context.palette.mutedInk,
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: weight,
              color: textColor,
            ),
          ),
          if (isNext) ...[
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '· $countdown',
                style: TextStyle(fontSize: 14, color: primary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                TimeOfDay.fromDateTime(time).format(context),
                style: TextStyle(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  fontSize: 16,
                  fontWeight: weight,
                  color: textColor,
                ),
              ),
              if (masjidTime case final at?)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.mosque_rounded,
                      size: 13,
                      color: context.palette.mutedInk,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      TimeOfDay.fromDateTime(at).format(context),
                      style: TextStyle(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontSize: 13,
                        color: context.palette.mutedInk,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          SizedBox(
            width: 28,
            child: isPast
                ? Icon(Icons.check_rounded, size: 20, color: primary)
                : null,
          ),
        ],
      ),
    );
  }
}
