import 'package:flutter/material.dart';

class AppColors {
  static const deepWood = Color(0xFF392419);
  static const warmBrown = Color(0xFF865435);
  static const naturalWood = Color(0xFFC18D5C);
  static const softAmber = Color(0xFFF0A75B);
  static const cream = Color(0xFFF5EDE0);
  static const softSage = Color(0xFF929C79);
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
      seedColor: AppColors.warmBrown,
      primary: AppColors.deepWood,
      surface: AppColors.cream,
    ),
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: const TextTheme(
      headlineSmall: AppTypography.heading,
      bodyMedium: AppTypography.body,
    ),
    useMaterial3: true,
  );
}
