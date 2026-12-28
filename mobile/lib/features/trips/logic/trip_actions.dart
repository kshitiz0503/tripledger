import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../../../core/errors/app_exception.dart';
import '../../expenses/data/expense_repository.dart';
import '../../expenses/data/models/attachment.dart';
import '../../members/data/member_repository.dart';
import '../data/models/trip.dart';
import '../data/trip_repository.dart';
import 'trip_providers.dart';

/// Everything that changes a trip.
class TripActions {
  TripActions(this._ref);

  final Ref _ref;

  TripRepository get _trips => _ref.read(tripRepositoryProvider);
  void _changed() => _ref.read(dataVersionProvider.notifier).changed();

  /// Creates the trip, then adds its photo and the chosen people.
  ///
  /// Once the trip exists this does not fail, or a second try would create it
  /// twice. What could not be added is returned in `problem` instead.
  Future<({String tripId, String? problem})> create(
    TripInput input, {
    LocalPhoto? cover,
    Set<String> people = const {},
  }) async {
    final trip = await _trips.create(input);
    final problems = <String>{};
    Future<void> attempt(Future<void> Function() step) async {
      try {
        await step();
      } on Exception catch (error) {
        problems.add(AppException.messageOf(error));
      }
    }

    if (cover != null) await attempt(() => _uploadCover(trip.id, cover));
    for (final userId in people) {
      await attempt(
        () => _ref.read(memberRepositoryProvider).add(trip.id, userId),
      );
    }
    _ref.read(currentTripProvider.notifier).open(trip.id);
    _changed();
    return (
      tripId: trip.id,
      problem: problems.isEmpty ? null : problems.join(' '),
    );
  }

  Future<void> _uploadCover(String tripId, LocalPhoto photo) async {
    final uploaded = await _ref
        .read(expenseRepositoryProvider)
        .uploadPhoto(tripId, photo);
    await _trips.setCover(tripId, uploaded.id);
  }

  Future<void> changeCover(String tripId, LocalPhoto photo) async {
    await _uploadCover(tripId, photo);
    _changed();
  }

  Future<void> removeCover(String tripId) async {
    await _trips.setCover(tripId, null);
    _changed();
  }

  Future<void> update(String tripId, TripInput input) async {
    await _trips.update(tripId, input);
    _changed();
  }

  Future<void> setMuted(String tripId, {required bool muted}) async {
    await _trips.setMuted(tripId, muted: muted);
    _changed();
  }

  Future<void> archive(String tripId) async {
    await _trips.archive(tripId);
    _ref.read(currentTripProvider.notifier).clear();
    _changed();
  }
}

final tripActionsProvider = Provider<TripActions>(TripActions.new);
