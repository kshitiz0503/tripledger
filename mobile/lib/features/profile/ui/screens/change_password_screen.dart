import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../auth/auth_strings.dart';
import '../../../auth/logic/auth_validation.dart';
import '../../logic/profile_providers.dart';
import '../../profile_strings.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen>
    with SubmitState {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();
  String? _currentError;
  String? _newError;
  String? _repeatError;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _currentError = AuthValidation.currentPassword(_current.text);
      _newError = AuthValidation.newPassword(_new.text);
      _repeatError = AuthValidation.repeatPassword(_repeat.text, _new.text);
    });
    if ([_currentError, _newError, _repeatError].nonNulls.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final saved = await submit(
      () => ref
          .read(profileProvider.notifier)
          .changePassword(
            currentPassword: _current.text,
            newPassword: _new.text,
          ),
    );
    if (!saved) return;
    router.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text(ProfileStrings.passwordSaved)),
    );
  }

  @override
  Widget build(BuildContext context) => AppScreen(
    header: const ScreenHeader(
      title: ProfileStrings.passwordTitle,
      leading: HeaderBackButton(),
    ),
    children: [
      const InfoBanner(ProfileStrings.passwordNote),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            AppTextField(
              label: ProfileStrings.currentPassword,
              controller: _current,
              isPassword: true,
              errorText: _currentError ?? fieldError('currentPassword'),
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.next,
            ),
            AppTextField(
              label: ProfileStrings.newPassword,
              hint: AuthStrings.passwordHint,
              controller: _new,
              isPassword: true,
              errorText: _newError ?? fieldError('newPassword'),
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
            ),
            AppTextField(
              label: ProfileStrings.repeatPassword,
              controller: _repeat,
              isPassword: true,
              errorText: _repeatError,
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      PinnedFooter(
        children: [
          if (formError({'currentPassword', 'newPassword'}) case final error?)
            InfoBanner.error(error),
          AppButton(
            label: ProfileStrings.savePassword,
            loading: submitting,
            onPressed: _save,
          ),
        ],
      ),
    ],
  );
}
