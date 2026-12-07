import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/space/interaction_id.dart';

void main() {
  group('InteractionId', () {
    test('lists the seven stable interaction areas', () {
      expect(InteractionId.values.map((i) => i.id), [
        'librarianCounter',
        'emotionShelf',
        'readingDesk',
        'myBookshelf',
        'myRoom',
        'togetherRoom',
        'exit',
      ]);
    });

    test('ids are unique', () {
      final ids = InteractionId.values.map((i) => i.id).toSet();

      expect(ids, hasLength(InteractionId.values.length));
    });

    test('fromId resolves known ids and rejects others', () {
      expect(InteractionId.fromId('readingDesk'), InteractionId.readingDesk);
      expect(InteractionId.fromId('사서'), isNull);
      expect(InteractionId.fromId('ReadingDesk'), isNull);
      expect(InteractionId.fromId(''), isNull);
    });

    test('frozen external ids round-trip independently of enum names', () {
      const frozenIds = {
        InteractionId.librarianCounter: 'librarianCounter',
        InteractionId.emotionShelf: 'emotionShelf',
        InteractionId.readingDesk: 'readingDesk',
        InteractionId.myBookshelf: 'myBookshelf',
        InteractionId.myRoom: 'myRoom',
        InteractionId.togetherRoom: 'togetherRoom',
        InteractionId.exit: 'exit',
      };
      for (final entry in frozenIds.entries) {
        expect(entry.key.id, entry.value);
        expect(InteractionId.fromId(entry.value), entry.key);
      }
    });
  });
}
