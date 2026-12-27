import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';
import 'money_text.dart';

/// The dark summary panel at the top of home, a trip and reports.
class NetPanel extends StatelessWidget {
  const NetPanel({
    required this.label,
    required this.paise,
    required this.facts,
    this.isNet = false,
    this.action,
    super.key,
  });

  final String label;
  final int paise;

  /// Shows + or - in front of the amount.
  final bool isNet;

  /// Small label and value pairs under the line.
  final List<(String label, String value)> facts;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = AppText.display.copyWith(color: c.onAction);
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(color: c.action, borderRadius: AppRadius.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.xs,
                children: [
                  Text(
                    label,
                    style: AppText.labelMd.copyWith(color: c.onActionMuted),
                  ),
                  if (isNet)
                    MoneyText.net(paise, style: amount)
                  else
                    MoneyText(paise, style: amount),
                ],
              ),
              ?action,
            ],
          ),
          Divider(color: c.onAction.withValues(alpha: 0.15)),
          if (context.isLargeText)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.sm,
              children: [for (final fact in facts) _Fact(fact)],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.sm,
              children: [
                for (final fact in facts) Expanded(child: _Fact(fact)),
              ],
            ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.fact);

  final (String label, String value) fact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fact.$1,
            style: AppText.labelSm.copyWith(color: c.onActionMuted),
          ),
          Text(fact.$2, style: AppText.titleMd.copyWith(color: c.onAction)),
        ],
      ),
    );
  }
}
