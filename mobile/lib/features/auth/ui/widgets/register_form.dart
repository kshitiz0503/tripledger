import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../logic/auth_validation.dart';
import '../../logic/session_controller.dart';
import '../../auth_strings.dart';

class RegisterForm extends ConsumerStatefulWidget {
  const RegisterForm({super.key});

  @override
  ConsumerState<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends ConsumerState<RegisterForm> with SubmitState {
  final _name = TextEditingController();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  String? _nameError;
  String? _identifierError;
  String? _passwordError;

  @override
  void dispose() {
    _name.dispose();
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _nameError = AuthValidation.name(_name.text);
      _identifierError = AuthValidation.identifier(_identifier.text);
      _passwordError = AuthValidation.newPassword(_password.text);
    });
    if ([_nameError, _identifierError, _passwordError].nonNulls.isNotEmpty) {
      return;
    }
    FocusScope.of(context).unfocus();
    final identifier = AuthValidation.normalIdentifier(_identifier.text);
    final isEmail = AuthValidation.isEmail(identifier);
    await submit(
      () => ref
          .read(sessionProvider.notifier)
          .register(
            name: _name.text.trim(),
            password: _password.text,
            email: isEmail ? identifier : null,
            phone: isEmail ? null : identifier,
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
          label: AuthStrings.fullName,
          hint: AuthStrings.fullNameHint,
          controller: _name,
          errorText: _nameError ?? fieldError('name'),
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
        ),
        AppTextField(
          label: AuthStrings.identifier,
          hint: AuthStrings.identifierHint,
          controller: _identifier,
          errorText: _identifierError ?? fieldError('email'),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newUsername],
        ),
        AppTextField(
          label: AuthStrings.password,
          hint: AuthStrings.passwordHint,
          controller: _password,
          errorText: _passwordError ?? fieldError('password'),
          isPassword: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          onSubmitted: (_) => _send(),
        ),
        if (formError({'name', 'email', 'password'}) case final error?)
          InfoBanner.error(error),
        AppButton(
          label: AuthStrings.createButton,
          loading: submitting,
          onPressed: _send,
        ),
      ],
    ),
  );
}
