import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../notifications/presentation/notification_sync_listener.dart';
import '../../../prayer_times/domain/location_sync.dart';
import '../../../updates/domain/update_controller.dart';

/// The bottom tabs' root routes, in tab order.
const tabRoutes = ['/home', '/quran', '/hadith', '/duas', '/bookmarks'];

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

    return Scaffold(
      body: NotificationSyncListener(child: widget.child),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _calculateSelectedIndex(context),
        onTap: (index) => _onItemTapped(index, context),
        selectedItemColor: const Color(0xFF007A33),
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white70,
        items: [
          BottomNavigationBarItem(
            icon: Opacity(
              opacity: _calculateSelectedIndex(context) == 0 ? 1.0 : 0.4,
              child: Image.asset(
                'assets/icons/ic_home.png',
                width: iconSizeNavBar,
                height: iconSizeNavBar,
              ),
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Opacity(
              opacity: _calculateSelectedIndex(context) == 1 ? 1.0 : 0.4,
              child: Image.asset(
                'assets/icons/ic_quran.png',
                width: iconSizeNavBar,
                height: iconSizeNavBar,
              ),
            ),
            label: 'Quran',
          ),
          BottomNavigationBarItem(
            icon: Opacity(
              opacity: _calculateSelectedIndex(context) == 2 ? 1.0 : 0.4,
              child: Image.asset(
                'assets/icons/ic_quran.png', // Same icon as quran
                width: iconSizeNavBar,
                height: iconSizeNavBar,
              ),
            ),
            label: 'Hadith',
          ),
          BottomNavigationBarItem(
            icon: Opacity(
              opacity: _calculateSelectedIndex(context) == 3 ? 1.0 : 0.4,
              child: const Icon(
                Icons.volunteer_activism_outlined,
                size: iconSizeNavBar,
                color: Color(0xFF007A33),
              ),
            ),
            label: 'Duas',
          ),
          BottomNavigationBarItem(
            icon: Opacity(
              opacity: _calculateSelectedIndex(context) == 4 ? 1.0 : 0.4,
              child: Image.asset(
                'assets/icons/ic_bookmark.png',
                width: iconSizeNavBar,
                height: iconSizeNavBar,
              ),
            ),
            label: 'Bookmarks',
          ),
        ],
      ),
    );
  }
}
