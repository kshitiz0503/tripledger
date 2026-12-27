import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/switch_row.dart';
import '../../logic/profile_providers.dart';
import '../../profile_strings.dart';
import '../widgets/detailed_switches.dart';

class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen>
    with SubmitState {
  @override
  Widget build(BuildContext context) {
    final flags = ref.watch(featureFlagsProvider);
    return AppScreen(
      header: const ScreenHeader(
        title: ProfileStrings.privacyTitle,
        subtitle: ProfileStrings.privacySubtitle,
        leading: HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: ref.watch(profileProvider),
          loadingLabel: ProfileStrings.loading,
          errorTitle: ProfileStrings.error,
          onRetry: () => ref.invalidate(profileProvider),
          builder: (user) => [
            if (flags.notifications) ...[
              const SectionHeader(ProfileStrings.notifications),
              RowGroup(
                children: [
                  SwitchRow(
                    title: ProfileStrings.push,
                    subtitle: ProfileStrings.pushNote,
                    value: user.preferences.pushEnabled,
                    onChanged: (value) => submit(
                      () => ref
                          .read(profileProvider.notifier)
                          .change(pushEnabled: value),
                    ),
                  ),
                ],
              ),
            ],
            if (formError() case final error?) InfoBanner.error(error),
            if (flags.detailedPrivacySwitches) const DetailedSwitches(),
            const SectionHeader(ProfileStrings.data),
            const RowGroup(
              children: [
                AppRow(
                  leading: RowIcon(Icons.person_outline),
                  title: ProfileStrings.dataName,
                  subtitle: ProfileStrings.dataNameNote,
                ),
                AppRow(
                  leading: RowIcon(Icons.location_on_outlined),
                  title: ProfileStrings.dataPlace,
                  subtitle: ProfileStrings.dataPlaceNote,
                ),
                AppRow(
                  leading: RowIcon(Icons.mail_outline),
                  title: ProfileStrings.dataContact,
                  subtitle: ProfileStrings.dataContactNote,
                ),
              ],
            ),
            const SectionHeader(ProfileStrings.security),
            RowGroup(
              children: [
                AppRow.link(
                  icon: Icons.lock_outline,
                  title: ProfileStrings.changePassword,
                  onTap: () => context.push(AppRoutes.changePassword),
                ),
              ],
            ),
            if (flags.deleteAccount) ...[
              const SectionHeader(ProfileStrings.deletion),
              const InfoBanner(ProfileStrings.deletionNote),
              AppButton(
                label: ProfileStrings.deletion,
                style: AppButtonStyle.danger,
                onPressed: () =>
                    showMessage(context, ProfileStrings.notConnected),
              ),
            ],
            const SizedBox(height: AppSpace.sm),
          ],
        ),
      ],
    );
  }
}
