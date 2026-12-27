import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

/// Pick one of a few options. With [allowNone], tapping again clears it.
class ChoiceChips<T extends Object> extends StatelessWidget {
  const ChoiceChips({
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.allowNone = false,
    this.icons = const {},
    this.errorText,
    super.key,
  });

  final String label;
  final Map<T, String> options;
  final Map<T, IconData> icons;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final bool allowNone;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.labelMd),
        Wrap(
          spacing: AppSpace.sm,
          children: [
            for (final MapEntry(key: value, value: text) in options.entries)
              ChoiceChip(
                label: Text(text),
                avatar: icons[value] == null
                    ? null
                    : Icon(
                        icons[value],
                        color: value == selected ? c.onAction : c.onSurface,
                      ),
                selected: value == selected,
                showCheckmark: false,
                labelStyle: AppText.labelMd.copyWith(
                  color: value == selected ? c.onAction : c.onSurface,
                ),
                selectedColor: c.action,
                backgroundColor: c.surfaceLow,
                side: BorderSide(color: c.outlineVariant),
                shape: const StadiumBorder(),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onSelected: (on) {
                  if (on) {
                    onChanged(value);
                  } else if (allowNone) {
                    onChanged(null);
                  }
                },
              ),
          ],
        ),
        if (errorText != null)
          Text(errorText!, style: AppText.bodySm.copyWith(color: c.negative)),
      ],
    );
  }
}
