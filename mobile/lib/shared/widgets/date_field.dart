import 'package:material_ui/material_ui.dart';

import '../../core/dates/date_format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.errorText,
    this.placeholder = 'Choose date',
    super.key,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String? errorText;
  final String placeholder;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = value == null ? placeholder : AppDates.day(value!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        ExcludeSemantics(child: Text(label, style: AppText.labelMd)),
        Semantics(
          button: true,
          label: '$label, $text',
          excludeSemantics: true,
          onTap: () => _pick(context),
          child: InkWell(
            borderRadius: AppRadius.control,
            onTap: () => _pick(context),
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: errorText,
                constraints: const BoxConstraints(minHeight: AppSize.touch),
                contentPadding: const EdgeInsets.all(AppSpace.md),
              ),
              child: Row(
                spacing: AppSpace.xs,
                children: [
                  Expanded(
                    child: Text(
                      text,
                      style: AppText.bodyMd.copyWith(
                        color: value == null ? c.onSurfaceVariant : c.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: AppSize.iconSm,
                    color: c.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
