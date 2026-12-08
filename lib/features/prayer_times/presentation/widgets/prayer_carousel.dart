import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/continue_reading_banner.dart';
import '../../domain/masjid_settings.dart';
import '../../domain/masjid_time.dart';
import '../../domain/prayer_providers.dart';
import '../../domain/prayer_schedule.dart';
import '../../domain/prayer_settings.dart';
import 'location_setup_sheet.dart';
import '../../../../core/theme/app_palette.dart';

/// Home's prayer cards, two across: the prayer day, Fajr to the next Fajr.
/// Opens at the time in progress and the next one with its countdown; the
/// times before are a swipe back, the times after a swipe forward. A card
/// with a masjid time shows it under the time; Friday's Dhuhr is Jumu'ah.
/// Invites the user to set a location until one is.
class PrayerCarousel extends ConsumerStatefulWidget {
  const PrayerCarousel({super.key});

  @override
  ConsumerState<PrayerCarousel> createState() => _PrayerCarouselState();
}

class _PrayerCarouselState extends ConsumerState<PrayerCarousel> {
  // Kept across rebuilds: the clock rebuilds this every second, and a new
  // controller would throw the user back. Opens at the time in progress, and
  // moves there again only when that changes: a new prayer begins, or Fajr
  // starts a new prayer day.
  PageController? _controller;
  (DateTime, int)? _following;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = ref.watch(prayerSettingsProvider).value?.location;
    final times = ref.watch(prayerDayTimesProvider);
    final masjid =
        ref.watch(masjidSettingsProvider).value ?? const MasjidSettings();

    if (location == null || times == null) {
      return ContinueReadingBanner(
        title: 'Prayer Times',
        subtitle: 'Tap to set your location',
        leading: const Icon(
          Icons.mosque_rounded,
          color: Colors.white,
          size: 24,
        ),
        onTap: () => showLocationSetupSheet(context, ref),
      );
    }
    if (times.isEmpty) return const SizedBox.shrink();

    // The times before, the one in progress ("Now", unless it is Sunrise),
    // the next one counting down, then what is still to come.
    final now = ref.watch(nowProvider);
    final current = times.lastIndexWhere((t) => !t.time.isAfter(now));
    final cards = <Widget>[
      for (var i = 0; i < times.length; i++)
        () {
          final t = times[i];
          final label = isJumuah(t.day, t.slot) ? "Jumu'ah" : t.slot.label;
          final mosque = masjidTime(masjid, t.day, t.slot);
          if (i < current || (i == current && t.slot == PrayerSlot.sunrise)) {
            return _PastCard(
              slot: t.slot,
              label: label,
              time: t.time,
              masjid: mosque,
            );
          }
          if (i == current) {
            return _NowCard(label: label, time: t.time, masjid: mosque);
          }
          final upcoming = UpcomingTime(
            slot: t.slot,
            time: t.time,
            previous: i > 0 ? times[i - 1].time : t.time,
          );
          return i == current + 1
              ? _NextCard(upcoming, label: label, masjid: mosque)
              : _LaterCard(upcoming, label: label, masjid: mosque);
        }(),
    ];
    final start = current < 0 ? 0 : current;
    final following = (times.first.day.date, start);
    final controller = _controller ??= PageController(
      viewportFraction: 0.47,
      initialPage: start,
    );
    if (_following != null && _following != following) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !controller.hasClients) return;
        controller.animateToPage(
          start,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
    _following = following;

    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return SizedBox(
      // 120 at normal text size: 14 padding each side, the badge, the name,
      // the time line, and the shadow's 8 below; 16 more for a masjid line.
      height: (masjid.enabled && masjid.anySet ? 136 : 120) * scale,
      child: PageView.builder(
        controller: controller,
        padEnds: false,
        itemCount: cards.length,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(right: 8, bottom: 8),
          child: _Card(
            key: ValueKey('prayer-card-$i'),
            onTap: () => context.push('/prayer-times'),
            highlight: cards[i] is _NowCard || cards[i] is _NextCard,
            child: cards[i],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.child,
    required this.highlight,
    required this.onTap,
  });

  final Widget child;
  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlight
          ? const Color(0xFF184F3D)
          : Theme.of(context).colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shadowColor: Colors.black26,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (highlight)
              Positioned(
                right: -35,
                bottom: -46,
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.architecture_outlined,
                    size: 110,
                    color: Colors.white.withValues(alpha: 0.055),
                  ),
                ),
              ),
            Padding(padding: const EdgeInsets.all(14), child: child),
          ],
        ),
      ),
    );
  }
}

String _clock(BuildContext context, DateTime t) =>
    TimeOfDay.fromDateTime(t).format(context);

/// `-01:05:09` until [d] runs out.
String _countdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int n) => n.toString().padLeft(2, '0');
  return '-${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:'
      '${two(d.inSeconds.remainder(60))}';
}

/// The badges sit on the green card art, which is the same in both
/// themes, so they keep the light theme's emerald and gold.
const _nowBadge = Color(0xFF176348);
const _nextBadge = Color(0xFF785D28);

/// The badge, the name and the time, with [corner] at the top right and
/// [footer] under the time.
class _CardBody extends StatelessWidget {
  const _CardBody({
    required this.label,
    required this.time,
    this.badge,
    this.corner,
    this.footer,
    this.muted = false,
    this.masjid,
  });

  final String label;
  final DateTime time;
  final String? badge;
  final Widget? corner;
  final Widget? footer;
  final bool muted;

  /// The masjid's time, on a compact line under the time.
  final DateTime? masjid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = badge != null ? Colors.white : theme.colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 22,
          child: Row(
            children: [
              if (badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badge == 'Now' ? _nowBadge : _nextBadge,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              const Spacer(),
              ?corner,
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 22,
            height: 1.2,
            fontWeight: FontWeight.bold,
            color: muted ? theme.colorScheme.onSurfaceVariant : ink,
          ),
        ),
        const SizedBox(height: 2),
        // The time, with the countdown beside it on the next card; both
        // shrink rather than overflow at large text sizes.
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _clock(context, time),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: muted ? context.palette.mutedInk : ink,
                  ),
                ),
              ),
            ),
            if (footer != null) ...[
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: footer,
                ),
              ),
            ],
          ],
        ),
        if (masjid case final at?)
          Row(
            children: [
              Icon(
                Icons.mosque_outlined,
                size: 14,
                color: badge != null
                    ? Colors.white70
                    : context.palette.mutedInk,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  _clock(context, at),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: badge != null
                        ? Colors.white70
                        : context.palette.mutedInk,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _NowCard extends StatelessWidget {
  const _NowCard({required this.label, required this.time, this.masjid});

  final String label;
  final DateTime time;
  final DateTime? masjid;

  @override
  Widget build(BuildContext context) {
    return _CardBody(
      badge: 'Now',
      label: label,
      time: time,
      masjid: masjid,
      corner: Icon(
        Icons.check_circle_outline_rounded,
        size: 22,
        color: const Color(0xFFBFD9C9),
      ),
    );
  }
}

/// A time that has passed: a prayer gets a check, Sunrise and Qiyam don't.
class _PastCard extends StatelessWidget {
  const _PastCard({
    required this.slot,
    required this.label,
    required this.time,
    this.masjid,
  });

  final PrayerSlot slot;
  final String label;
  final DateTime time;
  final DateTime? masjid;

  @override
  Widget build(BuildContext context) {
    return _CardBody(
      label: label,
      time: time,
      masjid: masjid,
      corner: slot.isPrayer
          ? Icon(
              Icons.check_circle_outline_rounded,
              size: 22,
              color: Colors.grey.shade400,
            )
          : null,
    );
  }
}

class _NextCard extends ConsumerWidget {
  const _NextCard(this.next, {required this.label, this.masjid});

  final UpcomingTime next;
  final String label;
  final DateTime? masjid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final total = next.time.difference(next.previous).inSeconds;
    final elapsed = now.difference(next.previous).inSeconds;
    final progress = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);
    return _CardBody(
      badge: 'Next',
      label: label,
      time: next.time,
      masjid: masjid,
      corner: SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(
          value: progress,
          strokeWidth: 3,
          strokeCap: StrokeCap.round,
          color: const Color(0xFFEADBAE),
          backgroundColor: Colors.white24,
        ),
      ),
      footer: Text(
        _countdown(next.time.difference(now)),
        maxLines: 1,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFEADBAE),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _LaterCard extends StatelessWidget {
  const _LaterCard(this.time, {required this.label, this.masjid});

  final UpcomingTime time;
  final String label;
  final DateTime? masjid;

  @override
  Widget build(BuildContext context) {
    return _CardBody(
      label: label,
      time: time.time,
      masjid: masjid,
      muted: true,
      corner: Icon(
        Icons.circle_outlined,
        size: 22,
        color: context.palette.divider,
      ),
    );
  }
}
