import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/segmented_tabs.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../data/models/trip_map.dart';
import '../../logic/map_providers.dart';
import '../../map_strings.dart';
import '../widgets/place_card.dart';
import '../widgets/places_map.dart';

/// Where the money was spent, as a map or as a list.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({required this.tripId, this.expenseId, super.key});

  final String tripId;

  /// Starts with the place of this expense chosen.
  final String? expenseId;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  bool _showList = false;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final map = ref.watch(tripMapProvider(widget.tripId));
    final trip = ref.watch(tripDetailProvider(widget.tripId)).value;
    return AppScreen(
      header: ScreenHeader(
        title: MapStrings.title,
        subtitle: trip?.name,
        leading: const HeaderBackButton(),
      ),
      children: [
        AsyncView(
          value: map,
          loadingLabel: MapStrings.loading,
          errorTitle: MapStrings.error,
          onRetry: () => ref.invalidate(tripMapProvider(widget.tripId)),
          builder: _content,
        ),
      ],
    );
  }

  List<Widget> _content(TripMap map) {
    final places = map.places;
    final start = places.indexWhere(
      (p) => p.expenseIds.contains(widget.expenseId),
    );
    final selected = _selected ?? (start < 0 ? null : start);
    return [
      if (places.isEmpty)
        const EmptyState(
          icon: Icons.map_outlined,
          title: MapStrings.emptyTitle,
          message: MapStrings.emptyMessage,
        )
      else ...[
        SegmentedTabs(
          options: const {false: MapStrings.map, true: MapStrings.list},
          selected: _showList,
          onChanged: (value) => setState(() => _showList = value),
        ),
        if (_showList)
          _list(places)
        else ...[
          PlacesMap(
            places: places,
            selected: selected,
            onSelected: (i) => setState(() => _selected = i),
          ),
          if (selected == null || selected >= places.length)
            const InfoBanner(MapStrings.chooseMode, icon: Icons.touch_app)
          else
            PlaceCard(places[selected]),
        ],
      ],
      if (map.withoutGpsCount > 0)
        InfoBanner(
          MapStrings.withoutGps(map.withoutGpsCount),
          icon: Icons.location_off_outlined,
        ),
    ];
  }

  Widget _list(List<MapPlace> places) => RowGroup(
    children: [
      for (final (i, place) in places.indexed)
        AppRow(
          leading: const RowIcon(Icons.location_on_outlined),
          title: place.address ?? MapStrings.unnamed,
          subtitle: MapStrings.expenses(place.expenseIds.length),
          subtitleWidget: context.isLargeText ? MoneyText(place.total) : null,
          trailing: context.isLargeText ? null : Text(formatPaise(place.total)),
          onTap: () => setState(() {
            _selected = i;
            _showList = false;
          }),
        ),
    ],
  );
}
