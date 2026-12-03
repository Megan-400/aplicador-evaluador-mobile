import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../state/timer/student_question_timer_controller.dart';

class StudentQuestionCountdown extends StatelessWidget {
  const StudentQuestionCountdown({required this.controller, super.key});

  final StudentQuestionTimerController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return _CountdownContent(controller: controller);
      },
    );
  }
}

class _CountdownContent extends StatelessWidget {
  const _CountdownContent({required this.controller});

  final StudentQuestionTimerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final color = controller.isExpired
        ? colors.error
        : controller.isCritical
        ? colors.error
        : controller.isWarning
        ? colors.tertiary
        : colors.primary;

    final label = controller.isExpired
        ? 'Tiempo agotado'
        : controller.isCritical
        ? 'Últimos segundos'
        : controller.isWarning
        ? 'El tiempo está por terminar'
        : 'Tiempo restante';

    return Semantics(
      container: true,
      excludeSemantics: true,
      liveRegion: controller.isCritical || controller.isExpired,
      label: label,
      value: controller.formattedRemaining,
      child: Container(
        key: const Key('student-question-countdown'),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              controller.isExpired
                  ? Icons.timer_off_outlined
                  : Icons.timer_outlined,
              size: AppDimensions.iconMedium,
              color: color,
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  controller.formattedRemaining,
                  key: const Key('student-question-countdown-value'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
