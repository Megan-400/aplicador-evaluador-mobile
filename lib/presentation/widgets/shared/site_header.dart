import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';

/// Cabecera superior con logo, wordmark y etiqueta del portal.
class SiteHeader extends StatelessWidget {
  const SiteHeader({required this.roleLabel, super.key});

  /// Texto de la etiqueta a la derecha del wordmark
  /// (por ejemplo, 'Portal del estudiante' o 'Portal del docente').
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.mobileHorizontal,
        vertical: AppSpacing.md,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showPortalLabel = constraints.maxWidth >= 340;

          return Row(
            children: [
              SizedBox(
                width: AppDimensions.minimumTouchTarget,
                height: AppDimensions.minimumTouchTarget,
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
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'BigBit'),
                      TextSpan(
                        text: 'Byte.',
                        style: TextStyle(color: colors.primary),
                      ),
                    ],
                  ),
                  style: theme.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showPortalLabel) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadii.circular),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 8, color: colors.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Text(roleLabel, style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
