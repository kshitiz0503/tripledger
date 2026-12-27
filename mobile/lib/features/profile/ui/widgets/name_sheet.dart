import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../logic/profile_providers.dart';
import '../../profile_strings.dart';

/// Changes my name. Closes with true once saved.
class NameSheet extends ConsumerStatefulWidget {
  const NameSheet(this.name, {super.key});

  final String name;

  @override
  ConsumerState<NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends ConsumerState<NameSheet> with SubmitState {
  late final _name = TextEditingController(text: widget.name);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    setState(() => _error = name.isEmpty ? ProfileStrings.nameMissing : null);
    if (_error != null) return;
    final saved = await submit(
      () => ref.read(profileProvider.notifier).change(name: name),
    );
    if (saved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: ProfileStrings.editName,
    children: [
      AppTextField(
        label: ProfileStrings.name,
        controller: _name,
        errorText: _error ?? fieldError('name'),
        onSubmitted: (_) => _save(),
      ),
      if (formError({'name'}) case final error?) InfoBanner.error(error),
      AppButton(
        label: ProfileStrings.saveName,
        loading: submitting,
        onPressed: _save,
      ),
    ],
  );
}
