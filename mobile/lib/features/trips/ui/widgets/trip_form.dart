import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/date_field.dart';
import '../../data/models/trip.dart';
import '../../trip_strings.dart';

/// What the user typed about a trip, and what is wrong with it.
class TripFormData {
  TripFormData([TripDetail? trip])
    : name = TextEditingController(text: trip?.name),
      destination = TextEditingController(text: trip?.destination),
      start = trip?.startDate,
      end = trip?.endDate,
      requireConfirmation = trip?.requirePayerConfirmation ?? true;

  final TextEditingController name;
  final TextEditingController destination;
  DateTime? start;
  DateTime? end;
  bool requireConfirmation;
  Map<String, String> errors = {};

  void dispose() {
    name.dispose();
    destination.dispose();
  }

  bool validate() {
    errors = {
      if (name.text.trim().isEmpty) 'name': TripStrings.nameMissing,
      if (destination.text.trim().isEmpty)
        'destination': TripStrings.destinationMissing,
      if (start == null) 'startDate': TripStrings.startMissing,
      if (end == null)
        'endDate': TripStrings.endMissing
      else if (start != null && end!.isBefore(start!))
        'endDate': TripStrings.endBeforeStart,
    };
    return errors.isEmpty;
  }

  TripInput toInput({String? currency}) => TripInput(
    name: name.text.trim(),
    destination: destination.text.trim(),
    startDate: start!,
    endDate: end!,
    requirePayerConfirmation: requireConfirmation,
    currency: currency,
  );
}

class TripFormFields extends StatelessWidget {
  const TripFormFields({
    required this.data,
    required this.onChanged,
    super.key,
  });

  final TripFormData data;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final start = DateField(
      label: TripStrings.startDate,
      value: data.start,
      errorText: data.errors['startDate'],
      onChanged: (date) {
        data.start = date;
        onChanged();
      },
    );
    final end = DateField(
      label: TripStrings.endDate,
      value: data.end,
      errorText: data.errors['endDate'],
      onChanged: (date) {
        data.end = date;
        onChanged();
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        AppTextField(
          label: TripStrings.tripName,
          hint: TripStrings.tripNameHint,
          controller: data.name,
          errorText: data.errors['name'],
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: TripStrings.destination,
          hint: TripStrings.destinationHint,
          controller: data.destination,
          errorText: data.errors['destination'],
        ),
        if (context.isLargeText) ...[
          start,
          end,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.md,
            children: [
              Expanded(child: start),
              Expanded(child: end),
            ],
          ),
        const CurrencyFact(),
      ],
    );
  }
}

/// The trip currency, which is always rupees for now.
class CurrencyFact extends StatelessWidget {
  const CurrencyFact({super.key});

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpace.sm,
      children: [
        const Text(TripStrings.currency, style: AppText.labelMd),
        Text(
          TripStrings.rupees,
          style: AppText.bodyMd.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
