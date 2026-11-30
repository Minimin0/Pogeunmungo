import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/shared/space/interaction_id.dart';

void main() {
  group('InteractionId', () {
    test('lists the six stable interaction areas', () {
      expect(InteractionId.values.map((i) => i.id), [
        'librarianCounter',
        'emotionShelf',
        'readingDesk',
        'myBookshelf',
        'myRoom',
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
  });
}
