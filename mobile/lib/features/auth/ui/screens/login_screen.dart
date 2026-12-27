import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/segmented_tabs.dart';
import '../../auth_strings.dart';
import '../widgets/auth_page.dart';
import '../widgets/code_sign_in_form.dart';
import '../widgets/register_form.dart';
import '../widgets/sign_in_form.dart';
import '../widgets/social_sign_in.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    this.startWithRegister = false,
    this.startWithCode = false,
    this.codeSentTo,
    super.key,
  });

  final bool startWithRegister;
  final bool startWithCode;

  /// Starts at the second step of signing in with a code. For the gallery.
  final String? codeSentTo;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late bool _register = widget.startWithRegister;
  late bool _withCode = widget.startWithCode || widget.codeSentTo != null;
  late final _identifier = TextEditingController(text: widget.codeSentTo);

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    isBrand: true,
    icon: Icons.receipt_long,
    title: 'TripLedger',
    message: AuthStrings.tagline,
    footer: AuthStrings.permissionsNote,
    children: [
      SegmentedTabs(
        options: const {
          false: AuthStrings.signIn,
          true: AuthStrings.createAccount,
        },
        selected: _register,
        onChanged: (value) => setState(() => _register = value),
      ),
      AppCard(
        child: Column(
          spacing: AppSpace.lg,
          children: [
            if (_register)
              const RegisterForm()
            else if (_withCode)
              CodeSignInForm(
                identifier: _identifier,
                sentTo: widget.codeSentTo,
                onUsePassword: () => setState(() => _withCode = false),
              )
            else
              SignInForm(
                identifier: _identifier,
                onUseCode: () => setState(() => _withCode = true),
              ),
            if (ref.watch(featureFlagsProvider).socialSignIn)
              const SocialSignIn(),
          ],
        ),
      ),
    ],
  );
}
