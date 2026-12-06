import 'package:al_matn_hub_flutter/features/prayer_times/presentation/widgets/next_prayer_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'prayer_schedule_test.dart' show lahore;
import 'prayer_times_screen_test.dart' show app;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  testWidgets('shows the next prayer, countdown and city', (tester) async {
    // 06:00 UTC = 11:00 in Lahore; Dhuhr at 11:55.
    await tester.pumpWidget(
      app(
        const Scaffold(body: NextPrayerCard()),
        lahore,
        DateTime.utc(2026, 12, 6, 6),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Next: Dhuhr'), findsOneWidget);
    expect(find.text('in 55m · Lahore'), findsOneWidget);
    expect(find.byIcon(Icons.mosque_rounded), findsOneWidget);
  });

  testWidgets('without a location invites the user to set one', (tester) async {
    await tester.pumpWidget(
      app(
        const Scaffold(body: NextPrayerCard()),
        null,
        DateTime.utc(2026, 12, 6, 6),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prayer Times'), findsOneWidget);
    expect(find.text('Set your location for prayer times'), findsOneWidget);
  });
}
