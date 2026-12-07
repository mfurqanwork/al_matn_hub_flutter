import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('flutter_local_notifications is imported only by the adapter', () {
    final importers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where(
          (f) => f.readAsStringSync().contains(
            'package:flutter_local_notifications',
          ),
        )
        .map((f) => f.uri.pathSegments.last)
        .toList();
    expect(importers, ['fln_notification_gateway.dart']);
  });

  test('alerts use a white-on-transparent status icon that is kept', () {
    final icon = File(
      'android/app/src/main/res/drawable/ic_stat_notification.xml',
    ).readAsStringSync();
    expect(icon, contains('<vector'));
    expect(icon, contains('android:fillColor="#FFFFFFFF"'));
    final gateway = File(
      'lib/features/notifications/data/fln_notification_gateway.dart',
    ).readAsStringSync();
    expect(gateway, contains("'@drawable/ic_stat_notification'"));
    expect(gateway, isNot(contains('@mipmap/launcher_icon')));
    final keep = File(
      'android/app/src/main/res/raw/keep.xml',
    ).readAsStringSync();
    expect(keep, contains('@drawable/ic_stat_notification'));
  });

  test('manifest asks for notifications and opt-in exact alarms only', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifest, contains('android.permission.SCHEDULE_EXACT_ALARM'));
    expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(manifest, contains('ScheduledNotificationBootReceiver'));
    expect(manifest, isNot(contains('USE_EXACT_ALARM')));
  });
}
