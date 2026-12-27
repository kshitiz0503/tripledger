import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/expense.dart';
import '../../data/models/history_entry.dart';
import '../../logic/expense_actions.dart';
import '../../logic/expense_providers.dart';
import '../../timeline_strings.dart';

/// Comments, oldest first, and a field to add one.
class CommentsSection extends ConsumerStatefulWidget {
  const CommentsSection(this.expense, {super.key});

  final Expense expense;

  @override
  ConsumerState<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends ConsumerState<CommentsSection>
    with SubmitState {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final sent = await submit(
      () => ref
          .read(expenseActionsProvider)
          .comment(widget.expense.id, _text.text),
    );
    if (sent && mounted) setState(_text.clear);
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(expenseHistoryProvider(widget.expense.id)).value;
    if (history == null) return const SizedBox.shrink();
    final comments = [
      for (final entry in history.reversed)
        if (entry.action == HistoryAction.commented) entry,
    ];
    final canComment =
        ref.watch(tripPermissionsProvider(widget.expense.tripId))?.canComment ??
        false;
    final c = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Semantics(
            header: true,
            child: const Text(TimelineStrings.comments, style: AppText.titleMd),
          ),
          if (comments.isEmpty)
            Text(
              TimelineStrings.noComments,
              style: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
            ),
          for (final entry in comments)
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.actor.name} · '
                    '${AppDates.dayTime(entry.createdAt)}',
                    style: AppText.labelSm.copyWith(color: c.onSurfaceVariant),
                  ),
                  Text(entry.comment ?? '', style: AppText.bodyMd),
                ],
              ),
            ),
          if (canComment) ...[
            AppTextField(
              label: TimelineStrings.addComment,
              controller: _text,
              errorText: fieldError('text'),
              maxLines: 3,
            ),
            if (formError({'text'}) case final error?) InfoBanner.error(error),
            AppButton(
              label: TimelineStrings.send,
              style: AppButtonStyle.secondary,
              loading: submitting,
              onPressed: _send,
            ),
          ],
        ],
      ),
    );
  }
}
