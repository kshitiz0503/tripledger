import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config.dart';
import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/confirm_sheet.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/switch_row.dart';
import '../../../auth/data/models/user.dart';
import '../../../auth/logic/session_controller.dart';
import '../../../notifications/logic/notification_providers.dart';
import '../../../sync/logic/sync_queue.dart';
import '../../../sync/sync_strings.dart';
import '../../logic/profile_providers.dart';
import '../../profile_strings.dart';
import '../widgets/name_sheet.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SubmitState {
  Future<void> _signOut() async {
    final waiting = ref.read(queueCountProvider);
    if (waiting > 0) {
      final confirmed = await showConfirmSheet(
        context,
        title: ProfileStrings.signOutTitle,
        message: ProfileStrings.signOutMessage(waiting),
        confirmLabel: ProfileStrings.signOut,
        destructive: true,
      );
      if (confirmed == null || !mounted) return;
      ref.read(syncQueueProvider.notifier).clear();
    }
    await submit(ref.read(sessionProvider.notifier).logout);
  }

  Future<void> _editName(User user) async {
    final saved = await showAppSheet<bool>(
      context,
      (_) => NameSheet(user.name),
    );
    if (saved != null && mounted) {
      showMessage(context, ProfileStrings.nameSaved);
    }
  }

  @override
  Widget build(BuildContext context) => AppScreen(
    header: const ScreenHeader(title: ProfileStrings.title),
    children: [
      AsyncView(
        value: ref.watch(profileProvider),
        loadingLabel: ProfileStrings.loading,
        errorTitle: ProfileStrings.error,
        onRetry: () => ref.invalidate(profileProvider),
        builder: (user) => [
          _identity(user),
          const SectionHeader(ProfileStrings.proof),
          _settings(user),
          const SectionHeader(ProfileStrings.more),
          _links(),
        ],
      ),
      if (formError() case final error?) InfoBanner.error(error),
      AppButton(
        label: ProfileStrings.signOut,
        icon: Icons.logout,
        style: AppButtonStyle.danger,
        loading: submitting,
        onPressed: _signOut,
      ),
      if (AppConfig.showGallery)
        AppButton(
          label: ProfileStrings.gallery,
          icon: Icons.grid_view_outlined,
          style: AppButtonStyle.text,
          onPressed: () => context.push(AppRoutes.gallery),
        ),
    ],
  );

  Widget _identity(User user) => AppCard(
    child: Row(
      spacing: AppSpace.md,
      children: [
        ExcludeSemantics(
          child: MemberAvatar(
            name: user.name,
            isMe: true,
            size: AppSize.statePanelIcon,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: AppText.titleLg),
              for (final contact in [user.email, user.phone].nonNulls)
                Text(
                  contact,
                  style: AppText.bodySm.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        AppIconButton(
          icon: Icons.edit_outlined,
          label: ProfileStrings.editName,
          onPressed: () => _editName(user),
        ),
      ],
    ),
  );

  Widget _settings(User user) => RowGroup(
    children: [
      SwitchRow(
        title: ProfileStrings.askLocation,
        subtitle: ProfileStrings.askLocationNote,
        value: user.preferences.askLocation,
        onChanged: (value) => submit(
          () => ref.read(profileProvider.notifier).change(askLocation: value),
        ),
      ),
      const AppRow(
        title: ProfileStrings.photoFact,
        subtitle: ProfileStrings.photoFactNote,
      ),
      const AppRow(
        title: ProfileStrings.currency,
        subtitle: ProfileStrings.rupees,
      ),
    ],
  );

  Widget _links() {
    final unread = ref.watch(unreadCountProvider);
    final queued = ref.watch(queueCountProvider);
    return RowGroup(
      children: [
        if (ref.watch(featureFlagsProvider).notifications)
          AppRow.link(
            icon: Icons.notifications_outlined,
            title: ProfileStrings.notifications,
            subtitle: unread == 0 ? null : '$unread new',
            onTap: () => context.push(AppRoutes.notifications),
          ),
        AppRow.link(
          icon: Icons.cloud_sync_outlined,
          title: ProfileStrings.queue,
          subtitle: queued == 0 ? null : SyncStrings.waitingCount(queued),
          onTap: () => context.push(AppRoutes.syncQueue),
        ),
        AppRow.link(
          icon: Icons.admin_panel_settings_outlined,
          title: ProfileStrings.privacy,
          subtitle: ProfileStrings.privacyNote,
          onTap: () => context.push(AppRoutes.privacy),
        ),
        AppRow.link(
          icon: Icons.description_outlined,
          title: ProfileStrings.licences,
          onTap: () => showLicensePage(
            context: context,
            applicationName: AppConfig.appName,
            useRootNavigator: true,
          ),
        ),
      ],
    );
  }
}
