import 'package:flutter/material.dart';

import 'app_status.dart';

class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: const SafeArea(child: AppStatus.empty(message: '준비 중입니다')),
  );
}
