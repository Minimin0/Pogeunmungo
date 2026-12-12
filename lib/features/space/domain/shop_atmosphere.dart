/// 서점 안의 시간대. 기기 시각만으로 정하며 외부 날씨 API를 쓰지 않는다.
enum ShopTimeOfDay { morning, day, evening, night }

class ShopAtmosphere {
  const ShopAtmosphere._();

  /// 05–11시 아침, 11–17시 낮, 17–20시 저녁, 그 외 밤.
  static ShopTimeOfDay phaseAt(DateTime time) {
    final hour = time.hour;
    if (hour >= 5 && hour < 11) return ShopTimeOfDay.morning;
    if (hour >= 11 && hour < 17) return ShopTimeOfDay.day;
    if (hour >= 17 && hour < 20) return ShopTimeOfDay.evening;
    return ShopTimeOfDay.night;
  }

  /// 재촉하지 않는 짧은 인사말.
  static String greetingFor(ShopTimeOfDay phase) => switch (phase) {
    ShopTimeOfDay.morning => '맑은 아침이에요. 천천히 시작해요.',
    ShopTimeOfDay.day => '한낮의 서점이에요. 잠시 쉬어가요.',
    ShopTimeOfDay.evening => '저녁 빛이 창가에 들어와요.',
    ShopTimeOfDay.night => '고요한 밤이에요. 편히 쉬어가요.',
  };
}
