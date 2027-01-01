import 'package:al_matn_hub_flutter/features/hadith/data/models/hadith_model.dart';
import 'package:al_matn_hub_flutter/features/hadith/presentation/widgets/hadith_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Hadith sample(String english) => Hadith.fromJson({
    'Book': 'muslim',
    'Chapter_Number': 44,
    'Arabic_Text': 'نص',
    'English_Text': english,
    'In-book reference': 'Book 44, Hadith 280',
  });

  test('preserves the asset reference and the existing serialized key', () {
    final h = sample('Example');
    expect(h.In_book_reference, 'Book 44, Hadith 280');
    expect(Hadith.fromJson(h.toJson()).In_book_reference, h.In_book_reference);
  });

  testWidgets('shows the original when translation is missing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HadithCard(hadith: sample(''))),
      ),
    );
    expect(find.text('English translation unavailable'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('نص')).textDirection,
      TextDirection.rtl,
    );
  });

  testWidgets('readers can reveal the Arabic alongside English', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HadithCard(hadith: sample('Example'))),
      ),
    );
    await tester.tap(find.text('Arabic text'));
    await tester.pumpAndSettle();
    expect(find.text('نص'), findsOneWidget);
    expect(find.text('Example'), findsOneWidget);
  });
}
