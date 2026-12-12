import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pogeunmungo/app/theme.dart';

void main() {
  group('Phase03 디자인 토큰', () {
    test('값이 Phase03 DESIGN_SYSTEM.md와 같다', () {
      expect(AppColors.cream, const Color(0xFFF7F0E4));
      expect(AppColors.surface, const Color(0xFFFFF9EF));
      expect(AppColors.ink, const Color(0xFF392419));
      expect(AppColors.walnut, const Color(0xFF6B3B1F));
      expect(AppColors.apricot, const Color(0xFFE99A4A));
      expect(AppColors.sage, const Color(0xFF8FA783));
      expect(AppColors.line, const Color(0xFFE3D3BE));
    });

    test('기존 이름은 같은 값을 가리켜 기존 화면이 새 색을 따른다', () {
      expect(AppColors.deepWood, AppColors.ink);
      expect(AppColors.warmBrown, AppColors.walnut);
      expect(AppColors.softAmber, AppColors.apricot);
      expect(AppColors.softSage, AppColors.sage);
    });

    test('Phase03 목록에 없는 naturalWood는 그대로 둔다', () {
      expect(AppColors.naturalWood, const Color(0xFFC18D5C));
    });
  });

  group('AppTheme.light', () {
    test('배경은 cream, 시트·카드 면은 surface', () {
      expect(AppTheme.light.scaffoldBackgroundColor, AppColors.cream);
      expect(AppTheme.light.colorScheme.surface, AppColors.surface);
    });

    test('주요 글자색은 ink, 구분선은 line', () {
      expect(AppTheme.light.colorScheme.primary, AppColors.ink);
      expect(AppTheme.light.dividerTheme.color, AppColors.line);
    });
  });
}
