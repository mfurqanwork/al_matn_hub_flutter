import 'package:al_matn_hub_flutter/features/notifications/data/notification_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_notification_gateway.dart';

void main() {
  test('a working plugin is used', () async {
    final gw = FakeNotificationGateway();
    final started = await startNotifications(gw, onTap: (_) {});
    expect(started, same(gw));
    expect(gw.onTap, isNotNull);
  });

  test('a plugin that fails to start falls back to no notifications', () async {
    final gw = FakeNotificationGateway(failInit: true);
    final started = await startNotifications(gw, onTap: (_) {});
    expect(started, isA<NoopNotificationGateway>());
  });
}
