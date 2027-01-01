import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The app's own emerald and gold icons. Plain controls (close, arrows,
/// ticks, plus and minus, on/off toggles) stay Material icons.
enum AppIcons {
  quran('ic_quran.png', zoom: 1.3),
  bookmark('ic_bookmark.png', zoom: 1.4),
  settings('ic_settings.png', zoom: 1.15),
  hadith('hadith.svg'),
  duas('duas.svg'),
  hasanat('hasanat.svg', zoom: 1.15),
  mosque('ui/mosque.svg'),
  fajr('ui/fajr.svg'),
  sunrise('ui/sunrise.svg'),
  dhuhr('ui/dhuhr.svg'),
  asr('ui/asr.svg'),
  maghrib('ui/maghrib.svg'),
  isha('ui/isha.svg'),
  qiyam('ui/qiyam.svg'),
  theme('ui/theme.svg'),
  city('ui/city.svg'),
  detect('ui/detect.svg'),
  locationOff('ui/location_off.svg'),
  calculation('ui/calculation.svg'),
  calendar('ui/calendar.svg'),
  goal('ui/goal.svg'),
  ring('ui/ring.svg'),
  haptics('ui/haptics.svg'),
  privacy('ui/privacy.svg'),
  document('ui/document.svg'),
  info('ui/info.svg'),
  bell('ui/bell.svg'),
  alarm('ui/alarm.svg'),
  clock('ui/clock.svg'),
  timer('ui/timer.svg'),
  history('ui/history.svg'),
  update('ui/update.svg'),
  restart('ui/restart.svg'),
  star('ui/star.svg'),
  save('ui/save.svg'),
  folder('ui/folder.svg');

  const AppIcons(this._file, {this.zoom = 1});

  final String _file;

  /// Makes up for empty space around the older artwork, so every icon looks
  /// the same size.
  final double zoom;

  String get asset => 'assets/icons/$_file';
}

/// Draws one of [AppIcons]. Decorative: the text beside it, or the button's
/// tooltip, names it for screen readers.
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.size = 28});

  final AppIcons icon;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.scale(
    scale: icon.zoom,
    child: icon.asset.endsWith('.svg')
        ? SvgPicture.asset(
            icon.asset,
            width: size,
            height: size,
            excludeFromSemantics: true,
          )
        : Image.asset(
            icon.asset,
            width: size,
            height: size,
            excludeFromSemantics: true,
          ),
  );
}
