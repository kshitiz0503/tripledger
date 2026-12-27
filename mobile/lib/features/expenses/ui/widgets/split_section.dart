import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../data/models/expense.dart';
import '../../timeline_strings.dart';

/// Each person's share.
class SplitSection extends StatelessWidget {
  const SplitSection(this.expense, {super.key});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final people = expense.split.participants;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Semantics(
            header: true,
            child: Text(switch (expense.split.method) {
              SplitMethod.equal => TimelineStrings.equalSplit(people.length),
              SplitMethod.amount => TimelineStrings.amountSplit(people.length),
              SplitMethod.percent => TimelineStrings.percentSplit(
                people.length,
              ),
            }, style: AppText.titleMd),
          ),
          for (final person in people)
            MergeSemantics(
              child: Row(
                spacing: AppSpace.sm,
                children: [
                  Expanded(
                    child: Text(
                      person.userId == expense.paidBy.id
                          ? TimelineStrings.payer(person.name)
                          : person.name,
                      style: AppText.bodyMd,
                    ),
                  ),
                  MoneyText(person.share),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
