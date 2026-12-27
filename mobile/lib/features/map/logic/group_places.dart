import '../../expenses/data/models/expense.dart';
import '../data/models/trip_map.dart';

/// Groups expenses by address, or by position (about 100 m) without one.
TripMap groupPlaces(Iterable<Expense> expenses) {
  final groups = <String, List<Expense>>{};
  var withoutGps = 0;
  for (final expense in expenses) {
    final place = expense.location;
    if (!place.hasGps) {
      withoutGps++;
      continue;
    }
    final key =
        place.address ??
        '${place.latitude!.toStringAsFixed(3)},'
            '${place.longitude!.toStringAsFixed(3)}';
    groups.putIfAbsent(key, () => []).add(expense);
  }
  return TripMap(
    withoutGpsCount: withoutGps,
    places: [
      for (final group in groups.values)
        MapPlace(
          address: group.first.location.address,
          latitude: group.first.location.latitude!,
          longitude: group.first.location.longitude!,
          total: group.fold(0, (total, e) => total + e.amount),
          expenseIds: [for (final e in group) e.id],
        ),
    ],
  );
}
