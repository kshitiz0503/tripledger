import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../../auth/logic/session_controller.dart';
import '../../expenses/data/expense_repository.dart';
import '../../expenses/data/models/expense.dart';
import '../../expenses/data/models/expense_query.dart';
import '../../members/data/models/member.dart';
import '../../members/logic/permissions.dart';
import '../data/models/trip.dart';
import '../data/trip_repository.dart';

final tripListProvider = FutureProvider.autoDispose<List<TripSummary>>((ref) {
  ref
    ..watch(dataVersionProvider)
    ..watch(myIdProvider);
  return ref.watch(tripRepositoryProvider).list();
});

final tripDetailProvider = FutureProvider.autoDispose
    .family<TripDetail, String>((ref, tripId) {
      ref
        ..watch(dataVersionProvider)
        ..watch(myIdProvider);
      return ref.watch(tripRepositoryProvider).detail(tripId);
    });

/// What the logged-in user may do in a trip. Null until the trip has loaded.
final tripPermissionsProvider = Provider.autoDispose
    .family<TripPermissions?, String>((ref, tripId) {
      final trip = ref.watch(tripDetailProvider(tripId)).value;
      if (trip == null) return null;
      return TripPermissions(
        userId: ref.watch(myIdProvider),
        isAdmin: trip.isAdmin,
        isArchived: trip.isArchived,
      );
    });

/// The trip to start with. The gallery and tests set one.
final initialTripProvider = Provider<String?>((ref) => null);

/// The trip opened most recently, used by the Expenses, Add and Balances tabs.
class CurrentTrip extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(myIdProvider);
    return ref.watch(initialTripProvider);
  }

  void open(String tripId) => state = tripId;
  void clear() => state = null;
}

final currentTripProvider = NotifierProvider<CurrentTrip, String?>(
  CurrentTrip.new,
);

/// One card on the home screen.
class TripCardData {
  const TripCardData({
    required this.trip,
    required this.members,
    required this.confirmed,
    required this.pending,
    required this.disputed,
  });

  final TripDetail trip;
  final List<Member> members;
  final int confirmed;
  final int pending;
  final int disputed;
}

class HomeOverview {
  const HomeOverview({
    required this.trips,
    required this.archived,
    required this.toConfirm,
  });

  final List<TripCardData> trips;
  final List<TripSummary> archived;

  /// Pending expenses that name me as the payer.
  final List<Expense> toConfirm;

  int get net => trips.fold(0, (sum, t) => sum + t.trip.myNet);
  int get confirmed => trips.fold(0, (sum, t) => sum + t.confirmed);
  int get pending => trips.fold(0, (sum, t) => sum + t.pending);
  int get disputed => trips.fold(0, (sum, t) => sum + t.disputed);
}

/// `GET /trips` has no balance or status counts, so each trip is asked for
/// them. See docs/API_GAPS.md.
final homeOverviewProvider = FutureProvider.autoDispose<HomeOverview>((
  ref,
) async {
  final summaries = await ref.watch(tripListProvider.future);
  final trips = ref.watch(tripRepositoryProvider);
  final expenses = ref.watch(expenseRepositoryProvider);
  final me = ref.watch(myIdProvider);

  Future<int> count(String tripId, ExpenseStatus status) async {
    final query = const ExpenseQuery().withStatus(status);
    return (await expenses.list(tripId, query, limit: 1)).total;
  }

  final open = summaries.where((t) => t.status != TripStatus.archived).toList();
  final cards = await Future.wait([
    for (final summary in open)
      () async {
        final (detail, confirmed, pending, disputed) = await (
          trips.detail(summary.id),
          count(summary.id, ExpenseStatus.confirmed),
          count(summary.id, ExpenseStatus.pending),
          count(summary.id, ExpenseStatus.disputed),
        ).wait;
        return TripCardData(
          trip: detail,
          members: detail.activeMembers,
          confirmed: confirmed,
          pending: pending,
          disputed: disputed,
        );
      }(),
  ]);
  final waiting = await Future.wait([
    for (final summary in open)
      expenses.list(
        summary.id,
        ExpenseQuery(paidBy: me, status: ExpenseStatus.pending),
        limit: 100,
      ),
  ]);
  return HomeOverview(
    trips: cards,
    archived: [
      for (final t in summaries)
        if (t.status == TripStatus.archived) t,
    ],
    toConfirm: [for (final page in waiting) ...page.items],
  );
});
