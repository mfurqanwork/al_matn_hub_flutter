import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../../domain/prayer_settings.dart';

class PrayerTimesScreen extends ConsumerWidget {
  const PrayerTimesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settingsAsync = ref.watch(prayerSettingsProvider);
    final settings = settingsAsync.value;
    final day = ref.watch(todayPrayersProvider);
    final next = ref.watch(nextPrayerProvider);
    final now = ref.watch(nowProvider);
    final location = settings?.location;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icons/logo.png', width: 28, height: 28),
            const SizedBox(width: 8),
            Text(
              'Prayer Times',
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.black, size: 24),
            onPressed: () => context.pop(),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
      ),
      body: settingsAsync.hasError
          ? Center(child: Text('Error: ${settingsAsync.error}'))
          : settings == null
          ? Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            )
          : location == null || day == null
          ? const _NoLocation()
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                _LocationHeader(
                  label: location.label,
                  date: MaterialLocalizations.of(
                    context,
                  ).formatFullDate(day.date),
                  note: timezoneNote(location, now),
                ),
                const SizedBox(height: 16),
                for (final slot in PrayerSlot.values) ...[
                  _PrayerRow(
                    slot: slot,
                    time: day.times[slot]!,
                    isPast: slot.isPrayer && !day.times[slot]!.isAfter(now),
                    countdown: next != null && next.time == day.times[slot]
                        ? formatCountdown(next.remaining)
                        : null,
                  ),
                  const SizedBox(height: 8),
                ],
                // The next prayer isn't one of today's rows: tomorrow's Fajr,
                // or (far north in summer) last night's Maghrib/Isha falling
                // after midnight.
                if (next != null && !day.times.containsValue(next.time)) ...[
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
                const SizedBox(height: 8),
                Text(
                  '${settings.method.label} method · ${settings.asr.label} Asr',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
    );
  }
}

class _LocationHeader extends StatelessWidget {
  const _LocationHeader({
    required this.label,
    required this.date,
    required this.note,
  });

  final String label;
  final String date;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => context.push('/settings'),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1A1A1A),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              date,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(
                note!,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.slot,
    required this.time,
    required this.isPast,
    required this.countdown,
  });

  final PrayerSlot slot;
  final DateTime time;
  final bool isPast;

  /// Non-null only on the next prayer's row.
  final String? countdown;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isNext = countdown != null;
    final textColor = isNext ? primary : const Color(0xFF1A1A1A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNext ? primary : Colors.grey.shade100,
          width: isNext ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Text(
            slot.label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
              color: textColor,
            ),
          ),
          if (isNext) ...[
            const SizedBox(width: 8),
            Text(
              '· $countdown',
              style: TextStyle(fontSize: 14, color: primary),
            ),
          ],
          const Spacer(),
          Text(
            TimeOfDay.fromDateTime(time).format(context),
            style: TextStyle(
              fontSize: 16,
              fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
              color: textColor,
            ),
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

class _NoLocation extends StatelessWidget {
  const _NoLocation();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Set your location for prayer times',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.push('/settings/city'),
              child: const Text('Choose city'),
            ),
          ],
        ),
      ),
    );
  }
}
