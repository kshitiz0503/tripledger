import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../members/data/models/member.dart';
import '../../expense_strings.dart';

/// Choose who paid. "Added by" is shown but can never be chosen.
/// Closes with the payer's user id.
class PayerScreen extends StatefulWidget {
  const PayerScreen({
    required this.members,
    required this.selected,
    required this.myId,
    this.addedByName,
    super.key,
  });

  final List<Member> members;
  final String selected;
  final String myId;

  /// Set when editing: the person who first added the expense.
  final String? addedByName;

  @override
  State<PayerScreen> createState() => _PayerScreenState();
}

class _PayerScreenState extends State<PayerScreen> {
  late String _selected = widget.selected;

  @override
  Widget build(BuildContext context) {
    final me = widget.members.where((m) => m.userId == widget.myId).firstOrNull;
    final addedBy = widget.addedByName ?? me?.name ?? '';
    return AppScreen(
      header: const ScreenHeader(
        title: ExpenseStrings.payerTitle,
        subtitle: ExpenseStrings.payerSubtitle,
        leading: HeaderBackButton(),
      ),
      children: [
        const InfoBanner(ExpenseStrings.payerNote),
        Semantics(
          header: true,
          child: const Text(ExpenseStrings.paidByLong, style: AppText.titleMd),
        ),
        RadioGroup<String>(
          groupValue: _selected,
          onChanged: (id) => setState(() => _selected = id ?? _selected),
          child: RowGroup(
            children: [
              for (final member in widget.members)
                RadioListTile<String>(
                  value: member.userId,
                  controlAffinity: ListTileControlAffinity.trailing,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.md,
                  ),
                  secondary: ExcludeSemantics(
                    child: MemberAvatar(
                      name: member.name,
                      isMe: member.userId == widget.myId,
                    ),
                  ),
                  title: Text(member.name, style: AppText.labelLg),
                  subtitle: Text(
                    member.userId == widget.myId
                        ? ExpenseStrings.you
                        : ExpenseStrings.tripMember,
                    style: AppText.bodySm,
                  ),
                ),
            ],
          ),
        ),
        Semantics(
          header: true,
          child: const Text(ExpenseStrings.addedByLong, style: AppText.titleMd),
        ),
        RowGroup(
          children: [
            AppRow(
              leading: ExcludeSemantics(
                child: MemberAvatar(
                  name: addedBy,
                  isMe: widget.addedByName == null,
                ),
              ),
              title: addedBy,
              subtitle: ExpenseStrings.addedByNote,
              trailing: const Icon(Icons.lock_outline, size: AppSize.iconMd),
            ),
          ],
        ),
        PinnedFooter(
          children: [
            AppButton(
              label: ExpenseStrings.useThis,
              onPressed: () => Navigator.pop(context, _selected),
            ),
          ],
        ),
      ],
    );
  }
}
