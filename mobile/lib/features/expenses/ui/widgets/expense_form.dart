import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/choice_chips.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../members/data/models/member.dart';
import '../../data/models/expense.dart';
import '../../logic/expense_form_data.dart';
import '../../logic/split_draft.dart';
import '../expense_labels.dart';
import '../../expense_strings.dart';
import '../screens/payer_screen.dart';
import '../screens/split_screen.dart';
import 'evidence_card.dart';

/// The fields shared by adding and editing an expense.
class ExpenseForm extends StatefulWidget {
  const ExpenseForm({
    required this.data,
    required this.members,
    required this.names,
    required this.myId,
    required this.onChanged,
    this.addedByName,
    super.key,
  });

  final ExpenseFormData data;

  /// People who can pay or share: active members.
  final List<Member> members;

  /// Names of everyone, including people who left.
  final Map<String, String> names;
  final String myId;

  /// Set when editing.
  final String? addedByName;
  final VoidCallback onChanged;

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  late final _amount = TextEditingController(text: _data.amountText);
  late final _description = TextEditingController(text: _data.description);

  ExpenseFormData get _data => widget.data;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    change();
    widget.onChanged();
  }

  Future<void> _choosePayer() async {
    final payer = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => PayerScreen(
          members: widget.members,
          selected: _data.payerId,
          myId: widget.myId,
          addedByName: widget.addedByName,
        ),
      ),
    );
    if (payer != null) _update(() => _data.payerId = payer);
  }

  Future<void> _chooseSplit() async {
    final split = await Navigator.push<SplitDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => SplitScreen(
          total: _data.amount ?? 0,
          draft: _data.split,
          names: widget.names,
          myId: widget.myId,
        ),
      ),
    );
    if (split != null) _update(() => _data.split = split);
  }

  @override
  Widget build(BuildContext context) {
    final errors = _data.errors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              AppTextField.amount(
                label: ExpenseStrings.amount,
                controller: _amount,
                errorText: errors['amount'],
                textInputAction: TextInputAction.next,
                onChanged: (text) => _update(() => _data.amountText = text),
              ),
              AppTextField(
                label: ExpenseStrings.description,
                hint: ExpenseStrings.descriptionHint,
                controller: _description,
                errorText: errors['description'],
                onChanged: (text) => _update(() => _data.description = text),
              ),
              ChoiceChips(
                label: ExpenseStrings.category,
                options: {for (final c in ExpenseCategory.values) c: c.label},
                icons: {for (final c in ExpenseCategory.values) c: c.icon},
                selected: _data.category,
                errorText: errors['category'],
                onChanged: (value) => _update(() => _data.category = value),
              ),
              ChoiceChips(
                label: ExpenseStrings.paymentMethod,
                options: {for (final m in PaymentMethod.values) m: m.label},
                selected: _data.paymentMethod,
                errorText: errors['paymentMethod'],
                onChanged: (value) =>
                    _update(() => _data.paymentMethod = value),
              ),
            ],
          ),
        ),
        EvidenceCard(
          photos: _data.photos,
          errorText: errors['attachmentIds'],
          onChanged: (photos) => _update(() => _data.photos = photos),
        ),
        _attribution(context),
        RowGroup(
          children: [
            AppRow(
              leading: const RowIcon(Icons.call_split),
              title: _splitTitle,
              subtitle: _splitDetail,
              subtitleWidget: errors['split'] == null
                  ? null
                  : Text(
                      errors['split']!,
                      style: AppText.bodySm.copyWith(
                        color: context.colors.negative,
                      ),
                    ),
              trailing: const Icon(Icons.chevron_right, size: AppSize.iconMd),
              onTap: _chooseSplit,
            ),
          ],
        ),
      ],
    );
  }

  Widget _attribution(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        SectionHeader(
          ExpenseStrings.attribution,
          actionLabel: ExpenseStrings.change,
          onAction: _choosePayer,
        ),
        Row(
          spacing: AppSpace.md,
          children: [
            Expanded(
              child: _Person(
                label: ExpenseStrings.paidBy,
                name: widget.names[_data.payerId] ?? '',
              ),
            ),
            Expanded(
              child: _Person(
                label: ExpenseStrings.addedBy,
                name: widget.addedByName ?? widget.names[widget.myId] ?? '',
              ),
            ),
          ],
        ),
      ],
    ),
  );

  String get _splitTitle {
    final how = switch (_data.split.method) {
      SplitMethod.equal => ExpenseStrings.splitEqually,
      SplitMethod.amount => ExpenseStrings.splitByAmount,
      SplitMethod.percent => ExpenseStrings.splitByPercent,
    };
    return '$how · ${ExpenseStrings.people(_data.split.order.length)}';
  }

  String get _splitDetail {
    final amount = _data.amount ?? 0;
    if (amount == 0) return ExpenseStrings.enterAmountFirst;
    final shares = _data.split.shares(amount)?.values.toList();
    if (shares == null) return ExpenseStrings.splitNeedsWork;
    shares.sort();
    final low = formatPaise(shares.first);
    final high = formatPaise(shares.last);
    return low == high
        ? ExpenseStrings.each(low)
        : ExpenseStrings.eachBetween(low, high);
  }
}

class _Person extends StatelessWidget {
  const _Person({required this.label, required this.name});

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: c.surfaceLow,
          borderRadius: AppRadius.control,
          border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xs,
          children: [
            Text(
              label,
              style: AppText.labelSm.copyWith(color: c.onSurfaceVariant),
            ),
            Text(name, style: AppText.labelLg),
          ],
        ),
      ),
    );
  }
}
