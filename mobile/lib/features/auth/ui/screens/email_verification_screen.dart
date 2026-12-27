import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../auth_strings.dart';
import '../../logic/auth_validation.dart';
import '../widgets/auth_page.dart';
import '../widgets/code_field.dart';

/// Switched off: the API has no email verification. See docs/API_GAPS.md.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({required this.email, super.key});

  final String email;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _code = TextEditingController();
  String? _error;
  bool _verified = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _verify() => setState(() {
    _error = AuthValidation.code(_code.text);
    _verified = _error == null;
  });

  @override
  Widget build(BuildContext context) => AuthPage(
    icon: Icons.mark_email_unread_outlined,
    title: AuthStrings.verifyTitle,
    message: AuthStrings.verifyMessage(widget.email),
    children: [
      if (_verified)
        StatePanel(
          icon: Icons.verified_outlined,
          title: AuthStrings.verifiedTitle,
          message: AuthStrings.verifiedMessage,
          tone: PanelTone.success,
          actions: [
            AppButton(
              label: AuthStrings.continueToApp,
              onPressed: () => context.go(AppRoutes.home),
            ),
          ],
        )
      else
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.lg,
            children: [
              CodeField(
                label: AuthStrings.signInCode,
                controller: _code,
                errorText: _error,
              ),
              AppButton(label: AuthStrings.verifyButton, onPressed: _verify),
              Row(
                children: [
                  const Expanded(
                    child: Text(AuthStrings.noCode, style: AppText.bodySm),
                  ),
                  AppButton(
                    label: AuthStrings.resend,
                    style: AppButtonStyle.text,
                    expand: false,
                    onPressed: () =>
                        showMessage(context, AuthStrings.notConnected),
                  ),
                ],
              ),
            ],
          ),
        ),
    ],
  );
}
