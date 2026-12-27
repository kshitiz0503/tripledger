import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_mapigrade/flutter_mapigrade.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/config.dart';
import '../../../../core/money/money_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../data/models/trip_map.dart';
import '../../logic/map_providers.dart';
import '../../map_strings.dart';

/// The map, with the total of each place on a pin.
class PlacesMap extends ConsumerWidget {
  const PlacesMap({
    required this.places,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<MapPlace> places;
  final int? selected;
  final ValueChanged<int> onSelected;

  static const _height = 420.0;
  static const _pinWidth = 120.0;

  /// Keeps whole pins inside the map.
  static const _padding = EdgeInsets.all(AppSpace.section * 2);
  static const _maxZoom = 15.0;

  /// A smaller map on short screens leaves room to scroll past it.
  double _mapHeight(BuildContext context) =>
      min(_height, MediaQuery.sizeOf(context).height * 0.5);

  /// Tile providers ask for a value that identifies the application.
  static const _userAgent = '${AppConfig.appName}/1.0 (${AppConfig.appId})';

  /// OpenFreeMap serves vector tiles, which `MapigradeLayer` draws through
  /// MapLibre. That layer is unsupported below Android API 29 and on desktop
  /// Linux and Windows, so those fall back to the raster tiles in
  /// `AppConfig.mapTiles`.
  ///
  /// Markers belong inside `MapigradeLayer.children`; a marker layer placed
  /// after it drifts from the map while the camera moves.
  List<Widget> _layers({required bool tiles, required Widget markers}) {
    if (!tiles) return [markers];

    if (MapigradeLayer.isSupported) {
      return [
        MapigradeLayer(
          style: StyleSource.url(AppConfig.mapStyle),
          defaultUserAgent: _userAgent,
          children: [markers],
        ),
      ];
    }

    return [
      TileLayer(
        urlTemplate: AppConfig.mapTiles,
        userAgentPackageName: AppConfig.appId,
      ),
      markers,
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final points = [for (final p in places) LatLng(p.latitude, p.longitude)];
    final tiles = ref.watch(mapTilesProvider);
    // Each provider's licence names its own credit.
    final credit = tiles && MapigradeLayer.isSupported
        ? MapStrings.openFreeMapCredit
        : MapStrings.credit;
    final map = ClipRRect(
      borderRadius: AppRadius.card,
      child: SizedBox(
        height: _mapHeight(context),
        child: FlutterMap(
          options: MapOptions(
            backgroundColor: c.surfaceContainer,
            initialCameraFit: CameraFit.coordinates(
              coordinates: points,
              padding: _padding,
              maxZoom: _maxZoom,
            ),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: _layers(
            tiles: tiles,
            markers: MarkerLayer(
              markers: [
                for (final (i, point) in points.indexed)
                  Marker(
                    point: point,
                    width: _pinWidth,
                    height: AppSize.touch,
                    child: _Pin(
                      place: places[i],
                      selected: i == selected,
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpace.xs,
      children: [
        Semantics(container: true, label: MapStrings.mapLabel, child: map),
        Text(credit, style: AppText.bodySm),
      ],
    );
  }
}

class _Pin extends StatelessWidget {
  const _Pin({
    required this.place,
    required this.selected,
    required this.onTap,
  });

  final MapPlace place;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final amount = formatPaise(place.total);
    return Semantics(
      button: true,
      selected: selected,
      label: '${place.address ?? MapStrings.unnamed}, $amount',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.sm,
              vertical: AppSpace.xs,
            ),
            decoration: BoxDecoration(
              color: selected ? c.secondary : c.action,
              borderRadius: AppRadius.full,
              border: Border.all(color: AppColors.onStatus, width: 2),
            ),
            child: Text(
              amount,
              // Pins have a fixed size. The list shows the same at any size.
              textScaler: TextScaler.noScaling,
              style: AppText.labelMd.copyWith(
                color: selected ? c.surface : c.onAction,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
