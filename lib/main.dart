import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'core/router.dart';
import 'features/hadith/data/models/hadith_model.dart';
import 'features/notifications/data/fln_notification_gateway.dart';
import 'features/notifications/data/notification_gateway.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  await _setLocalTimeZone();

  await Hive.initFlutter();
  Hive.registerAdapter(HadithAdapter());

  final notifications = await startNotifications(
    _notificationGateway(),
    onTap: appRouter.go,
  );

  runApp(
    ProviderScope(
      overrides: [notificationGatewayProvider.overrideWithValue(notifications)],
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
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF007A33), // Emerald Green
          primary: const Color(0xFF007A33),
          secondary: const Color(0xFFB8860B), // Gold Accent
          surface: Colors.grey.shade50,
          onSurface: const Color(0xFF1A1A1A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: Colors.grey.shade50,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white60, // white
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          iconTheme: IconThemeData(color: Colors.white),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white60, // white
          selectedItemColor: Color(0xFFB8860B), // Gold
          unselectedItemColor: Colors.white60,
          elevation: 8,
          type: BottomNavigationBarType.fixed,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF007A33), // Emerald Green
          primary: const Color(0xFF007A33),
          secondary: const Color(0xFFB8860B), // Gold Accent
          surface: Colors.grey.shade50,
          onSurface: const Color(0xFF1A1A1A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: Colors.grey.shade50,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white60, // white
          foregroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          iconTheme: IconThemeData(color: Colors.white),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white60, // white
          selectedItemColor: Color(0xFFB8860B), // Gold
          unselectedItemColor: Colors.white60,
          elevation: 8,
          type: BottomNavigationBarType.fixed,
        ),
        useMaterial3: true,
      ),
      routerConfig: appRouter,
    );
  }
}
