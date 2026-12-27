import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/member.dart';
import '../../logic/member_providers.dart';
import '../../member_strings.dart';

enum _MemberAction { makeAdmin, makeMember, remove }

class MemberRow extends ConsumerWidget {
  const MemberRow({
    required this.tripId,
    required this.member,
    required this.net,
    required this.isMe,
    required this.canManage,
    super.key,
  });

  final String tripId;
  final Member member;

  /// Null until the balances have loaded.
  final int? net;
  final bool isMe;
  final bool canManage;

  Future<void> _manage(BuildContext context, WidgetRef ref) async {
    final action = await showAppSheet<_MemberAction>(
      context,
      (sheet) => AppSheet(
        title: member.name,
        children: [
          if (member.isAdmin)
            AppButton(
              label: MemberStrings.makeMember,
              style: AppButtonStyle.secondary,
              onPressed: () => Navigator.pop(sheet, _MemberAction.makeMember),
            )
          else
            AppButton(
              label: MemberStrings.makeAdmin,
              style: AppButtonStyle.secondary,
              onPressed: () => Navigator.pop(sheet, _MemberAction.makeAdmin),
            ),
          if (!isMe)
            AppButton(
              label: MemberStrings.remove,
              style: AppButtonStyle.danger,
              onPressed: () => Navigator.pop(sheet, _MemberAction.remove),
            ),
        ],
      ),
    );
    if (action == null || !context.mounted) return;
    final actions = ref.read(memberActionsProvider);
    try {
      switch (action) {
        case _MemberAction.makeAdmin:
          await actions.changeRole(tripId, member.userId, MemberRole.admin);
        case _MemberAction.makeMember:
          await actions.changeRole(tripId, member.userId, MemberRole.member);
        case _MemberAction.remove:
          final confirmed = await showConfirmSheet(
            context,
            title: MemberStrings.removeTitle(member.name),
            message: MemberStrings.removeMessage,
            confirmLabel: MemberStrings.removeButton,
            destructive: true,
          );
          if (confirmed != null) await actions.remove(tripId, member.userId);
      }
    } on AppException catch (error) {
      if (context.mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badge = member.isAdmin && member.isActive
        ? const StatusBadge(StatusKind.recorded, text: MemberStrings.admin)
        : null;
    return AppRow(
      leading: ExcludeSemantics(
        child: MemberAvatar(name: member.name, isMe: isMe),
      ),
      title: isMe ? MemberStrings.you(member.name) : member.name,
      subtitle: member.isActive
          ? 'Joined ${AppDates.day(member.joinedAt)}'
          : MemberStrings.left,
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (net != null) _Net(net!),
          if (context.isLargeText) ?badge,
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!context.isLargeText) ?badge,
          if (canManage && member.isActive)
            IconButton(
              tooltip: MemberStrings.manage(member.name),
              icon: const Icon(Icons.more_vert),
              onPressed: () => _manage(context, ref),
            ),
        ],
      ),
    );
  }
}

class _Net extends StatelessWidget {
  const _Net(this.net);

  final int net;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (String text, Color color) = switch (net) {
      > 0 => (MemberStrings.owed(formatPaise(net)), c.positive),
      < 0 => (MemberStrings.owes(formatPaise(-net)), c.negative),
      _ => (MemberStrings.settled, c.onSurfaceVariant),
    };
    return Text(text, style: AppText.monoSm.copyWith(color: color));
  }
}
