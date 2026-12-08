import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'core/router.dart';
import 'features/hadith/data/models/hadith_model.dart';
import 'features/hasanat/data/deed_store.dart';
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

  final notifications = await startNotifications(
    _notificationGateway(),
    onTap: appRouter.go,
  );

  runApp(
    ProviderScope(
      overrides: [
        notificationGatewayProvider.overrideWithValue(notifications),
        deedStoreProvider.overrideWithValue(deeds),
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

class AlMatnApp extends StatelessWidget {
  const AlMatnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Al-Matn Hub',
      debugShowCheckedModeBanner: false,
      locale: const Locale('en'),
      theme: _readingTheme(),
      routerConfig: appRouter,
    );
  }
}

ThemeData _readingTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xFF176348),
    primary: const Color(0xFF176348),
    primaryContainer: const Color(0xFFD9EDE2),
    secondary: const Color(0xFF785D28),
    surface: const Color(0xFFFFFEFA),
    onSurface: const Color(0xFF202D27),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  return base.copyWith(
    scaffoldBackgroundColor: const Color(0xFFF6F5EF),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      scrolledUnderElevation: 0,
      elevation: 0,
    ),
    textTheme: base.textTheme.copyWith(
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 17, height: 1.6),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.4),
    ),
  );
}
