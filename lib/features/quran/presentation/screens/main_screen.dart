import 'package:al_matn_hub_flutter/core/widgets/brand_icon.dart';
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
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: NotificationSyncListener(child: widget.child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateSelectedIndex(context),
        onDestinationSelected: (index) => _onItemTapped(index, context),
        height: 68,
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
        destinations: [
          for (final entry in const {
            BrandGlyph.home: 'Home',
            BrandGlyph.quran: 'Quran',
            BrandGlyph.hadith: 'Hadith',
            BrandGlyph.duas: 'Duas',
            BrandGlyph.bookmarks: 'Bookmarks',
          }.entries)
            NavigationDestination(
              icon: BrandIcon(entry.key),
              selectedIcon: BrandIcon(
                entry.key,
                color: colors.onPrimaryContainer,
              ),
              label: entry.value,
            ),
        ],
      ),
    );
  }
}
