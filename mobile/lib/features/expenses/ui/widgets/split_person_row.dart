import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../data/models/expense.dart';
import '../../expense_strings.dart';

/// One person in the split: a tick box, and their share or a field for it.
class SplitPersonRow extends StatefulWidget {
  const SplitPersonRow({
    required this.name,
    required this.isMe,
    required this.included,
    required this.share,
    required this.method,
    required this.initialText,
    required this.onToggle,
    required this.onChanged,
    super.key,
  });

  final String name;
  final bool isMe;
  final bool included;

  /// Null while the shares do not add up.
  final int? share;
  final SplitMethod method;
  final String initialText;
  final VoidCallback onToggle;
  final ValueChanged<String> onChanged;

  @override
  State<SplitPersonRow> createState() => _SplitPersonRowState();
}

class _SplitPersonRowState extends State<SplitPersonRow> {
  static const _fieldWidth = 112.0;
  late final _text = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final person = MergeSemantics(
      child: InkWell(
        onTap: widget.onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touch),
          child: Row(
            spacing: AppSpace.sm,
            children: [
              Checkbox(
                value: widget.included,
                onChanged: (_) => widget.onToggle(),
              ),
              ExcludeSemantics(
                child: MemberAvatar(name: widget.name, isMe: widget.isMe),
              ),
              Expanded(child: Text(widget.name, style: AppText.labelLg)),
            ],
          ),
        ),
      ),
    );
    final value = _value(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xs,
        AppSpace.xs,
        AppSpace.md,
        AppSpace.xs,
      ),
      child: context.isLargeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [person, value],
            )
          : Row(
              children: [
                Expanded(child: person),
                value,
              ],
            ),
    );
  }

  Widget _value(BuildContext context) {
    if (!widget.included) {
      return Text(
        ExpenseStrings.notIncluded,
        style: AppText.bodySm.copyWith(color: context.colors.onSurfaceVariant),
      );
    }
    if (widget.method == SplitMethod.equal) return MoneyText(widget.share ?? 0);
    final percent = widget.method == SplitMethod.percent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: context.isLargeText ? _fieldWidth * 1.6 : _fieldWidth,
          child: Semantics(
            label: percent
                ? ExpenseStrings.percentOf(widget.name)
                : ExpenseStrings.shareOf(widget.name),
            child: TextField(
              controller: _text,
              onChanged: widget.onChanged,
              textAlign: TextAlign.right,
              style: AppText.monoMd.copyWith(color: context.colors.primary),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
              ],
              decoration: InputDecoration(
                fillColor: context.colors.surfaceLow,
                prefixText: percent ? null : '₹',
                suffixText: percent ? '%' : null,
              ),
            ),
          ),
        ),
        if (percent && widget.share != null)
          MoneyText(widget.share!, style: AppText.monoSm),
      ],
    );
  }
}
