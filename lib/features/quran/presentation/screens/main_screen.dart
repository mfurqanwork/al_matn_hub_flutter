import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../notifications/presentation/notification_sync_listener.dart';
import '../../../prayer_times/domain/location_sync.dart';
import '../../../updates/domain/update_controller.dart';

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

  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/quran')) {
      return 1;
    }
    if (location.startsWith('/hadith')) {
      return 2;
    }
    if (location.startsWith('/bookmarks')) {
      return 3;
    }
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/quran');
        break;
      case 2:
        context.go('/hadith');
        break;
      case 3:
        context.go('/bookmarks');
        break;
    }
  }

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
