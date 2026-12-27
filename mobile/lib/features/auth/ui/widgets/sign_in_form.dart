import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/config/feature_flags.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../logic/auth_validation.dart';
import '../../logic/session_controller.dart';
import '../../auth_strings.dart';

class SignInForm extends ConsumerStatefulWidget {
  const SignInForm({
    required this.identifier,
    required this.onUseCode,
    super.key,
  });

  /// Kept by the screen, so changing the way to sign in does not clear it.
  final TextEditingController identifier;
  final VoidCallback onUseCode;

  @override
  ConsumerState<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends ConsumerState<SignInForm> with SubmitState {
  final _password = TextEditingController();
  String? _identifierError;
  String? _passwordError;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _identifierError = AuthValidation.identifier(widget.identifier.text);
      _passwordError = AuthValidation.currentPassword(_password.text);
    });
    if (_identifierError != null || _passwordError != null) return;
    FocusScope.of(context).unfocus();
    // The router leaves this screen when the session starts.
    await submit(
      () => ref
          .read(sessionProvider.notifier)
          .login(
            identifier: AuthValidation.normalIdentifier(widget.identifier.text),
            password: _password.text,
          ),
    );
  }

  @override
  Widget build(BuildContext context) => AutofillGroup(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        AppTextField(
          label: AuthStrings.identifier,
          hint: AuthStrings.identifierHint,
          icon: Icons.mail_outline,
          controller: widget.identifier,
          errorText: _identifierError,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username],
        ),
        AppTextField(
          label: AuthStrings.password,
          icon: Icons.lock_outline,
          controller: _password,
          errorText: _passwordError,
          isPassword: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _send(),
        ),
        if (ref.watch(featureFlagsProvider).passwordReset)
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              label: AuthStrings.forgotPassword,
              style: AppButtonStyle.text,
              expand: false,
              onPressed: () => context.push(AppRoutes.forgotPassword),
            ),
          ),
        if (formError() case final error?) InfoBanner.error(error),
        AppButton(
          label: AuthStrings.signInButton,
          loading: submitting,
          onPressed: _send,
        ),
        AppButton(
          label: AuthStrings.useCode,
          icon: Icons.mark_email_unread_outlined,
          style: AppButtonStyle.secondary,
          onPressed: submitting ? null : widget.onUseCode,
        ),
      ],
    ),
  );
}
