import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../data/map_repository.dart';
import '../data/models/trip_map.dart';

final tripMapProvider = FutureProvider.autoDispose.family<TripMap, String>((
  ref,
  tripId,
) {
  ref.watch(dataVersionProvider);
  return ref.watch(mapRepositoryProvider).places(tripId);
});

/// Tests turn this off, because they have no network.
final mapTilesProvider = Provider<bool>((ref) => true);
