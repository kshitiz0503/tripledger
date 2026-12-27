import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Value and label, in order.
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpace.xs),
      decoration: BoxDecoration(
        color: c.surfaceLow,
        borderRadius: AppRadius.control,
        border: Border.all(color: c.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: context.isLargeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final option in options.entries) _tab(c, option)],
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final option in options.entries)
                    Expanded(child: _tab(c, option)),
                ],
              ),
            ),
    );
  }

  Widget _tab(AppColors c, MapEntry<T, String> option) {
    final on = option.key == selected;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? c.card : Colors.transparent,
        borderRadius: AppRadius.thumbnail,
        child: InkWell(
          borderRadius: AppRadius.thumbnail,
          onTap: () => onChanged(option.key),
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSize.touch),
            padding: const EdgeInsets.all(AppSpace.xs),
            alignment: Alignment.center,
            child: Text(
              option.value,
              textAlign: TextAlign.center,
              style: AppText.labelLg.copyWith(
                color: on ? c.primary : c.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
