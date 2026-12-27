import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../data/models/expense.dart';
import '../../timeline_strings.dart';
import '../expense_labels.dart';

/// All, Confirmed, Pending and Disputed, with counts.
class StatusFilter extends StatelessWidget {
  const StatusFilter({
    required this.counts,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final Map<ExpenseStatus?, int> counts;
  final ExpenseStatus? selected;
  final ValueChanged<ExpenseStatus?> onChanged;

  static const _order = [
    ExpenseStatus.confirmed,
    ExpenseStatus.pending,
    ExpenseStatus.disputed,
    ExpenseStatus.recorded,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget chip(ExpenseStatus? status, Color fill, Color ink) {
      final count = counts[status] ?? 0;
      final on = selected == status;
      return ChoiceChip(
        label: Text(
          status == null
              ? TimelineStrings.all(count)
              : '${status.kind.label} ($count)',
        ),
        selected: on,
        showCheckmark: false,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        labelStyle: AppText.labelMd.copyWith(color: on ? c.onAction : ink),
        selectedColor: c.action,
        backgroundColor: fill,
        side: BorderSide(color: on ? c.secondary : Colors.transparent),
        shape: const StadiumBorder(),
        onSelected: (_) => onChanged(status),
      );
    }

    return Wrap(
      spacing: AppSpace.sm,
      children: [
        chip(null, c.surfaceHigh, c.onSurface),
        for (final status in _order)
          // "Recorded" exists only in trips that do not ask payers to confirm.
          if (status != ExpenseStatus.recorded || (counts[status] ?? 0) > 0)
            switch (status) {
              ExpenseStatus.confirmed => chip(
                status,
                AppColors.confirmedContainer,
                AppColors.onConfirmedContainer,
              ),
              ExpenseStatus.pending => chip(
                status,
                AppColors.pendingContainer,
                AppColors.onPendingContainer,
              ),
              ExpenseStatus.disputed => chip(
                status,
                AppColors.disputedContainer,
                AppColors.onDisputedContainer,
              ),
              ExpenseStatus.recorded => chip(
                status,
                c.surfaceHigh,
                c.onSurface,
              ),
            },
      ],
    );
  }
}
