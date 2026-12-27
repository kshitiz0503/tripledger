import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/state_panel.dart';
import '../../logic/auth_validation.dart';
import '../../logic/session_controller.dart';
import '../../auth_strings.dart';
import '../widgets/auth_page.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen>
    with SubmitState {
  final _identifier = TextEditingController();
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _error = AuthValidation.identifier(_identifier.text));
    if (_error != null) return;
    FocusScope.of(context).unfocus();
    final identifier = AuthValidation.normalIdentifier(_identifier.text);
    final sent = await submit(
      () => ref.read(sessionProvider.notifier).forgotPassword(identifier),
    );
    if (sent && mounted) setState(() => _sentTo = identifier);
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    icon: Icons.lock_reset,
    title: AuthStrings.resetTitle,
    message: AuthStrings.resetMessage,
    children: [
      if (_sentTo case final sentTo?)
        StatePanel(
          icon: Icons.mark_email_read_outlined,
          title: AuthStrings.linkSentTitle,
          message: AuthStrings.linkSentMessage(sentTo),
          tone: PanelTone.success,
          actions: [
            AppButton(
              label: AuthStrings.returnToSignIn,
              onPressed: () => context.go(AppRoutes.login),
            ),
          ],
        )
      else
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              AppTextField(
                label: AuthStrings.identifier,
                hint: AuthStrings.identifierHint,
                icon: Icons.mail_outline,
                controller: _identifier,
                errorText: _error,
                keyboardType: TextInputType.emailAddress,
                onSubmitted: (_) => _send(),
              ),
              if (formError() case final error?) InfoBanner.error(error),
              AppButton(
                label: AuthStrings.sendLink,
                loading: submitting,
                onPressed: _send,
              ),
            ],
          ),
        ),
    ],
  );
}
