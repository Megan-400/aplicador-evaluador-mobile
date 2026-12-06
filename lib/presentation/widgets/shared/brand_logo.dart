import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';

/// Logo cuadrado con fondo tintado, dentro de las tarjetas de acceso.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Container(
        width: AppDimensions.accessLogoSize,
        height: AppDimensions.accessLogoSize,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadii.dialog),
          border: Border.all(color: colors.primary.withValues(alpha: 0.20)),
        ),
        child: Image.asset(
          'assets/images/branding/logo.png',
          fit: BoxFit.contain,
          semanticLabel: 'Logotipo de BigBitByte',
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.school_outlined,
              color: colors.primary,
              size: AppDimensions.iconLarge,
            );
          },
        ),
      ),
    );
  }
}
