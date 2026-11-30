import '../../../shared/catalog/validators.dart';

/// 사용자가 직접 책장에 보관한 책 한 권.
///
/// 게스트 항목은 [userId]가 null이며 앱 세션 메모리에만 존재한다. 로그인
/// 항목은 `(userId, bookId)`가 고유하다.
class BookshelfItem {
  /// ID가 정규 UUID가 아니거나 [savedAt]이 UTC가 아니면 [ArgumentError].
  factory BookshelfItem({
    String? userId,
    required String bookId,
    required DateTime savedAt,
  }) {
    if (userId != null && !isCanonicalUuid(userId)) {
      throw ArgumentError.value(userId, 'userId', '소문자 하이픈 UUID여야 합니다');
    }
    if (!isCanonicalUuid(bookId)) {
      throw ArgumentError.value(bookId, 'bookId', '소문자 하이픈 UUID여야 합니다');
    }
    if (!savedAt.isUtc) {
      throw ArgumentError.value(savedAt, 'savedAt', 'UTC 시각이어야 합니다');
    }
    return BookshelfItem._(userId, bookId, savedAt);
  }

  const BookshelfItem._(this.userId, this.bookId, this.savedAt);

  final String? userId;
  final String bookId;
  final DateTime savedAt;

  bool get isGuest => userId == null;

  @override
  bool operator ==(Object other) =>
      other is BookshelfItem &&
      other.userId == userId &&
      other.bookId == bookId &&
      other.savedAt == savedAt;

  @override
  int get hashCode => Object.hash(userId, bookId, savedAt);
}
