import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/hijri_date.dart';
import '../../domain/masjid_settings.dart';
import '../../domain/masjid_time.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../../domain/prayer_settings.dart';
import '../widgets/prayer_app_bar_title.dart';
import '../../../../core/theme/app_palette.dart';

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

/// The header row and the Hijri month rows.
const _headerColour = Color(0xFF34373C);

/// The weekday, day and Hijri day columns.
const _dateColour = Color(0xFF4A4E55);

/// Every other time column, so a column is easy to follow down the month.
const _bandColour = Color(0xFFF1F2F4);

/// The colour behind column [i] of a day row.
Color _columnColour(BuildContext context, int i) {
  final palette = context.palette;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return i < 3
      ? _dateColour
      : (i - 3).isOdd
      ? (dark ? palette.fill : _bandColour)
      : palette.card;
}

/// The narrowest the table can be at normal text size, in logical pixels.
const _minTableWidth = 328.0;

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
          color: context.palette.ink,
          onPressed: () => context.pop(),
        ),
        title: const PrayerAppBarTitle('Monthly Timetable'),
        centerTitle: false,
        titleSpacing: 0,
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.ink,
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
                style: TextStyle(fontSize: 16, color: context.palette.mutedInk),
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
                    masjid:
                        ref.watch(masjidSettingsProvider).value ??
                        const MasjidSettings(),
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
    final secondary = TextStyle(fontSize: 12, color: context.palette.mutedInk);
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
                    color: context.palette.ink,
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
            style: TextStyle(fontSize: 14, color: context.palette.mutedInk),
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
    required this.masjid,
    required this.days,
    required this.today,
    required this.todayKey,
    required this.hijriAdjustment,
  });

  /// Its times show under the adhan in each prayer's column while it is on.
  final MasjidSettings masjid;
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
    // Every time cell is as wide as the widest time, so where a column is
    // too narrow they all scale down alike ("12:13 PM" no smaller than
    // "3:12 PM").
    final timeWidth = (TextPainter(
      // Bold, as on today's row, the widest.
      text: _timeSpan(
        DateTime(2000, 1, 1, 12, 59),
        use24h,
        isToday: true,
        palette: context.palette,
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout()).width;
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
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(12),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < days.length; i++) ...[
                            if (i > 0 && hijri[i].day == 1)
                              _HijriMonthRow(hijri[i].monthName),
                            _DayRow(
                              masjid: masjid.enabled && masjid.anySet
                                  ? masjid
                                  : null,
                              rowKey: ValueKey('timetable-day-${i + 1}'),
                              todayKey: days[i].date == today ? todayKey : null,
                              day: days[i],
                              hijriDay: hijri[i].day,
                              isToday: days[i].date == today,
                              use24h: use24h,
                              timeWidth: timeWidth,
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

/// Lays [cells] out in the table's columns, each on its own [colours] entry
/// (none where [colours] is null).
Widget _cells(List<Widget> cells, {Color Function(int)? colours}) => Row(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (var i = 0; i < cells.length; i++)
      Expanded(
        flex: _flex[i],
        child: Container(
          color: colours?.call(i),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
          alignment: Alignment.center,
          child: cells[i],
        ),
      ),
  ],
);

/// Scaled down rather than cut off where a column is narrow.
Widget _fit(Widget child) => FittedBox(fit: BoxFit.scaleDown, child: child);

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: Colors.white,
    );
    Widget label(String s) => _fit(Text(s, style: style, maxLines: 1));
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      child: ColoredBox(
        color: _headerColour,
        child: IntrinsicHeight(
          child: _cells([
            label('Day'),
            label('Date'),
            label('Hijri'),
            for (final slot in _columns) label(slot.label),
          ]),
        ),
      ),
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
      color: _headerColour,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(
        name,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.masjid,
    required this.rowKey,
    required this.todayKey,
    required this.day,
    required this.hijriDay,
    required this.isToday,
    required this.use24h,
    required this.timeWidth,
  });

  /// Null while masjid times are off or none is set.
  final MasjidSettings? masjid;
  final Key rowKey;
  final GlobalKey? todayKey;
  final PrayerDay day;
  final int hijriDay;
  final bool isToday;
  final bool use24h;
  final double timeWidth;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget cell(String s, {required Color colour, bool bold = false}) => _fit(
      Text(
        s,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: 13,
          fontWeight: bold || isToday ? FontWeight.w600 : FontWeight.normal,
          color: colour,
        ),
      ),
    );
    Widget time(DateTime t) => _fit(
      SizedBox(
        width: timeWidth,
        child: Text.rich(
          _timeSpan(t, use24h, isToday: isToday, palette: context.palette),
          maxLines: 1,
          softWrap: false,
          textAlign: TextAlign.center,
        ),
      ),
    );

    final masjid = this.masjid;
    Widget withMasjid(PrayerSlot slot) {
      final adhan = time(day.times[slot]!);
      if (masjid == null) return adhan;
      final at = masjidTime(masjid, day, slot);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          adhan,
          _fit(
            Text(
              at == null
                  ? ''
                  : MaterialLocalizations.of(context).formatTimeOfDay(
                      TimeOfDay.fromDateTime(at),
                      alwaysUse24HourFormat: use24h,
                    ),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFeatures: const [FontFeature.tabularFigures()],
                fontSize: 11,
                color: isToday ? Colors.white70 : context.palette.mutedInk,
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      key: rowKey,
      decoration: BoxDecoration(
        color: isToday ? primary : null,
        border: Border(bottom: BorderSide(color: context.palette.divider)),
      ),
      child: KeyedSubtree(
        key: todayKey,
        child: IntrinsicHeight(
          child: _cells(
            colours: isToday ? null : (i) => _columnColour(context, i),
            [
              cell(
                _weekdays[day.date.weekday - 1],
                colour: Colors.white,
                bold: true,
              ),
              cell('${day.date.day}', colour: Colors.white, bold: true),
              cell('$hijriDay', colour: Colors.white),
              for (final slot in _columns) withMasjid(slot),
            ],
          ),
        ),
      ),
    );
  }
}

/// `5:30` with a small ` AM`, or `05:30` where the phone uses 24-hour time.
TextSpan _timeSpan(
  DateTime t,
  bool use24h, {
  required bool isToday,
  required AppPalette palette,
}) {
  final style = TextStyle(
    fontFeatures: const [FontFeature.tabularFigures()],
    fontSize: 13,
    fontWeight: isToday ? FontWeight.w600 : FontWeight.normal,
    color: isToday ? Colors.white : palette.ink,
  );
  final mm = t.minute.toString().padLeft(2, '0');
  if (use24h) {
    return TextSpan(
      text: '${t.hour.toString().padLeft(2, '0')}:$mm',
      style: style,
    );
  }
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return TextSpan(
    text: '$h:$mm',
    style: style,
    children: [
      TextSpan(
        text: t.hour < 12 ? ' AM' : ' PM',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: isToday ? Colors.white70 : palette.mutedInk,
        ),
      ),
    ],
  );
}
