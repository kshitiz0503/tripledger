import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/choice_chips.dart';
import '../../../../shared/widgets/date_field.dart';
import '../../../../shared/widgets/switch_row.dart';
import '../../../members/data/models/member.dart';
import '../../data/models/expense.dart';
import '../../data/models/expense_query.dart';
import '../../timeline_strings.dart';
import '../expense_labels.dart';

/// Person, date, category and payment method. Closes with a new query.
class FilterSheet extends StatefulWidget {
  const FilterSheet({required this.query, required this.members, super.key});

  final ExpenseQuery query;
  final List<Member> members;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late String? _paidBy = widget.query.paidBy;
  late String? _addedBy = widget.query.addedBy;
  late ExpenseCategory? _category = widget.query.category;
  late PaymentMethod? _method = widget.query.paymentMethod;
  late DateTime? _from = widget.query.from;
  late DateTime? _to = widget.query.to;
  late bool _edited = widget.query.editedOnly;
  late bool _deleted = widget.query.includeDeleted;

  void _apply() => Navigator.pop(
    context,
    ExpenseQuery(
      search: widget.query.search,
      status: widget.query.status,
      paidBy: _paidBy,
      addedBy: _addedBy,
      category: _category,
      paymentMethod: _method,
      from: _from,
      to: _to,
      editedOnly: _edited,
      includeDeleted: _deleted,
    ),
  );

  void _clear() => Navigator.pop(
    context,
    ExpenseQuery(search: widget.query.search, status: widget.query.status),
  );

  @override
  Widget build(BuildContext context) {
    final people = {for (final m in widget.members) m.userId: m.name};
    final from = DateField(
      label: TimelineStrings.from,
      value: _from,
      placeholder: TimelineStrings.anyDate,
      onChanged: (date) => setState(() => _from = date),
    );
    final to = DateField(
      label: TimelineStrings.to,
      value: _to,
      placeholder: TimelineStrings.anyDate,
      onChanged: (date) => setState(() => _to = date),
    );
    return AppSheet(
      title: TimelineStrings.filters,
      footer: [
        AppButton(label: TimelineStrings.applyFilters, onPressed: _apply),
        AppButton(
          label: TimelineStrings.clearFilters,
          style: AppButtonStyle.secondary,
          onPressed: _clear,
        ),
      ],
      children: [
        ChoiceChips(
          label: TimelineStrings.paidBy,
          options: people,
          selected: _paidBy,
          allowNone: true,
          onChanged: (value) => setState(() => _paidBy = value),
        ),
        ChoiceChips(
          label: TimelineStrings.addedBy,
          options: people,
          selected: _addedBy,
          allowNone: true,
          onChanged: (value) => setState(() => _addedBy = value),
        ),
        ChoiceChips(
          label: TimelineStrings.category,
          options: {for (final c in ExpenseCategory.values) c: c.label},
          selected: _category,
          allowNone: true,
          onChanged: (value) => setState(() => _category = value),
        ),
        ChoiceChips(
          label: TimelineStrings.paymentMethod,
          options: {for (final m in PaymentMethod.values) m: m.label},
          selected: _method,
          allowNone: true,
          onChanged: (value) => setState(() => _method = value),
        ),
        if (context.isLargeText) ...[
          from,
          to,
        ] else
          Row(
            spacing: AppSpace.md,
            children: [
              Expanded(child: from),
              Expanded(child: to),
            ],
          ),
        RowGroup(
          children: [
            SwitchRow(
              title: TimelineStrings.editedOnly,
              value: _edited,
              onChanged: (value) => setState(() => _edited = value),
            ),
            SwitchRow(
              title: TimelineStrings.includeDeleted,
              value: _deleted,
              onChanged: (value) => setState(() => _deleted = value),
            ),
          ],
        ),
      ],
    );
  }
}
