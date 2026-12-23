import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// Scrollable page body shared by the initial screens.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.children, this.maxWidth = 640});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );
}
