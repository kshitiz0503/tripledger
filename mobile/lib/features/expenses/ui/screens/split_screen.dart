import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_format.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/segmented_tabs.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../data/models/expense.dart';
import '../../logic/split_calculator.dart';
import '../../logic/split_draft.dart';
import '../../expense_strings.dart';
import '../widgets/split_person_row.dart';

/// Who shares the cost, and how. Closes with a [SplitDraft].
class SplitScreen extends StatefulWidget {
  const SplitScreen({
    required this.total,
    required this.draft,
    required this.names,
    required this.myId,
    super.key,
  });

  /// Paise.
  final int total;
  final SplitDraft draft;

  /// Names by user id.
  final Map<String, String> names;
  final String myId;

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen> {
  late SplitDraft _draft = widget.draft;

  void _setAmount(String userId, String text) => setState(
    () => _draft = _draft.copyWith(
      amounts: {..._draft.amounts, userId: parseRupees(text) ?? 0},
    ),
  );

  void _setPercent(String userId, String text) => setState(
    () => _draft = _draft.copyWith(
      basisPoints: {..._draft.basisPoints, userId: parsePercent(text) ?? 0},
    ),
  );

  String _fieldText(String userId) => switch (_draft.method) {
    SplitMethod.equal => '',
    SplitMethod.amount => formatPaise(_draft.amounts[userId] ?? 0).substring(1),
    SplitMethod.percent => formatPercent(_draft.basisPoints[userId] ?? 0),
  };

  @override
  Widget build(BuildContext context) {
    final total = widget.total;
    final shares = _draft.shares(total);
    return AppScreen(
      header: ScreenHeader(
        title: ExpenseStrings.splitTitle,
        subtitle: ExpenseStrings.total(formatPaise(total)),
        leading: const HeaderBackButton(),
      ),
      children: [
        SegmentedTabs(
          options: const {
            SplitMethod.equal: ExpenseStrings.equal,
            SplitMethod.amount: ExpenseStrings.amounts,
            SplitMethod.percent: ExpenseStrings.percent,
          },
          selected: _draft.method,
          onChanged: (method) =>
              setState(() => _draft = _draft.withMethod(method, total)),
        ),
        RowGroup(
          children: [
            for (final id in _draft.people)
              SplitPersonRow(
                // A new key refills the field when the method changes.
                key: ValueKey('$id-${_draft.method}'),
                name: widget.names[id] ?? '',
                isMe: id == widget.myId,
                included: _draft.included.contains(id),
                share: shares?[id],
                method: _draft.method,
                initialText: _fieldText(id),
                onToggle: () => setState(() => _draft = _draft.toggle(id)),
                onChanged: (text) => _draft.method == SplitMethod.amount
                    ? _setAmount(id, text)
                    : _setPercent(id, text),
              ),
          ],
        ),
        PinnedFooter(
          children: [
            _Allocated(draft: _draft, total: total),
            AppButton(
              label: ExpenseStrings.applySplit,
              onPressed: shares == null
                  ? null
                  : () => Navigator.pop(context, _draft),
            ),
          ],
        ),
      ],
    );
  }
}

/// Says whether the shares add up, and how much is missing.
class _Allocated extends StatelessWidget {
  const _Allocated({required this.draft, required this.total});

  final SplitDraft draft;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (draft.order.isEmpty) {
      return const InfoBanner.error(ExpenseStrings.chooseSomeone);
    }
    final percent = draft.method == SplitMethod.percent;
    final whole = percent ? totalBasisPoints : total;
    final given = draft.method == SplitMethod.equal ? whole : draft.allocated;
    String show(int value) =>
        percent ? '${formatPercent(value)}%' : formatPaise(value);
    final missing = whole - given;
    return InfoBanner(
      missing == 0
          ? '${show(given)} / ${show(whole)}'
          : '${show(given)} / ${show(whole)} · '
                '${missing > 0 ? ExpenseStrings.left(show(missing)) : ExpenseStrings.over(show(-missing))}',
      title: ExpenseStrings.allocated,
      icon: missing == 0 ? Icons.check_circle_outline : Icons.error_outline,
      tone: missing == 0 ? PanelTone.success : PanelTone.warning,
    );
  }
}
