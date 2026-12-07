import 'package:al_matn_hub_flutter/features/prayer_times/presentation/widgets/today_title.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;
import 'prayer_times_screen_test.dart' show app;

/// 11:00 on Sunday 6 December 2026 in Lahore.
final dec6 = DateTime.utc(2026, 12, 6, 6);

Widget bar() => Scaffold(appBar: AppBar(title: const TodayTitle()));

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets("shows the city and today's Hijri date", (tester) async {
    await tester.pumpWidget(app(bar(), lahore, dec6));
    await tester.pumpAndSettle();
    expect(find.text('Lahore'), findsOneWidget);
    expect(find.text('26 Jumada al-Akhirah 1448'), findsOneWidget);
  });

  testWidgets('uses the city date, not the phone date', (tester) async {
    // 20:00 UTC on 6 December is already 7 December in Lahore.
    await tester.pumpWidget(app(bar(), lahore, DateTime.utc(2026, 12, 6, 20)));
    await tester.pumpAndSettle();
    expect(find.text('27 Jumada al-Akhirah 1448'), findsOneWidget);
  });

  testWidgets('without a location shows the app name and the date', (
    tester,
  ) async {
    await tester.pumpWidget(app(bar(), null, dec6));
    await tester.pumpAndSettle();
    expect(find.text('Al-Matn Hub'), findsOneWidget);
    expect(find.textContaining('Jumada al-Akhirah 1448'), findsOneWidget);
  });
}
