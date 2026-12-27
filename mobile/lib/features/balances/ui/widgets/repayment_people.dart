import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../balance_strings.dart';

/// Who pays whom, and how much.
class RepaymentPeople extends StatelessWidget {
  const RepaymentPeople({
    required this.fromName,
    required this.toName,
    required this.meIsFrom,
    required this.meIsTo,
    required this.amount,
    super.key,
  });

  final String fromName;
  final String toName;
  final bool meIsFrom;
  final bool meIsTo;

  /// Paise.
  final int amount;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: AppCard(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        spacing: AppSpace.sm,
        children: [
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpace.lg,
              children: [
                MemberAvatar(
                  name: fromName,
                  isMe: meIsFrom,
                  size: AppSize.touch,
                ),
                Icon(Icons.arrow_forward, color: context.colors.secondary),
                MemberAvatar(name: toName, isMe: meIsTo, size: AppSize.touch),
              ],
            ),
          ),
          Text(
            BalanceStrings.pays(fromName, toName),
            style: AppText.titleMd,
            textAlign: TextAlign.center,
          ),
          MoneyText(amount, style: AppText.display),
        ],
      ),
    ),
  );
}
