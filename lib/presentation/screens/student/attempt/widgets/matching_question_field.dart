import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../../core/theme/app_radii.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../domain/entities/questions/student_matching_columns.dart';
import '../../../../../domain/entities/questions/student_matching_pair.dart';

/// Permite relacionar cada elemento izquierdo
/// con una opción derecha.
/// Para v2 recibe [columns]. Para compatibilidad
/// con v1 puede recibir [pairs].
class MatchingQuestionField extends StatefulWidget {
  const MatchingQuestionField({
    required this.questionId,
    required this.initialAnswer,
    required this.onChanged,
    this.columns,
    this.pairs = const [],
    this.enabled = true,
    super.key,
  });

  final int questionId;

  /// Contrato v2: columnas independientes.
  final StudentMatchingColumns? columns;

  /// Compatibilidad temporal con v1.
  final List<StudentMatchingPair> pairs;

  final String initialAnswer;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  State<MatchingQuestionField> createState() {
    return _MatchingQuestionFieldState();
  }
}

class _MatchingQuestionFieldState extends State<MatchingQuestionField> {
  late Map<String, String> _selections;

  List<String> get _leftItems {
    final columns = widget.columns;

    if (columns != null && columns.isNotEmpty) {
      return columns.leftItems;
    }

    return widget.pairs.map((pair) => pair.left).toList(growable: false);
  }

  List<String> get _rightOptions {
    final columns = widget.columns;

    if (columns != null && columns.isNotEmpty) {
      return columns.rightOptions;
    }

    return widget.pairs
        .map((pair) => pair.right)
        .toSet()
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();

    _selections = _decodeAnswer(widget.initialAnswer);
  }

  @override
  void didUpdateWidget(covariant MatchingQuestionField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.questionId != widget.questionId ||
        oldWidget.initialAnswer != widget.initialAnswer) {
      _selections = _decodeAnswer(widget.initialAnswer);
    }
  }

  Map<String, String> _decodeAnswer(String answer) {
    if (answer.trim().isEmpty) {
      return <String, String>{};
    }

    try {
      final decoded = jsonDecode(answer);

      if (decoded is! Map) {
        return <String, String>{};
      }

      return decoded.map((key, value) {
        return MapEntry(key.toString(), value.toString());
      });
    } on FormatException {
      return <String, String>{};
    }
  }

  void _select({required String left, required String? right}) {
    setState(() {
      if (right == null || right.isEmpty) {
        _selections.remove(left);
      } else {
        _selections[left] = right;
      }
    });

    if (_selections.isEmpty) {
      widget.onChanged('');
      return;
    }

    widget.onChanged(jsonEncode(_selections));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final leftItems = _leftItems;
    final rightOptions = _rightOptions;

    if (leftItems.isEmpty || rightOptions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
        child: Text(
          'Esta pregunta no contiene '
          'relaciones disponibles.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onErrorContainer,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      key: ValueKey<String>(
        'matching-question-'
        '${widget.questionId}',
      ),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Selecciona la relación '
          'correspondiente para cada '
          'elemento.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
          child: Text(
            '${_selections.length} de '
            '${leftItems.length} relaciones '
            'seleccionadas',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (var index = 0; index < leftItems.length; index++) ...[
          _MatchingItem(
            questionId: widget.questionId,
            index: index,
            totalItems: leftItems.length,
            leftItem: leftItems[index],
            rightOptions: rightOptions,
            selectedValue: _selections[leftItems[index]],
            enabled: widget.enabled,
            onChanged: (value) {
              _select(left: leftItems[index], right: value);
            },
          ),
          if (index < leftItems.length - 1)
            const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }
}

class _MatchingItem extends StatelessWidget {
  const _MatchingItem({
    required this.questionId,
    required this.index,
    required this.totalItems,
    required this.leftItem,
    required this.rightOptions,
    required this.selectedValue,
    required this.enabled,
    required this.onChanged,
  });

  final int questionId;
  final int index;
  final int totalItems;
  final String leftItem;
  final List<String> rightOptions;
  final String? selectedValue;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      container: true,
      label:
          'Relación ${index + 1} '
          'de $totalItems',
      child: Card(
        key: ValueKey<String>('matching-item-$questionId-$index'),
        margin: EdgeInsets.zero,
        elevation: 0,
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: BorderSide(
            color: selectedValue == null
                ? colors.outlineVariant
                : colors.primary,
            width: selectedValue == null ? 1 : 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MatchingItemNumber(
                    number: index + 1,
                    selected: selectedValue != null,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      leftItem,
                      key: ValueKey<String>(
                        'matching-left-'
                        '$questionId-$index',
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                      softWrap: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Divider(height: 1, color: colors.outlineVariant),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                key: ValueKey<String>('matching-$questionId-$index'),
                initialValue: selectedValue,
                isExpanded: true,
                menuMaxHeight: 360,
                decoration: InputDecoration(
                  labelText: 'Selecciona una relación',
                  prefixIcon: const Icon(Icons.link_outlined),
                  helperText: selectedValue == null
                      ? 'Respuesta pendiente'
                      : 'Relación seleccionada',
                  helperStyle: theme.textTheme.bodySmall?.copyWith(
                    color: selectedValue == null
                        ? colors.onSurfaceVariant
                        : colors.primary,
                  ),
                ),
                selectedItemBuilder: (context) {
                  return [
                    for (final option in rightOptions)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          option,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                  ];
                },
                items: [
                  for (
                    var optionIndex = 0;
                    optionIndex < rightOptions.length;
                    optionIndex++
                  )
                    DropdownMenuItem<String>(
                      value: rightOptions[optionIndex],
                      child: _MatchingDropdownOption(
                        option: rightOptions[optionIndex],
                        index: optionIndex,
                        isLast: optionIndex == rightOptions.length - 1,
                      ),
                    ),
                ],
                onChanged: enabled ? onChanged : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchingItemNumber extends StatelessWidget {
  const _MatchingItemNumber({required this.number, required this.selected});

  final int number;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: selected ? colors.primary : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadii.circular),
        border: Border.all(color: selected ? colors.primary : colors.outline),
      ),
      child: selected
          ? Icon(Icons.check, size: 18, color: colors.onPrimary)
          : Text(
              number.toString(),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }
}

class _MatchingDropdownOption extends StatelessWidget {
  const _MatchingDropdownOption({
    required this.option,
    required this.index,
    required this.isLast,
  });

  final String option;
  final int index;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.circular),
            ),
            child: Text(
              String.fromCharCode(65 + index),
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSecondaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              option,
              softWrap: true,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
