import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../expenses/data/models/expense.dart';
import 'models/trip.dart';

abstract interface class TripRepository {
  Future<TripDetail> create(TripInput input);
  Future<List<TripSummary>> list({TripStatus? status});
  Future<TripDetail> detail(String tripId);
  Future<TripDetail> update(String tripId, TripInput input);

  /// Uses an uploaded photo as the cover, or removes it with null.
  Future<void> setCover(String tripId, String? attachmentId);
  Future<void> archive(String tripId);

  /// For me only.
  Future<void> setMuted(String tripId, {required bool muted});

  /// Recent expenses across all my trips.
  Future<List<Expense>> activity();
}

/// Set in `app/data_source.dart`.
final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => throw UnimplementedError(),
);
