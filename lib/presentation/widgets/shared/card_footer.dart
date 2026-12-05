import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

/// Pie de tarjeta con un mensaje corto.
class CardFooter extends StatelessWidget {
  const CardFooter({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall,
        textAlign: TextAlign.center,
      ),
    );
  }
}
