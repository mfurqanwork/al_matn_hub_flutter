import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/masjid_settings.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../../domain/prayer_settings.dart';
import '../widgets/page_dots.dart';
import '../widgets/prayer_app_bar_title.dart';
import '../widgets/prayer_day_view.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_icon.dart';

class PrayerTimesScreen extends ConsumerWidget {
  const PrayerTimesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settingsAsync = ref.watch(prayerSettingsProvider);
    final settings = settingsAsync.value;
    final week = ref.watch(prayerWeekProvider);
    final cityDate = ref.watch(cityDateProvider);
    final location = settings?.location;

    return Scaffold(
      appBar: AppBar(
        title: const PrayerAppBarTitle('Prayer Times'),
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        actions: [
          IconButton(
            icon: Icon(Icons.close, color: context.palette.ink, size: 24),
            onPressed: () => context.pop(),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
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
          : location == null || week == null || cityDate == null
          ? const _NoLocation()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _LocationHeader(
                    label: location.label,
                    note: ref.watch(
                      // Only the note: watching the clock itself would
                      // rebuild the page every second.
                      nowProvider.select((now) => timezoneNote(location, now)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => context.push('/prayer-times/month'),
                      icon: const AppIcon(AppIcons.calendar, size: 22),
                      label: const Text('Monthly Timetable'),
                    ),
                  ),
                ),
                Expanded(
                  child: _WeekPager(
                    // A new city date starts the week over on today.
                    key: ValueKey(cityDate),
                    week: week,
                    hijriAdjustment: settings.hijriAdjustment,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Text(
                    '${settings.method.label} method · '
                    '${settings.asr.label} Asr',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.palette.mutedInk,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// The week around today, today in the middle, with dots under it.
class _WeekPager extends ConsumerStatefulWidget {
  const _WeekPager({
    super.key,
    required this.week,
    required this.hijriAdjustment,
  });

  final List<PrayerDay> week;
  final int hijriAdjustment;

  static const today = 3;

  @override
  ConsumerState<_WeekPager> createState() => _WeekPagerState();
}

class _WeekPagerState extends ConsumerState<_WeekPager> {
  final _controller = PageController(initialPage: _WeekPager.today);
  var _index = _WeekPager.today;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final masjid =
        ref.watch(masjidSettingsProvider).value ?? const MasjidSettings();
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: widget.week.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => i == _WeekPager.today
                ? Consumer(
                    builder: (context, ref, _) => PrayerDayView(
                      day: widget.week[i],
                      hijriAdjustment: widget.hijriAdjustment,
                      now: ref.watch(nowProvider),
                      next: ref.watch(nextPrayerProvider),
                      masjid: masjid,
                    ),
                  )
                : PrayerDayView(
                    day: widget.week[i],
                    hijriAdjustment: widget.hijriAdjustment,
                    masjid: masjid,
                  ),
          ),
        ),
        const SizedBox(height: 8),
        PageDots(count: widget.week.length, index: _index),
      ],
    );
  }
}

class _LocationHeader extends StatelessWidget {
  const _LocationHeader({required this.label, required this.note});

  final String label;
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
                      color: context.palette.ink,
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
            if (note != null) ...[
              const SizedBox(height: 4),
              Text(
                note!,
                style: TextStyle(fontSize: 12, color: context.palette.mutedInk),
              ),
            ],
          ],
        ),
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
              style: TextStyle(fontSize: 16, color: context.palette.mutedInk),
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
