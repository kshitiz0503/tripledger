import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../data/models/expense.dart';
import '../../logic/location_controller.dart';
import '../../expense_strings.dart';

/// Where the expense happened. Explains itself before the phone asks, and
/// never blocks saving.
class LocationCard extends ConsumerWidget {
  const LocationCard({super.key});

  Future<void> _type(BuildContext context, WidgetRef ref) async {
    final place = await showAppSheet<String>(
      context,
      (_) => const _PlaceSheet(),
    );
    if (place == null) return;
    ref.read(locationControllerProvider.notifier).type(place);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationControllerProvider);
    final control = ref.read(locationControllerProvider.notifier);
    final c = context.colors;

    AppButton button(
      String label,
      VoidCallback onPressed, {
      AppButtonStyle style = AppButtonStyle.secondary,
      IconData? icon,
    }) => AppButton(
      label: label,
      icon: icon,
      style: style,
      expand: false,
      onPressed: onPressed,
    );
    final type = button(
      ExpenseStrings.typePlace,
      () => _type(context, ref),
      icon: Icons.edit_location_outlined,
    );
    final skip = button(
      ExpenseStrings.skipLocation,
      control.skip,
      style: AppButtonStyle.text,
    );
    final again = button(
      ExpenseStrings.tryAgain,
      control.retry,
      icon: Icons.my_location,
    );

    final (String text, List<Widget> actions) = switch (state.step) {
      LocationStep.checking => (ExpenseStrings.locationChecking, const []),
      LocationStep.finding => (ExpenseStrings.finding, [skip]),
      LocationStep.explain => (
        ExpenseStrings.locationWhyMessage,
        [
          button(
            ExpenseStrings.useLocation,
            control.allow,
            icon: Icons.my_location,
          ),
          type,
          skip,
        ],
      ),
      LocationStep.refused => (ExpenseStrings.refused, [again, type]),
      LocationStep.blocked => (
        ExpenseStrings.blocked,
        [
          button(ExpenseStrings.openSettings, control.openSettings),
          again,
          type,
        ],
      ),
      LocationStep.off => (ExpenseStrings.off, [again, type]),
      LocationStep.failed => (ExpenseStrings.failed, [again, type]),
      LocationStep.none => (ExpenseStrings.noLocation, [again, type]),
      LocationStep.found => (
        _foundText(state.value),
        [if (state.isLowAccuracy) again, type],
      ),
      LocationStep.typed => (
        state.value.address!,
        [button(ExpenseStrings.changePlace, () => _type(context, ref)), again],
      ),
    };
    final known =
        state.step == LocationStep.found || state.step == LocationStep.typed;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.sm,
        children: [
          Row(
            spacing: AppSpace.sm,
            children: [
              Icon(
                known
                    ? Icons.location_on_outlined
                    : Icons.location_off_outlined,
                size: AppSize.iconMd,
                color: known ? c.positive : c.onSurfaceVariant,
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    state.step == LocationStep.explain
                        ? ExpenseStrings.locationWhy
                        : ExpenseStrings.location,
                    style: AppText.titleMd,
                  ),
                ),
              ),
            ],
          ),
          Text(text, style: AppText.bodyMd),
          if (state.isLowAccuracy)
            Text(
              ExpenseStrings.lowAccuracy,
              style: AppText.labelMd.copyWith(color: c.negative),
            ),
          if (state.attribution != null)
            Text(
              state.attribution!,
              style: AppText.bodySm.copyWith(color: c.onSurfaceVariant),
            ),
          if (actions.isNotEmpty)
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: actions,
            ),
        ],
      ),
    );
  }

  String _foundText(ExpenseLocation place) =>
      '${place.address ?? ExpenseStrings.unnamedPlace} · '
      '${ExpenseStrings.accuracy((place.accuracyM ?? 0).ceil())}';
}

class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet();

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  final _place = TextEditingController();

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  void _done() => Navigator.pop(context, _place.text);

  @override
  Widget build(BuildContext context) => AppSheet(
    title: ExpenseStrings.typePlace,
    children: [
      AppTextField(
        label: ExpenseStrings.placeName,
        hint: ExpenseStrings.placeHint,
        controller: _place,
        onSubmitted: (_) => _done(),
      ),
      AppButton(label: ExpenseStrings.usePlace, onPressed: _done),
    ],
  );
}
