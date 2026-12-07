import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/hijri_date.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../../domain/prayer_settings.dart';
import '../widgets/prayer_app_bar_title.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// The six times the table shows, in column order. Qiyam is not a column.
const _columns = [
  PrayerSlot.fajr,
  PrayerSlot.sunrise,
  PrayerSlot.dhuhr,
  PrayerSlot.asr,
  PrayerSlot.maghrib,
  PrayerSlot.isha,
];

/// Column widths in flex units: weekday, day, Hijri day, then the six times.
const _flex = [4, 3, 3, 5, 5, 5, 5, 5, 5];

/// The narrowest the table can be at normal text size, in logical pixels.
const _minTableWidth = 340.0;

class MonthlyTimetableScreen extends ConsumerStatefulWidget {
  const MonthlyTimetableScreen({super.key});

  @override
  ConsumerState<MonthlyTimetableScreen> createState() =>
      _MonthlyTimetableScreenState();
}

class _MonthlyTimetableScreenState
    extends ConsumerState<MonthlyTimetableScreen> {
  /// The first day of the month shown; null until the city date is known.
  DateTime? _month;
  final _todayKey = GlobalKey();

  void _move(int months) =>
      setState(() => _month = DateTime(_month!.year, _month!.month + months));

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(prayerSettingsProvider).value;
    final location = settings?.location;
    final today = ref.watch(cityDateProvider);
    if (_month == null && today != null) {
      _month = DateTime(today.year, today.month);
      // Bring today's row into view once it is laid out.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final row = _todayKey.currentContext;
        if (row == null || !row.mounted) return;
        // Only the vertical list: Scrollable.ensureVisible would also scroll
        // a table wider than the screen sideways, hiding the Day column.
        final list = Scrollable.maybeOf(row, axis: Axis.vertical);
        final box = row.findRenderObject();
        if (list != null && box != null) {
          list.position.ensureVisible(box, alignment: 0.3);
        }
      });
    }
    final month = _month;
    final days = month == null
        ? null
        : ref.watch(
            prayerMonthProvider((year: month.year, month: month.month)),
          );

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          // The app bar theme paints icons white; this bar is white.
          color: const Color(0xFF1A1A1A),
          onPressed: () => context.pop(),
        ),
        title: const PrayerAppBarTitle('Monthly Timetable'),
        centerTitle: false,
        titleSpacing: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
      ),
      body: settings == null
          ? Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : location == null || month == null || days == null
          ? Center(
              child: Text(
                'Set your location for prayer times',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MonthHeader(
                  month: month,
                  days: days,
                  hijriAdjustment: settings.hijriAdjustment,
                  subtitle:
                      '${location.label} · ${settings.method.label} method',
                  note: ref.watch(
                    // Only the note: watching the clock itself would rebuild
                    // the whole table every second.
                    nowProvider.select((now) => timezoneNote(location, now)),
                  ),
                  onPrevious: month.isAfter(firstTimetableMonth)
                      ? () => _move(-1)
                      : null,
                  onNext: month.isBefore(lastTimetableMonth)
                      ? () => _move(1)
                      : null,
                ),
                Expanded(
                  child: _Table(
                    days: days,
                    today: today,
                    todayKey: _todayKey,
                    hijriAdjustment: settings.hijriAdjustment,
                  ),
                ),
              ],
            ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.month,
    required this.days,
    required this.hijriAdjustment,
    required this.subtitle,
    required this.note,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final List<PrayerDay> days;
  final int hijriAdjustment;
  final String subtitle;
  final String? note;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  /// `Jumada al-Akhirah – Rajab 1448`, or with both years across a new year.
  String get _hijriSpan {
    final first = hijriFor(days.first.date, adjustment: hijriAdjustment);
    final last = hijriFor(days.last.date, adjustment: hijriAdjustment);
    if (first.year != last.year) {
      return '${first.monthName} ${first.year} – '
          '${last.monthName} ${last.year}';
    }
    if (first.month == last.month) return '${first.monthName} ${first.year}';
    return '${first.monthName} – ${last.monthName} ${last.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = TextStyle(fontSize: 12, color: Colors.grey.shade600);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: onPrevious,
              ),
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context).formatMonthYear(month),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: onNext,
              ),
            ],
          ),
          Text(
            _hijriSpan,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center, style: secondary),
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(note!, textAlign: TextAlign.center, style: secondary),
          ],
        ],
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({
    required this.days,
    required this.today,
    required this.todayKey,
    required this.hijriAdjustment,
  });

  final List<PrayerDay> days;
  final DateTime? today;
  final GlobalKey todayKey;
  final int hijriAdjustment;

  @override
  Widget build(BuildContext context) {
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final hijri = [
      for (final d in days) hijriFor(d.date, adjustment: hijriAdjustment),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - 32;
        final width = math.max(available, _minTableWidth * scale);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                const _HeaderRow(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade100),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < days.length; i++) ...[
                            if (i > 0 && hijri[i].day == 1)
                              _HijriMonthRow(hijri[i].monthName),
                            _DayRow(
                              rowKey: ValueKey('timetable-day-${i + 1}'),
                              todayKey: days[i].date == today ? todayKey : null,
                              day: days[i],
                              hijriDay: hijri[i].day,
                              isToday: days[i].date == today,
                              shaded: i.isOdd,
                              use24h: use24h,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Lays [cells] out in the table's columns.
Widget _cells(List<Widget> cells) => Row(
  children: [
    for (var i = 0; i < cells.length; i++)
      Expanded(
        flex: _flex[i],
        child: Center(child: cells[i]),
      ),
  ],
);

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: Colors.grey.shade600,
    );
    // Scaled down rather than cut off where a column is narrow ("Maghrib").
    Widget label(String s) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(s, style: style, maxLines: 1),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: _cells([
        label('Day'),
        label('Date'),
        label('Hijri'),
        for (final slot in _columns) label(slot.label),
      ]),
    );
  }
}

class _HijriMonthRow extends StatelessWidget {
  const _HijriMonthRow(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('timetable-month-$name'),
      width: double.infinity,
      color: Colors.grey.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(
        name,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade700,
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.rowKey,
    required this.todayKey,
    required this.day,
    required this.hijriDay,
    required this.isToday,
    required this.shaded,
    required this.use24h,
  });

  final Key rowKey;
  final GlobalKey? todayKey;
  final PrayerDay day;
  final int hijriDay;
  final bool isToday;
  final bool shaded;
  final bool use24h;

  String _time(DateTime t) {
    final mm = t.minute.toString().padLeft(2, '0');
    if (use24h) return '${t.hour.toString().padLeft(2, '0')}:$mm';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final color = isToday ? Colors.white : const Color(0xFF1A1A1A);
    Widget cell(String s, {bool bold = false}) => Text(
      s,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontSize: 13,
        fontWeight: bold || isToday ? FontWeight.w600 : FontWeight.normal,
        color: color,
      ),
    );
    return Container(
      key: rowKey,
      decoration: BoxDecoration(
        color: isToday
            ? primary
            : shaded
            ? Colors.grey.shade50
            : Colors.white,
      ),
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: KeyedSubtree(
        key: todayKey,
        child: _cells([
          cell(_weekdays[day.date.weekday - 1], bold: true),
          cell('${day.date.day}', bold: true),
          cell('$hijriDay'),
          for (final slot in _columns) cell(_time(day.times[slot]!)),
        ]),
      ),
    );
  }
}
