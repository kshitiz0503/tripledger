import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../auth/auth_strings.dart';
import '../../../trips/trip_strings.dart';
import '../../../trips/ui/widgets/cover_image.dart';
import '../../data/models/invite.dart';
import '../../logic/member_providers.dart';
import '../../member_strings.dart';

/// Opened from an invite link. Works before signing in.
class InvitationScreen extends ConsumerStatefulWidget {
  const InvitationScreen({required this.code, super.key});

  final String code;

  @override
  ConsumerState<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends ConsumerState<InvitationScreen>
    with SubmitState {
  Future<void> _accept() async {
    if (ref.read(sessionProvider) == null) {
      context.go(
        Uri(
          path: AppRoutes.login,
          queryParameters: {'next': AppRoutes.join(widget.code)},
        ).toString(),
      );
      return;
    }
    final router = GoRouter.of(context);
    await submit(() async {
      final trip = await ref.read(memberActionsProvider).join(widget.code);
      router.go(AppRoutes.trip(trip.id));
    });
  }

  void _home() => context.go(AppRoutes.home);

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(invitePreviewProvider(widget.code));
    return AppScreen(
      header: ScreenHeader(
        title: MemberStrings.invitation,
        leading: HeaderBackButton(isClose: true, onPressed: _home),
      ),
      children: [
        // An invite that cannot be used is an answer, not a loading problem.
        switch (preview.error) {
          AppException(code: ErrorCode.inviteExpired) => _expired(),
          AppException(code: ErrorCode.notFound) => _invalid(),
          _ when failure?.code == ErrorCode.conflict => _joined(),
          _ => AsyncView(
            value: preview,
            loadingLabel: MemberStrings.invitationLoading,
            errorTitle: MemberStrings.invitationError,
            onRetry: () => ref.invalidate(invitePreviewProvider(widget.code)),
            builder: (preview) => [_valid(preview)],
          ),
        },
      ],
    );
  }

  Widget _valid(InvitePreview preview) {
    final c = context.colors;
    final signedIn = ref.watch(sessionProvider) != null;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          ClipRRect(
            borderRadius: AppRadius.control,
            child: CoverImage(
              destination: preview.destination,
              name: preview.tripName,
              cover: preview.cover,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge(
              StatusKind.recorded,
              text: MemberStrings.invitedBy(preview.invitedBy),
            ),
          ),
          Text(preview.tripName, style: AppText.headlineLg),
          Text(
            '${preview.destination}\n'
            '${AppDates.range(preview.startDate, preview.endDate)} · '
            '${TripStrings.friends(preview.memberCount)}',
            style: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
          ),
          const InfoBanner(
            MemberStrings.proofRequired,
            icon: Icons.photo_camera_outlined,
          ),
          if (formError() case final error?) InfoBanner.error(error),
          AppButton(
            label: signedIn ? MemberStrings.accept : MemberStrings.signInToJoin,
            loading: submitting,
            onPressed: _accept,
          ),
          if (ref.watch(featureFlagsProvider).declineInvite)
            AppButton(
              label: MemberStrings.decline,
              style: AppButtonStyle.secondary,
              onPressed: _home,
            ),
        ],
      ),
    );
  }

  AppButton get _homeButton => AppButton(
    label: MemberStrings.returnHome,
    style: AppButtonStyle.secondary,
    onPressed: _home,
  );

  Widget _expired() => StatePanel(
    icon: Icons.schedule,
    tone: PanelTone.warning,
    title: MemberStrings.expiredTitle,
    message: MemberStrings.expiredMessage,
    actions: [
      if (ref.watch(featureFlagsProvider).declineInvite)
        AppButton(
          label: MemberStrings.requestNew,
          onPressed: () => showMessage(context, AuthStrings.notConnected),
        ),
      _homeButton,
    ],
  );

  Widget _invalid() => StatePanel(
    icon: Icons.link_off,
    tone: PanelTone.danger,
    title: MemberStrings.invalidTitle,
    message: MemberStrings.invalidMessage,
    actions: [_homeButton],
  );

  Widget _joined() => StatePanel(
    icon: Icons.how_to_reg_outlined,
    tone: PanelTone.success,
    title: MemberStrings.joinedTitle,
    message: MemberStrings.joinedMessage,
    actions: [_homeButton],
  );
}
