import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

/// Separador con texto centrado (línea — texto — línea).
class AccessSeparator extends StatelessWidget {
  const AccessSeparator({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(child: Divider(color: colors.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: Divider(color: colors.outlineVariant)),
      ],
    );
  }
}
