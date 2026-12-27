import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/data/clock.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../auth_strings.dart';
import '../../logic/auth_validation.dart';
import '../../logic/session_controller.dart';
import 'code_field.dart';

/// Signs in with a one-time code from an email instead of the password.
class CodeSignInForm extends ConsumerStatefulWidget {
  const CodeSignInForm({
    required this.identifier,
    required this.onUsePassword,
    this.sentTo,
    super.key,
  });

  /// Kept by the screen, so changing the way to sign in does not clear it.
  final TextEditingController identifier;
  final VoidCallback onUsePassword;

  /// Where a code was already sent, to start at the second step.
  final String? sentTo;

  @override
  ConsumerState<CodeSignInForm> createState() => _CodeSignInFormState();
}

class _CodeSignInFormState extends ConsumerState<CodeSignInForm>
    with SubmitState {
  final _code = TextEditingController();
  String? _identifierError;
  String? _codeError;

  /// Where the last code went, and when. The wait is worked out from the clock,
  /// because timers stop while the user is reading the email in another app.
  String? _lastSentTo;
  DateTime? _lastSentAt;
  bool _enteringCode = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.sentTo case final sentTo?) _codeSent(sentTo);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  int get _secondsToWait {
    final sentAt = _lastSentAt;
    if (sentAt == null) return 0;
    final waited = ref.read(clockProvider)().difference(sentAt);
    final left = AuthValidation.codeResendWait - waited;
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  Future<void> _requestCode() async {
    final error = AuthValidation.identifier(widget.identifier.text);
    setState(() => _identifierError = error);
    if (error != null) return;
    final identifier = AuthValidation.normalIdentifier(widget.identifier.text);
    // The server would not send another one yet, and the last still works.
    if (identifier == _lastSentTo && _secondsToWait > 0) {
      setState(() => _enteringCode = true);
      return;
    }
    final sent = await submit(
      () => ref.read(sessionProvider.notifier).requestLoginCode(identifier),
    );
    if (sent && mounted) setState(() => _codeSent(identifier));
  }

  void _codeSent(String identifier) {
    _lastSentTo = identifier;
    _lastSentAt = ref.read(clockProvider)();
    _enteringCode = true;
    _codeError = null;
    _code.clear();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsToWait == 0) timer.cancel();
      setState(() {});
    });
  }

  Future<void> _signIn() async {
    setState(() => _codeError = AuthValidation.code(_code.text));
    if (_codeError != null) return;
    FocusScope.of(context).unfocus();
    // The router leaves this screen when the session starts.
    await submit(
      () => ref
          .read(sessionProvider.notifier)
          .loginWithCode(identifier: _lastSentTo!, code: _code.text),
    );
    // The field is full, so a refused code would have to be deleted first.
    if (mounted && failure?.code == ErrorCode.unauthenticated) _code.clear();
  }

  void _changeAccount() => setState(() {
    _enteringCode = false;
    _codeError = null;
    failure = null;
    _code.clear();
  });

  /// The server gives a wrong code and a wrong password the same message.
  String? get _error => failure?.code == ErrorCode.unauthenticated
      ? AuthStrings.codeRefused
      : formError({if (_enteringCode) 'code' else 'identifier'});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.md,
    children: _enteringCode ? _codeStep() : _identifierStep(),
  );

  List<Widget> _identifierStep() => [
    AppTextField(
      label: AuthStrings.identifier,
      hint: AuthStrings.identifierHint,
      icon: Icons.mail_outline,
      controller: widget.identifier,
      errorText: _identifierError ?? fieldError('identifier'),
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.username],
      onSubmitted: (_) => _requestCode(),
    ),
    const Text(AuthStrings.codeMessage, style: AppText.bodySm),
    if (_error case final error?) InfoBanner.error(error),
    AppButton(
      label: AuthStrings.sendCode,
      loading: submitting,
      onPressed: _requestCode,
    ),
    _usePassword(),
  ];

  List<Widget> _codeStep() {
    final wait = _secondsToWait;
    return [
      InfoBanner(
        AuthStrings.codeSentMessage(_lastSentTo!),
        icon: Icons.mark_email_read_outlined,
      ),
      CodeField(
        label: AuthStrings.signInCode,
        controller: _code,
        errorText: _codeError ?? fieldError('code'),
        autofocus: true,
        onSubmitted: _signIn,
      ),
      if (_error case final error?) InfoBanner.error(error),
      AppButton(
        label: AuthStrings.signInButton,
        loading: submitting,
        onPressed: _signIn,
      ),
      AppButton(
        label: wait > 0
            ? AuthStrings.sendNewCodeIn(wait)
            : AuthStrings.sendNewCode,
        style: AppButtonStyle.text,
        onPressed: wait > 0 || submitting ? null : _requestCode,
      ),
      AppButton(
        label: AuthStrings.changeAccount,
        style: AppButtonStyle.text,
        onPressed: submitting ? null : _changeAccount,
      ),
      _usePassword(),
    ];
  }

  Widget _usePassword() => AppButton(
    label: AuthStrings.usePassword,
    icon: Icons.lock_outline,
    style: AppButtonStyle.secondary,
    onPressed: submitting ? null : widget.onUsePassword,
  );
}
