import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_source.dart';
import '../../app/routes.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/choice_chips.dart';
import '../../shared/widgets/info_banner.dart';
import '../../shared/widgets/screen_header.dart';
import '../fake_store.dart';
import '../seed.dart';

/// Controls the sample data behind the running app. Debug builds only.
class SampleDataPage extends StatefulWidget {
  const SampleDataPage({super.key});

  @override
  State<SampleDataPage> createState() => _SampleDataPageState();
}

class _SampleDataPageState extends State<SampleDataPage> {
  static const _modes = {
    FakeMode.normal: 'Works normally',
    FakeMode.offline: 'Offline',
    FakeMode.failing: 'Server errors',
    FakeMode.hanging: 'Never answers',
  };

  @override
  Widget build(BuildContext context) {
    final token = appFakeStore.resetToken;
    return AppScreen(
      header: const ScreenHeader(
        title: 'Sample data',
        leading: HeaderBackButton(),
      ),
      children: [
        ChoiceChips(
          label: 'How the pretend server behaves in the app',
          options: _modes,
          selected: appFakeStore.mode,
          onChanged: (mode) => setState(() => appFakeStore.mode = mode!),
        ),
        const InfoBanner(
          'kshitiz, sagar, rahul, aman or mohit @example.com\n'
          'Password: ${Seed.password}\n'
          'Emailed sign-in code: ${FakeLoginCode.digits}',
          title: 'Sample accounts',
          icon: Icons.person_outline,
        ),
        if (token == null)
          const InfoBanner(
            'Ask for a password reset first. Its link then appears here, '
            'because no message is really sent.',
            title: 'Password reset link',
          )
        else
          AppButton(
            label: 'Open the password reset link',
            onPressed: () =>
                context.push('${AppRoutes.resetPassword}?token=$token'),
          ),
      ],
    );
  }
}
