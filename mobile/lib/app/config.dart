import 'package:flutter/foundation.dart';

enum DataSource { fake, api }

abstract final class AppConfig {
  static const appName = 'TripLedger';

  /// Set with `--dart-define=DATA_SOURCE=fake`.
  static const _dataSource = String.fromEnvironment(
    'DATA_SOURCE',
    defaultValue: 'fake',
  );

  /// The server, with `/api/v1`. Set with `--dart-define=API_URL=https://...`.
  static const apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:5000/api/v1',
  );

  static DataSource get dataSource => DataSource.values.byName(_dataSource);

  static const appId = 'com.example.tripledger';

  /// Raster map pictures, for the `TileLayer` the app renders today.
  ///
  /// The default is OpenStreetMap's public server, which their Tile Usage Policy
  /// restricts to light and development use. It must be overridden before
  /// release: `--dart-define=MAP_TILES=https://...`.
  static const mapTiles = String.fromEnvironment(
    'MAP_TILES',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// The chosen production provider, for when the map renders vector tiles.
  ///
  /// OpenFreeMap is the only free tile service that permits commercial use with
  /// no API key and no request cap, and it publishes weekly planet dumps, so the
  /// same map can be self-hosted if the public instance goes away. It has no SLA.
  ///
  /// It serves vector tiles only, so adopting it means replacing `TileLayer`
  /// with a MapLibre-style layer; `mapTiles` above stays as the fallback for
  /// devices where that layer is unsupported. Switching also changes the
  /// required credit to `MapStrings.openFreeMapCredit`.
  static const mapStyle = String.fromEnvironment(
    'MAP_STYLE',
    defaultValue: 'https://tiles.openfreemap.org/styles/liberty',
  );

  /// The gallery is never part of a release build.
  static const showGallery = kDebugMode;
}
