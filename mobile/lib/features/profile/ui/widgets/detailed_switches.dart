import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/switch_row.dart';
import '../../profile_strings.dart';

/// Switched off: the API has one push setting and one location setting.
class DetailedSwitches extends StatefulWidget {
  const DetailedSwitches({super.key});

  @override
  State<DetailedSwitches> createState() => _DetailedSwitchesState();
}

class _DetailedSwitchesState extends State<DetailedSwitches> {
  final _on = {ProfileStrings.disputes, ProfileStrings.sharePins};

  static const _rows = [
    (ProfileStrings.disputes, ProfileStrings.disputesNote),
    (ProfileStrings.repayments, ProfileStrings.repaymentsNote),
    (ProfileStrings.newProof, ProfileStrings.newProofNote),
    (ProfileStrings.sharePins, ProfileStrings.sharePinsNote),
    (ProfileStrings.maskEmail, ProfileStrings.maskEmailNote),
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.lg,
    children: [
      const SectionHeader(ProfileStrings.detailed),
      RowGroup(
        children: [
          for (final (title, note) in _rows)
            SwitchRow(
              title: title,
              subtitle: note,
              value: _on.contains(title),
              onChanged: (on) =>
                  setState(() => on ? _on.add(title) : _on.remove(title)),
            ),
        ],
      ),
    ],
  );
}
