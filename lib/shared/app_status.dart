import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'app_button.dart';

enum AppStatusKind { loading, error, empty }

class AppStatus extends StatelessWidget {
  const AppStatus.loading({super.key, this.message = '불러오는 중입니다'})
    : kind = AppStatusKind.loading,
      onRetry = null;

  const AppStatus.error({super.key, this.message = '문제가 발생했습니다', this.onRetry})
    : kind = AppStatusKind.error;

  const AppStatus.empty({super.key, this.message = '표시할 내용이 없습니다'})
    : kind = AppStatusKind.empty,
      onRetry = null;

  final AppStatusKind kind;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kind == AppStatusKind.loading)
              const CircularProgressIndicator(),
            if (kind == AppStatusKind.loading)
              const SizedBox(height: AppSpacing.medium),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.medium),
              AppButton(label: '다시 시도', onPressed: onRetry),
            ],
          ],
        ),
      ),
    ),
  );
}
