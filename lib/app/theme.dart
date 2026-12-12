import 'package:flutter/material.dart';

/// Phase03 `DESIGN_SYSTEM.md`의 색 토큰. 값은 이 한 곳에서만 정의한다.
class AppColors {
  /// 화면 바탕.
  static const cream = Color(0xFFF7F0E4);

  /// 시트·카드 같은 올라온 면.
  static const surface = Color(0xFFFFF9EF);

  /// 기본 글자·진한 요소.
  static const ink = Color(0xFF392419);

  /// 보조 글자·강조 갈색.
  static const walnut = Color(0xFF6B3B1F);

  /// 주요 행동 버튼.
  static const apricot = Color(0xFFE99A4A);

  static const sage = Color(0xFF8FA783);

  /// 테두리·구분선.
  static const line = Color(0xFFE3D3BE);

  /// Phase03 목록에 없는 기존 나무색.
  static const naturalWood = Color(0xFFC18D5C);

  // 기존 이름. 값을 중복 정의하지 않고 새 토큰을 가리켜 기존 화면이 새 색을 따른다.
  static const deepWood = ink;
  static const warmBrown = walnut;
  static const softAmber = apricot;
  static const softSage = sage;
}

class AppSpacing {
  static const small = 8.0;
  static const medium = 16.0;
  static const large = 24.0;
}

class AppRadii {
  static const medium = 12.0;
}

class AppTypography {
  static const heading = TextStyle(fontSize: 24, fontWeight: FontWeight.w600);
  static const body = TextStyle(fontSize: 16);
}

class AppTheme {
  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.walnut,
      primary: AppColors.ink,
      surface: AppColors.surface,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line),
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: const TextTheme(
      headlineSmall: AppTypography.heading,
      bodyMedium: AppTypography.body,
    ),
    useMaterial3: true,
  );
}
