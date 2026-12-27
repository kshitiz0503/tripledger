import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/errors/app_exception.dart';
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

/// Opened from the link in the reset message.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({required this.token, super.key});

  final String token;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen>
    with SubmitState {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  String? _passwordError;
  String? _repeatError;
  bool _done = false;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _passwordError = AuthValidation.newPassword(_password.text);
      _repeatError = AuthValidation.repeatPassword(
        _repeat.text,
        _password.text,
      );
    });
    if (_passwordError != null || _repeatError != null) return;
    FocusScope.of(context).unfocus();
    final saved = await submit(
      () => ref
          .read(sessionProvider.notifier)
          .resetPassword(token: widget.token, newPassword: _password.text),
    );
    if (saved && mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    icon: Icons.lock_reset,
    title: AuthStrings.newPasswordTitle,
    message: AuthStrings.newPasswordMessage,
    children: [
      if (_done)
        StatePanel(
          icon: Icons.check_circle_outline,
          title: AuthStrings.passwordSavedTitle,
          message: AuthStrings.passwordSavedMessage,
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
                label: AuthStrings.newPassword,
                hint: AuthStrings.passwordHint,
                controller: _password,
                errorText: _passwordError ?? fieldError('newPassword'),
                isPassword: true,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
              ),
              AppTextField(
                label: AuthStrings.repeatPassword,
                controller: _repeat,
                errorText: _repeatError,
                isPassword: true,
                onSubmitted: (_) => _send(),
              ),
              if (formError({'newPassword'}) case final error?)
                InfoBanner.error(error),
              if (failure?.code == ErrorCode.unauthenticated)
                AppButton(
                  label: AuthStrings.requestNewLink,
                  style: AppButtonStyle.secondary,
                  onPressed: () => context.go(AppRoutes.forgotPassword),
                ),
              AppButton(
                label: AuthStrings.savePassword,
                loading: submitting,
                onPressed: _send,
              ),
            ],
          ),
        ),
    ],
  );
}
