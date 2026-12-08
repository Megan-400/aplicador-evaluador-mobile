import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../domain/entities/teacher/group.dart';
import '../../../widgets/teacher/status_chip.dart';

class GroupValidity extends StatelessWidget {
  const GroupValidity({required this.group, super.key});

  final Group group;

  @override
  Widget build(BuildContext context) {
    final endDate = group.endDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          endDate == null
              ? 'Sin fecha de fin'
              : 'Último día de vigencia: ${formatDate(endDate)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        StatusChip(
          label: group.isActive ? 'Activo' : 'Histórico',
          icon: group.isActive ? Icons.check_circle_outline : Icons.history,
          color: group.isActive ? AppColors.success : AppColors.warning,
        ),
      ],
    );
  }
}
