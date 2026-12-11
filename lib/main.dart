import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/settings/counter_haptics.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/hadith/data/models/hadith_model.dart';
import 'features/hasanat/data/deed_store.dart';
import 'features/hasanat/data/reward_providers.dart';
import 'features/hasanat/data/reward_backup.dart';
import 'features/hasanat/data/hasanat_providers.dart';
import 'features/notifications/data/fln_notification_gateway.dart';
import 'features/notifications/data/notification_gateway.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  await _setLocalTimeZone();

  await Hive.initFlutter();
  Hive.registerAdapter(HadithAdapter());
  final deeds = await HiveDeedStore.open();
  final counterPreferences = await SharedPreferences.getInstance();
  final rewards = await Hive.openBox<String>('rewards');
  await finishRestore(rewards, deeds, counterPreferences);
  final themeMode = await loadThemeMode();

  final notifications = await startNotifications(
    _notificationGateway(),
    onTap: appRouter.go,
  );

  runApp(
    ProviderScope(
      overrides: [
        notificationGatewayProvider.overrideWithValue(notifications),
        deedStoreProvider.overrideWithValue(deeds),
        rewardBoxProvider.overrideWithValue(rewards),
        counterPreferencesProvider.overrideWithValue(counterPreferences),
        initialThemeModeProvider.overrideWithValue(themeMode),
      ],
      child: const AlMatnApp(),
    ),
  );
}

/// The timezone package defaults to UTC; use the phone's zone instead.
Future<void> _setLocalTimeZone() async {
  if (kIsWeb) return;
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
  } catch (_) {
    // Unknown zone name: alerts are scheduled as UTC instants either way.
  }
}

/// Notifications on Android and iOS only; elsewhere they do nothing.
NotificationGateway _notificationGateway() {
  final supported =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  return supported ? FlnNotificationGateway() : const NoopNotificationGateway();
}

class AlMatnApp extends ConsumerWidget {
  const AlMatnApp({super.key, this.router});

  /// The app's router unless a test gives its own.
  final GoRouter? router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Al-Matn Hub',
      debugShowCheckedModeBanner: false,
      locale: const Locale('en'),
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router ?? appRouter,
    );
  }
}
