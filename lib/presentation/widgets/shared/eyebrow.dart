import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

/// Renglón decorativo con línea + texto en mayúsculas.
class Eyebrow extends StatelessWidget {
  const Eyebrow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: 24, height: 2, color: colors.primary),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            'TU SIGUIENTE GRAN IDEA EMPIEZA AQUÍ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.primary,
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
