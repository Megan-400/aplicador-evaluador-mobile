import 'package:flutter/material.dart';

/// Placeholder de las pestañas que se implementan en HU-MOV-021.
class TeacherTabPlaceholder extends StatelessWidget {
  const TeacherTabPlaceholder({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.construction_outlined,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text('Próximamente', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                '$title estará disponible en la próxima actualización.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
