import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// SiswaWorks logo. Until [asset] is added to the project, a neutral brand
/// mark is drawn in its place so no screen ever shows a broken image.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 40});

  static const asset = 'assets/images/siswaworks_logo.jpeg';

  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    // The logo artwork is a full-bleed square, so round it like an app icon.
    borderRadius: BorderRadius.circular(size * 0.24),
    child: Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'SiswaWorks',
      errorBuilder: (context, _, _) => Semantics(
        label: 'SiswaWorks',
        image: true,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: AppTheme.brandGradient,
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Icon(
            Icons.work_outline_rounded,
            size: size * 0.56,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}
