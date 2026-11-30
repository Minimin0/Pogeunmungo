import 'catalog_format_exception.dart';
import 'taxonomy.dart';
import 'validators.dart';

/// 추천 이유가 어디서 선택되었는지. UI는 [fallback]을 개인 맞춤 이유처럼
/// 보여 주면 안 된다.
enum ReasonSource { theme, restGoal, fallback }

class BookReason {
  const BookReason({required this.text, required this.source});

  final String text;
  final ReasonSource source;
}

/// 검수 카탈로그의 도서 한 권.
///
/// 항상 [Book.fromJson]의 검증을 거쳐 만들어지므로 모든 인스턴스는 계약을
/// 만족한다. 필드는 JSON·DB와 같은 이름을 쓰고, 분류는 slug 문자열로 직렬화한다.
class Book {
  Book._({
    required this.id,
    required this.title,
    required this.author,
    required this.publisher,
    required this.publishedOn,
    required this.isbn,
    required this.catalogVersion,
    required this.reviewStatus,
    required this.isActive,
    required this.themes,
    required this.restGoals,
    required this.genres,
    required this.keywords,
    required this.readingBurden,
    required this.summary,
    required this.recommendationReasons,
    required this.coverAsset,
  });

  /// 알 수 없는 필드를 거부하고, 위반 위치를 [path]로 시작하는 메시지에 담아
  /// [CatalogFormatException]을 던진다.
  factory Book.fromJson(Object? json, {String path = 'book'}) {
    if (json is! Map) {
      throw CatalogFormatException('$path: JSON 객체여야 합니다');
    }
    for (final key in json.keys) {
      if (key is! String || !_fields.contains(key)) {
        throw CatalogFormatException('$path.$key: 알 수 없는 필드입니다');
      }
    }

    final id = _requiredString(json, 'id', path);
    if (!isCanonicalUuid(id)) {
      throw CatalogFormatException('$path.id: 소문자 하이픈 UUID여야 합니다 ($id)');
    }

    final publishedOn = _optionalString(json, 'publishedOn', path);
    if (publishedOn != null && !isValidIsoDate(publishedOn)) {
      throw CatalogFormatException(
        '$path.publishedOn: 실제 달력의 YYYY-MM-DD여야 합니다 ($publishedOn)',
      );
    }

    final rawIsbn = _optionalString(json, 'isbn', path);
    String? isbn;
    if (rawIsbn != null) {
      isbn = normalizeIsbn(rawIsbn);
      if (isbn == null) {
        throw CatalogFormatException(
          '$path.isbn: 유효한 ISBN-10/13이 아닙니다 ($rawIsbn)',
        );
      }
    }

    final statusSlug = _requiredString(json, 'reviewStatus', path);
    final reviewStatus = ReviewStatus.fromSlug(statusSlug);
    if (reviewStatus == null) {
      throw CatalogFormatException(
        '$path.reviewStatus: draft|reviewed|rejected 중 하나여야 합니다 ($statusSlug)',
      );
    }

    final burdenSlug = _requiredString(json, 'readingBurden', path);
    final readingBurden = ReadingBurden.fromSlug(burdenSlug);
    if (readingBurden == null) {
      throw CatalogFormatException(
        '$path.readingBurden: light|medium|heavy 중 하나여야 합니다 ($burdenSlug)',
      );
    }

    final themes = _slugList(
      json,
      'themes',
      path,
      EmotionTheme.fromSlug,
      allowEmpty: false,
    );
    final restGoals = _slugList(
      json,
      'restGoals',
      path,
      RestGoal.fromSlug,
      allowEmpty: false,
    );
    final genres = _slugList(
      json,
      'genres',
      path,
      (slug) => isKnownGenre(slug) ? slug : null,
      allowEmpty: false,
    );
    final keywords = _slugList(
      json,
      'keywords',
      path,
      (slug) => slug,
      allowEmpty: true,
    );

    final isActive = json['isActive'];
    if (isActive is! bool) {
      throw CatalogFormatException('$path.isActive: true 또는 false여야 합니다');
    }

    return Book._(
      id: id,
      title: _requiredString(json, 'title', path),
      author: _requiredString(json, 'author', path),
      publisher: _optionalString(json, 'publisher', path),
      publishedOn: publishedOn,
      isbn: isbn,
      catalogVersion: _requiredString(json, 'catalogVersion', path),
      reviewStatus: reviewStatus,
      isActive: isActive,
      themes: List.unmodifiable(themes),
      restGoals: List.unmodifiable(restGoals),
      genres: List.unmodifiable(genres),
      keywords: List.unmodifiable(keywords),
      readingBurden: readingBurden,
      summary: _requiredString(json, 'summary', path),
      recommendationReasons: Map.unmodifiable(
        _reasons(json, path, themes: themes, restGoals: restGoals),
      ),
      coverAsset: _optionalString(json, 'coverAsset', path),
    );
  }

  static const _fields = {
    'id',
    'title',
    'author',
    'publisher',
    'publishedOn',
    'isbn',
    'catalogVersion',
    'reviewStatus',
    'isActive',
    'themes',
    'restGoals',
    'genres',
    'keywords',
    'readingBurden',
    'summary',
    'recommendationReasons',
    'coverAsset',
  };

  /// 소문자 하이픈 UUID. 최초 등록 후 바뀌지 않는다.
  final String id;
  final String title;
  final String author;
  final String? publisher;

  /// 시간대 없는 `YYYY-MM-DD`.
  final String? publishedOn;

  /// 하이픈 없는 정규 ISBN-10/13.
  final String? isbn;

  /// 카탈로그 파일 전체의 버전과 같은 값.
  final String catalogVersion;
  final ReviewStatus reviewStatus;
  final bool isActive;
  final List<EmotionTheme> themes;
  final List<RestGoal> restGoals;
  final List<String> genres;
  final List<String> keywords;
  final ReadingBurden readingBurden;
  final String summary;

  /// `default`, `theme:<slug>`, `goal:<slug>` 키를 쓰는 검수된 추천 이유.
  final Map<String, String> recommendationReasons;
  final String? coverAsset;

  /// 신규 추천 대상인지. 비활성 도서도 기존 책장에서는 열람할 수 있다.
  bool get isRecommendable => reviewStatus == ReviewStatus.reviewed && isActive;

  /// 이유 선택 순서: 감정 테마 → 휴식 목적 → 기본 이유. 선택된 출처를 함께
  /// 돌려주므로 기본 이유를 맞춤 이유로 오해하게 표시하지 않을 수 있다.
  BookReason reasonFor({EmotionTheme? theme, RestGoal? restGoal}) {
    if (theme != null) {
      final text = recommendationReasons['theme:${theme.slug}'];
      if (text != null) {
        return BookReason(text: text, source: ReasonSource.theme);
      }
    }
    if (restGoal != null) {
      final text = recommendationReasons['goal:${restGoal.slug}'];
      if (text != null) {
        return BookReason(text: text, source: ReasonSource.restGoal);
      }
    }
    return BookReason(
      text: recommendationReasons['default']!,
      source: ReasonSource.fallback,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'author': author,
    'publisher': publisher,
    'publishedOn': publishedOn,
    'isbn': isbn,
    'catalogVersion': catalogVersion,
    'reviewStatus': reviewStatus.name,
    'isActive': isActive,
    'themes': [for (final theme in themes) theme.slug],
    'restGoals': [for (final goal in restGoals) goal.slug],
    'genres': [...genres],
    'keywords': [...keywords],
    'readingBurden': readingBurden.name,
    'summary': summary,
    'recommendationReasons': {...recommendationReasons},
    'coverAsset': coverAsset,
  };
}

String _requiredString(Map json, String key, String path) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw CatalogFormatException('$path.$key: 비어 있지 않은 문자열이어야 합니다');
  }
  return value;
}

String? _optionalString(Map json, String key, String path) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String || value.trim().isEmpty) {
    throw CatalogFormatException('$path.$key: null이거나 비어 있지 않은 문자열이어야 합니다');
  }
  return value;
}

/// 문자열 배열을 [parse]로 변환한다. 빈 값·알 수 없는 slug는 해당 인덱스를,
/// 중복과 빈 배열은 배열 자체를 위치로 보고한다.
List<T> _slugList<T extends Object>(
  Map json,
  String key,
  String path,
  T? Function(String slug) parse, {
  required bool allowEmpty,
}) {
  final value = json[key];
  if (value is! List) {
    throw CatalogFormatException('$path.$key: 문자열 배열이어야 합니다');
  }
  final result = <T>[];
  final seen = <String>{};
  for (var i = 0; i < value.length; i++) {
    final item = value[i];
    if (item is! String || item.trim().isEmpty) {
      throw CatalogFormatException('$path.$key[$i]: 비어 있지 않은 문자열이어야 합니다');
    }
    final parsed = parse(item);
    if (parsed == null) {
      throw CatalogFormatException('$path.$key[$i]: 허용되지 않는 값입니다 ($item)');
    }
    if (!seen.add(item)) {
      throw CatalogFormatException('$path.$key: 중복된 값이 있습니다 ($item)');
    }
    result.add(parsed);
  }
  if (result.isEmpty && !allowEmpty) {
    throw CatalogFormatException('$path.$key: 비어 있을 수 없습니다');
  }
  return result;
}

Map<String, String> _reasons(
  Map json,
  String path, {
  required List<EmotionTheme> themes,
  required List<RestGoal> restGoals,
}) {
  final value = json['recommendationReasons'];
  if (value is! Map) {
    throw CatalogFormatException('$path.recommendationReasons: 객체여야 합니다');
  }
  final result = <String, String>{};
  for (final entry in value.entries) {
    final key = entry.key;
    final where = '$path.recommendationReasons[$key]';
    if (key is! String) {
      throw CatalogFormatException('$where: 키는 문자열이어야 합니다');
    }
    final text = entry.value;
    if (text is! String || text.trim().isEmpty) {
      throw CatalogFormatException('$where: 비어 있지 않은 문자열이어야 합니다');
    }
    if (key != 'default') {
      if (key.startsWith('theme:')) {
        final theme = EmotionTheme.fromSlug(key.substring('theme:'.length));
        if (theme == null || !themes.contains(theme)) {
          throw CatalogFormatException('$where: 도서에 태그된 감정 테마만 쓸 수 있습니다');
        }
      } else if (key.startsWith('goal:')) {
        final goal = RestGoal.fromSlug(key.substring('goal:'.length));
        if (goal == null || !restGoals.contains(goal)) {
          throw CatalogFormatException('$where: 도서에 태그된 휴식 목적만 쓸 수 있습니다');
        }
      } else {
        throw CatalogFormatException(
          '$where: default, theme:<slug>, goal:<slug> 중 하나여야 합니다',
        );
      }
    }
    result[key] = text;
  }
  if (!result.containsKey('default')) {
    throw CatalogFormatException(
      '$path.recommendationReasons: 검수된 default 이유가 필요합니다',
    );
  }
  return result;
}
