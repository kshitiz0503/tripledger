import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/dates/date_format.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/invite.dart';
import '../../logic/member_providers.dart';
import '../../member_strings.dart';

/// Share a link or QR code, or add people from earlier trips.
class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> with SubmitState {
  static const _qrSize = 200.0;

  String get _tripId => widget.tripId;
  String get _tripName =>
      ref.read(tripDetailProvider(_tripId)).value?.name ?? '';

  Future<void> _create() =>
      submit(() => ref.read(memberActionsProvider).createInvite(_tripId));

  Future<void> _copy(Invite invite) async {
    await Clipboard.setData(ClipboardData(text: invite.url));
    if (mounted) showMessage(context, MemberStrings.copied);
  }

  Future<void> _add(String userId, String name) async {
    try {
      await ref.read(memberActionsProvider).add(_tripId, userId);
      if (mounted) showMessage(context, MemberStrings.added(name));
    } on AppException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = ref.watch(tripDetailProvider(_tripId)).value;
    return AppScreen(
      header: ScreenHeader(
        title: MemberStrings.inviteTitle,
        subtitle: trip?.name,
        leading: const HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: ref.watch(invitesProvider(_tripId)),
          loadingLabel: MemberStrings.inviteLoading,
          errorTitle: MemberStrings.inviteError,
          onRetry: () => ref.invalidate(invitesProvider(_tripId)),
          builder: (invites) => [
            if (invites.isEmpty)
              _noLink()
            else
              _link(
                invites.reduce(
                  (a, b) => a.expiresAt.isAfter(b.expiresAt) ? a : b,
                ),
              ),
          ],
        ),
        _contacts(),
        AppButton(
          label: MemberStrings.openTrip,
          style: AppButtonStyle.secondary,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }

  Widget _noLink() => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        const Text(MemberStrings.linkNote, style: AppText.bodyMd),
        if (formError() case final error?) InfoBanner.error(error),
        AppButton(
          label: MemberStrings.createLink,
          icon: Icons.link,
          loading: submitting,
          onPressed: _create,
        ),
      ],
    ),
  );

  Widget _link(Invite invite) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        const Text(
          MemberStrings.scan,
          style: AppText.titleMd,
          textAlign: TextAlign.center,
        ),
        Center(
          // Always dark on white, so any camera can read it.
          child: QrImageView(
            data: invite.url,
            size: _qrSize,
            backgroundColor: AppColors.onStatus,
            semanticsLabel: MemberStrings.qrLabel,
          ),
        ),
        Text(invite.url, style: AppText.monoSm, textAlign: TextAlign.center),
        Text(
          '${MemberStrings.linkNote} '
          '${MemberStrings.expires(AppDates.day(invite.expiresAt))}.',
          style: AppText.bodySm,
          textAlign: TextAlign.center,
        ),
        AppButton(
          label: MemberStrings.shareLink,
          icon: Icons.ios_share,
          onPressed: () => ref
              .read(shareServiceProvider)
              .shareText(MemberStrings.shareText(_tripName, invite.url)),
        ),
        AppButton(
          label: MemberStrings.copyLink,
          icon: Icons.copy,
          style: AppButtonStyle.secondary,
          onPressed: () => _copy(invite),
        ),
      ],
    ),
  );

  Widget _contacts() {
    final contacts = ref.watch(contactsProvider(_tripId)).value;
    if (contacts == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        const SectionHeader(MemberStrings.earlierTrips),
        if (contacts.isEmpty)
          const InfoBanner(MemberStrings.noContacts)
        else
          RowGroup(
            children: [
              for (final person in contacts)
                AppRow(
                  leading: ExcludeSemantics(
                    child: MemberAvatar(name: person.name),
                  ),
                  title: person.name,
                  trailing: AppButton(
                    label: MemberStrings.add,
                    icon: Icons.add,
                    style: AppButtonStyle.text,
                    expand: false,
                    onPressed: () => _add(person.id, person.name),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
