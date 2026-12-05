import 'package:flutter/material.dart';

/// Fondo con gradiente y ambient que comparten las pantallas de acceso.
class AccessBackground extends StatelessWidget {
  const AccessBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.48, 1],
          colors: [
            isDark ? const Color(0xFF0C1523) : colors.primaryContainer,
            theme.scaffoldBackgroundColor,
            isDark ? const Color(0xFF101C2C) : colors.surface,
          ],
        ),
      ),
    );
  }
}
