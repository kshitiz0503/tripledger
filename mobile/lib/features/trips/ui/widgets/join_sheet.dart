import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../members/logic/member_providers.dart';
import '../../trip_strings.dart';

/// Opens an invite from a pasted link or a typed code.
Future<void> showJoinSheet(BuildContext context) async {
  final code = await showAppSheet<String>(context, (_) => const _JoinSheet());
  if (code != null && context.mounted) {
    await context.push(AppRoutes.join(code));
  }
}

class _JoinSheet extends StatefulWidget {
  const _JoinSheet();

  @override
  State<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends State<_JoinSheet> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _open() {
    final code = inviteCodeFrom(_text.text);
    if (code == null) {
      setState(() => _error = TripStrings.inviteCodeInvalid);
    } else {
      Navigator.pop(context, code);
    }
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: TripStrings.joinWithInvite,
    children: [
      AppTextField(
        label: TripStrings.inviteLinkOrCode,
        controller: _text,
        errorText: _error,
        icon: Icons.link,
        onSubmitted: (_) => _open(),
      ),
      AppButton(label: TripStrings.openInvite, onPressed: _open),
    ],
  );
}
