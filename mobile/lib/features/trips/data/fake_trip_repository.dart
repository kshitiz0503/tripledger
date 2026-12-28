import '../../../core/errors/app_exception.dart';
import '../../../dev/fake_store.dart';
import '../../expenses/data/models/expense.dart';
import '../../members/data/models/member.dart';
import '../../notifications/data/models/app_notification.dart';
import 'models/trip.dart';
import 'trip_repository.dart';

class FakeTripRepository implements TripRepository {
  FakeTripRepository(this._store);

  final FakeStore _store;

  void _check(TripInput input) {
    if (input.name.trim().isEmpty) {
      throw FakeStore.invalid('name', 'Enter a trip name.');
    }
    if (input.destination.trim().isEmpty) {
      throw FakeStore.invalid('destination', 'Enter a destination.');
    }
    if (input.endDate.isBefore(input.startDate)) {
      throw FakeStore.invalid(
        'endDate',
        'The end date must be on or after the start date.',
      );
    }
  }

  @override
  Future<TripDetail> create(TripInput input) => _store.run(() {
    _check(input);
    final id = _store.newId();
    final now = _store.now().toUtc();
    _store.trips[id] = FakeTrip(id: id, input: input, createdAt: now);
    _store.members[id] = [
      Member(
        userId: _store.me,
        name: _store.person(_store.me).name,
        role: MemberRole.admin,
        status: MemberStatus.active,
        joinedAt: now,
      ),
    ];
    return _store.detail(id);
  });

  Iterable<String> get _mine => _store.trips.keys.where(
    (id) => _store.memberOf(id, _store.me)?.isActive ?? false,
  );

  @override
  Future<List<TripSummary>> list({TripStatus? status}) => _store.run(
    () => [
      for (final id in _mine)
        if (status == null || _store.summary(id).status == status)
          _store.summary(id),
    ]..sort((a, b) => b.startDate.compareTo(a.startDate)),
  );

  @override
  Future<TripDetail> detail(String tripId) =>
      _store.run(() => _store.detail(tripId));

  @override
  Future<TripDetail> update(String tripId, TripInput input) => _store.run(() {
    _store.requireAdmin(tripId);
    _check(input);
    final trip = _store.trip(tripId);
    if (input.currency != null &&
        input.currency != trip.input.currency &&
        _store.expensesOf(tripId, withDeleted: true).isNotEmpty) {
      throw const AppException(
        ErrorCode.conflict,
        'The currency cannot change once a trip has expenses.',
      );
    }
    trip.input = TripInput(
      name: input.name,
      destination: input.destination,
      startDate: input.startDate,
      endDate: input.endDate,
      requirePayerConfirmation: input.requirePayerConfirmation,
      currency: input.currency ?? trip.input.currency,
    );
    return _store.detail(tripId);
  });

  @override
  Future<void> setCover(String tripId, String? attachmentId) => _store.run(() {
    _store.requireAdmin(tripId);
    final usable =
        attachmentId == null ||
        (_store.photos[attachmentId]?.tripId == tripId &&
            !_store.expenses.values.any(
              (e) => e.attachments.any((a) => a.id == attachmentId),
            ));
    if (!usable) {
      throw FakeStore.invalid(
        'coverAttachmentId',
        'Choose another photo for the cover.',
      );
    }
    _store.trip(tripId).coverId = attachmentId;
  });

  @override
  Future<void> archive(String tripId) => _store.run(() {
    _store
      ..requireAdmin(tripId)
      ..trip(tripId).archivedAt = _store.now()
      ..notify(
        _store.activeIds(tripId),
        NotificationType.tripArchived,
        tripId: tripId,
      );
  });

  @override
  Future<void> setMuted(String tripId, {required bool muted}) => _store.run(() {
    _store.access(tripId);
    final mine = _store.muted.putIfAbsent(_store.me, () => {});
    muted ? mine.add(tripId) : mine.remove(tripId);
  });

  @override
  Future<List<Expense>> activity() => _store.run(
    () =>
        [for (final id in _mine) ..._store.expensesOf(id)]
          ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt)),
  );
}
