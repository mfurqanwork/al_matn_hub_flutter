import 'package:al_matn_hub_flutter/features/duas/domain/dua_models.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_providers.dart';
import 'package:al_matn_hub_flutter/features/duas/domain/dua_search.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('real asset loads', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final book = await c.read(duaBookProvider.future);
    expect(book.categories.length, greaterThanOrEqualTo(25));
    expect(book.categories.take(2).map((c) => c.id), ['morning', 'evening']);
    expect(book.adhkar[AdhkarKind.morning], hasLength(23));
    expect(book.adhkar[AdhkarKind.evening], contains('78e'));
    expect(book.chapters, hasLength(132));
    for (final ids in book.adhkar.values) {
      for (final id in ids) {
        expect(book.duas.containsKey(id), isTrue, reason: id);
      }
    }
    expect(book.source, contains('Hisnul Muslim'));
    expect(searchDuas(book, 'اصبحنا'), isNotEmpty);
  });
}
