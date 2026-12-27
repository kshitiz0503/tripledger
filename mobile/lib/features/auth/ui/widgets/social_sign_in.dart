import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../auth_strings.dart';

/// Switched off: the API has no Apple or Google sign-in.
class SocialSignIn extends StatelessWidget {
  const SocialSignIn({super.key});

  @override
  Widget build(BuildContext context) {
    void notConnected() => showMessage(context, AuthStrings.notConnected);
    return Column(
      spacing: AppSpace.lg,
      children: [
        Row(
          spacing: AppSpace.md,
          children: [
            const Expanded(child: Divider()),
            Text(
              AuthStrings.orContinueWith,
              style: AppText.bodySm.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        Row(
          spacing: AppSpace.md,
          children: [
            Expanded(
              child: AppButton(
                label: AuthStrings.apple,
                icon: Icons.person_outline,
                style: AppButtonStyle.secondary,
                onPressed: notConnected,
              ),
            ),
            Expanded(
              child: AppButton(
                label: AuthStrings.google,
                icon: Icons.verified_user_outlined,
                style: AppButtonStyle.secondary,
                onPressed: notConnected,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
