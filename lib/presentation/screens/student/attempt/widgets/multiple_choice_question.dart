import 'package:flutter/material.dart';

import '../../../../../core/theme/app_radii.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../domain/entities/questions/student_question_option.dart';

/// Opciones seleccionables de una pregunta de opción múltiple.
///
/// [StudentQuestionOption.value] se utiliza como identificador visual,
/// por ejemplo `A`, `B`, `C` o `D`.
///
/// [StudentQuestionOption.label] contiene la respuesta completa que se
/// muestra al alumno y se comunica al controlador.
class MultipleChoiceQuestion extends StatelessWidget {
  const MultipleChoiceQuestion({
    required this.questionId,
    required this.options,
    required this.selectedAnswer,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final int questionId;
  final List<StudentQuestionOption> options;

  /// Texto completo de la respuesta seleccionada.
  ///
  /// Por ejemplo: `Herencia`.
  final String selectedAnswer;

  /// Comunica la etiqueta completa y no la clave visual.
  final ValueChanged<String> onChanged;

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (options.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        child: Text(
          'Esta pregunta no contiene '
          'opciones disponibles.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onErrorContainer,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    final selectedLabel = _selectedLabel();

    return RadioGroup<String>(
      groupValue: selectedLabel,
      onChanged: (label) {
        if (enabled && label != null) {
          onChanged(label);
        }
      },
      child: Column(
        key: ValueKey<String>('multiple-choice-$questionId'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < options.length; index++) ...[
            _ChoiceOption(
              questionId: questionId,
              index: index,
              option: options[index],
              selected: options[index].label == selectedLabel,
              enabled: enabled,
              onPressed: () {
                if (enabled) {
                  onChanged(options[index].label);
                }
              },
            ),
            if (index < options.length - 1)
              const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }

  /// Obtiene la etiqueta que debe aparecer seleccionada.
  ///
  /// La compatibilidad con [StudentQuestionOption.value] permite abrir
  /// intentos que hayan guardado temporalmente `A`, `B`, `C` o `D` con
  /// una versión anterior de la aplicación.
  String? _selectedLabel() {
    final normalizedAnswer = selectedAnswer.trim();

    if (normalizedAnswer.isEmpty) {
      return null;
    }

    for (final option in options) {
      if (option.label == normalizedAnswer ||
          option.value == normalizedAnswer) {
        return option.label;
      }
    }

    return null;
  }
}

class _ChoiceOption extends StatelessWidget {
  const _ChoiceOption({
    required this.questionId,
    required this.index,
    required this.option,
    required this.selected,
    required this.enabled,
    required this.onPressed,
  });

  final int questionId;
  final int index;
  final StudentQuestionOption option;
  final bool selected;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final backgroundColor = selected
        ? colors.primaryContainer
        : colors.surfaceContainerHighest;

    final borderColor = selected ? colors.primary : colors.outlineVariant;

    final textColor = enabled ? colors.onSurface : colors.onSurfaceVariant;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label:
          'Opción ${option.value}: '
          '${option.label}',
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: InkWell(
          key: ValueKey<String>('choice-$questionId-$index'),
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(color: borderColor, width: selected ? 2 : 1),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Radio<String>(value: option.label, enabled: enabled),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OptionIdentifier(
                        value: option.value,
                        selected: selected,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        option.label,
                        key: ValueKey<String>(
                          'choice-label-'
                          '$questionId-$index',
                        ),
                        softWrap: true,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.4,
                          color: textColor,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionIdentifier extends StatelessWidget {
  const _OptionIdentifier({required this.value, required this.selected});

  final String value;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? colors.primary : colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.circular),
        border: Border.all(color: selected ? colors.primary : colors.outline),
      ),
      child: Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelMedium?.copyWith(
          color: selected ? colors.onPrimary : colors.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
