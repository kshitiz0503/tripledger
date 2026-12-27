import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../expenses/logic/expense_providers.dart';
import '../../../expenses/ui/widgets/expense_tile.dart';
import '../../data/models/trip_map.dart';
import '../../map_strings.dart';

/// The chosen place and its expenses.
class PlaceCard extends ConsumerWidget {
  const PlaceCard(this.place, {super.key});

  final MapPlace place;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: [
      AppCard(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.sm,
          children: [
            Text(place.address ?? MapStrings.unnamed, style: AppText.titleLg),
            MoneyText(place.total, style: AppText.titleLg),
          ],
        ),
      ),
      for (final id in place.expenseIds)
        if (ref.watch(expenseDetailProvider(id)).value case final expense?)
          ExpenseTile(expense, showDate: true),
    ],
  );
}
