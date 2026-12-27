import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/trip_map.dart';

abstract interface class MapRepository {
  Future<TripMap> places(String tripId);
}

/// Set in `app/data_source.dart`.
final mapRepositoryProvider = Provider<MapRepository>(
  (ref) => throw UnimplementedError(),
);
