import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../data/models/invite.dart';
import '../../logic/member_providers.dart';
import '../../member_strings.dart';

/// Active invite links, each with a Revoke button. Admins only.
class InviteList extends ConsumerWidget {
  const InviteList({required this.tripId, super.key});

  final String tripId;

  Future<void> _revoke(
    BuildContext context,
    WidgetRef ref,
    Invite invite,
  ) async {
    final confirmed = await showConfirmSheet(
      context,
      title: MemberStrings.revokeTitle,
      message: MemberStrings.revokeMessage,
      confirmLabel: MemberStrings.revokeButton,
      destructive: true,
    );
    if (confirmed == null) return;
    try {
      await ref.read(memberActionsProvider).revokeInvite(tripId, invite.id);
    } on AppException catch (error) {
      if (context.mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView(
    value: ref.watch(invitesProvider(tripId)),
    loadingLabel: MemberStrings.inviteLoading,
    errorTitle: MemberStrings.inviteError,
    onRetry: () => ref.invalidate(invitesProvider(tripId)),
    builder: (invites) => [
      if (invites.isEmpty)
        const InfoBanner(MemberStrings.noInvites, icon: Icons.link_off)
      else
        RowGroup(
          children: [
            for (final invite in invites)
              AppRow(
                leading: const RowIcon(Icons.link),
                title: invite.code,
                subtitle: MemberStrings.expires(AppDates.day(invite.expiresAt)),
                trailing: AppButton(
                  label: MemberStrings.revoke,
                  style: AppButtonStyle.text,
                  expand: false,
                  onPressed: () => _revoke(context, ref, invite),
                ),
              ),
          ],
        ),
    ],
  );
}
