import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/expense_row.dart';
import '../../data/models/expense.dart';
import '../expense_labels.dart';
import '../../expense_strings.dart';

/// Shows similar expenses. Returns true to save anyway.
Future<bool> showDuplicateSheet(
  BuildContext context,
  List<Expense> matches,
) async =>
    await showAppSheet<bool>(context, (_) => DuplicateSheet(matches)) ?? false;

class DuplicateSheet extends StatelessWidget {
  const DuplicateSheet(this.matches, {super.key});

  final List<Expense> matches;

  static const _maxShown = 3;

  @override
  Widget build(BuildContext context) => AppSheet(
    title: ExpenseStrings.duplicateTitle,
    message: ExpenseStrings.duplicateMessage,
    children: [
      for (final e in matches.take(_maxShown))
        ExpenseRow(
          title: e.description,
          time: AppDates.dayTime(e.recordedAt),
          paidBy: e.paidBy.name,
          addedBy: e.addedBy.name,
          paise: e.amount,
          status: e.status.kind,
          icon: e.category.icon,
        ),
      AppButton(
        label: ExpenseStrings.goBack,
        onPressed: () => Navigator.pop(context, false),
      ),
      AppButton(
        label: ExpenseStrings.saveAnyway,
        style: AppButtonStyle.secondary,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );
}
