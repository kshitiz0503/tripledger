abstract final class MapStrings {
  static const title = 'Expense map';
  static const loading = 'Loading the map';
  static const error = 'Could not load the map';
  static const emptyTitle = 'No places yet';
  static const emptyMessage =
      'Expenses saved with a GPS location appear on this map.';
  static String subtitle(int count) => count == 1 ? '1 place' : '$count places';
  static const map = 'Map';
  static const mapLabel =
      'Map of expenses. The list tab shows the same places.';
  static const list = 'List';
  static const chooseMode = 'Choose a place on the map.';
  static const unnamed = 'GPS position';
  static String withoutGps(int count) => count == 1
      ? '1 expense has no GPS location, so it is not shown.'
      : '$count expenses have no GPS location, so they are not shown.';
  static String expenses(int count) =>
      count == 1 ? '1 expense' : '$count expenses';

  /// Shown while the map draws raster tiles from an OpenStreetMap server.
  static const credit = '© OpenStreetMap contributors';

  /// Required credit once the map draws OpenFreeMap vector tiles. The
  /// OpenMapTiles and OpenStreetMap parts are required by their licences.
  static const openFreeMapCredit =
      'OpenFreeMap © OpenMapTiles Data from OpenStreetMap';
  static const view = 'View on map';
}
