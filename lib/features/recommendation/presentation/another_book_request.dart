import 'package:flutter/foundation.dart';

/// 책 카드에서 "다른 책 추천받기"를 눌렀을 때 추천 화면에 알리는 신호.
///
/// 뒤로 가기와 구분하기 위한 것이다. 뒤로 가면 추천받은 책이 그대로 남고, 이
/// 신호가 오면 추천 화면이 지금 책을 제외하고 다음 책을 고른다.
class AnotherBookRequest extends ChangeNotifier {
  void request() => notifyListeners();
}
