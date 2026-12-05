import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../widgets/shared/access_background.dart';
import '../widgets/shared/brand_logo.dart';
import '../widgets/shared/card_footer.dart';
import '../widgets/shared/eyebrow.dart';
import '../widgets/shared/site_header.dart';
import '../widgets/shared/tagline.dart';

/// Pantalla inicial que permite elegir entre Docente y Alumno.
/// Replica la pantalla '/' del cliente web.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({
    required this.onStudentTap,
    required this.onTeacherTap,
    super.key,
  });

  final VoidCallback onStudentTap;
  final VoidCallback onTeacherTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AccessBackground()),
          SafeArea(
            child: Column(
              children: [
                const SiteHeader(roleLabel: 'Portal BigBitByte'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.mobileHorizontal,
                      vertical: AppSpacing.lg,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          children: [
                            const Eyebrow(),
                            const SizedBox(height: AppSpacing.md),
                            Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  Container(height: 4, color: colors.primary),
                                  Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    child: _buildContent(theme),
                                  ),
                                  const CardFooter(
                                    text:
                                        '◇  Un espacio seguro para aprender '
                                        'y crear.',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            const Tagline(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BrandLogo(),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Selecciona tu perfil',
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Elige cómo quieres ingresar a BigBitByte.',
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        _RoleCard(
          key: const Key('role-card-teacher'),
          icon: Icons.person_outline,
          title: 'Docente',
          description: 'Inicia sesión con tu cuenta.',
          onTap: onTeacherTap,
        ),
        const SizedBox(height: AppSpacing.md),
        _RoleCard(
          key: const Key('role-card-student'),
          icon: Icons.groups_outlined,
          title: 'Alumno',
          description: 'Ingresa con tu PIN personal.',
          onTap: onStudentTap,
        ),
      ],
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: colors.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}