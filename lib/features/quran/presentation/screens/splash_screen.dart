import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../notifications/data/notification_gateway.dart';
import '../../../notifications/presentation/notification_sync_listener.dart';

/// Reading fonts are loaded by the reader. Home never waits for the mushaf.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    String route;
    try {
      route = await startRoute(
        ref.read(notificationGatewayProvider),
      ).timeout(const Duration(seconds: 3), onTimeout: () => '/home');
    } catch (_) {
      route = '/home';
    }
    if (mounted) context.go(route);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        SvgPicture.asset('assets/icons/splash_bg.svg', fit: BoxFit.cover),
        Center(
          child: Image.asset('assets/icons/logo.png', width: 150, height: 150),
        ),
      ],
    ),
  );
}
