import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../hasanat/presentation/hasanat_note_listener.dart';
import '../../../hasanat/presentation/reward_listener.dart';
import '../../../notifications/presentation/notification_sync_listener.dart';
import '../../../prayer_times/domain/location_sync.dart';
import '../../../updates/domain/update_controller.dart';
import '../../../../core/theme/app_palette.dart';

/// The bottom tabs' root routes, in tab order.
const tabRoutes = ['/home', '/quran', '/hadith', '/duas'];

/// The tab selected at [location]; pages outside the tabs light up Home.
int tabIndexFor(String location) {
  for (var i = tabRoutes.length - 1; i > 0; i--) {
    if (location.startsWith(tabRoutes[i])) return i;
  }
  return 0;
}

class MainScreen extends ConsumerStatefulWidget {
  final Widget child;
  const MainScreen({super.key, required this.child});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncLocation();
      // Once per launch; does nothing where updates are off.
      ref.read(updateControllerProvider.notifier).check();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onResume() {
    _syncLocation();
    ref.read(updateControllerProvider.notifier).resumed();
  }

  /// Re-checks GPS on open and resume while auto-detect is on. Never asks
  /// for permission here.
  Future<void> _syncLocation() async {
    final outcome = await ref
        .read(locationSyncProvider)
        .sync(userInitiated: false);
    final message = syncMessage(outcome, userInitiated: false);
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  int _calculateSelectedIndex(BuildContext context) =>
      tabIndexFor(GoRouterState.of(context).uri.toString());

  void _onItemTapped(int index, BuildContext context) =>
      context.go(tabRoutes[index]);

  @override
  Widget build(BuildContext context) {
    const double iconSizeNavBar = 32.0;
    final selected = _calculateSelectedIndex(context);

    Widget tabIcon(int index, Widget icon) =>
        Opacity(opacity: selected == index ? 1.0 : 0.4, child: icon);
    Widget image(String asset) =>
        Image.asset(asset, width: iconSizeNavBar, height: iconSizeNavBar);
    Widget svg(String asset) =>
        SvgPicture.asset(asset, width: iconSizeNavBar, height: iconSizeNavBar);

    return Scaffold(
      body: NotificationSyncListener(
        child: RewardListener(child: HasanatNoteListener(child: widget.child)),
      ),
      // Labels stay legible under their icons up to 1.15x.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: selected,
          onTap: (index) => _onItemTapped(index, context),
          selectedItemColor: context.palette.emerald,
          unselectedItemColor: Colors.grey,
          backgroundColor: context.palette.card.withValues(alpha: 0.7),
          selectedFontSize: 12,
          unselectedFontSize: 11,
          items: [
            BottomNavigationBarItem(
              icon: tabIcon(0, image('assets/icons/ic_home.png')),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: tabIcon(1, image('assets/icons/ic_quran.png')),
              label: 'Quran',
            ),
            BottomNavigationBarItem(
              icon: tabIcon(2, svg('assets/icons/hadith.svg')),
              label: 'Hadith',
            ),
            BottomNavigationBarItem(
              icon: tabIcon(3, svg('assets/icons/duas.svg')),
              label: 'Duas',
            ),
          ],
        ),
      ),
    );
  }
}
