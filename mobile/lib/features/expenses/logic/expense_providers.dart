import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../data/expense_repository.dart';
import '../data/models/expense.dart';
import '../data/models/expense_query.dart';
import '../data/models/history_entry.dart';

final expenseDetailProvider = FutureProvider.autoDispose
    .family<Expense, String>((ref, id) {
      ref.watch(dataVersionProvider);
      return ref.watch(expenseRepositoryProvider).detail(id);
    });

/// Newest first.
final expenseHistoryProvider = FutureProvider.autoDispose
    .family<List<HistoryEntry>, String>((ref, id) {
      ref.watch(dataVersionProvider);
      return ref.watch(expenseRepositoryProvider).history(id);
    });

/// How many expenses have each status. The key null is all of them.
final statusCountsProvider = FutureProvider.autoDispose
    .family<Map<ExpenseStatus?, int>, String>((ref, tripId) async {
      ref.watch(dataVersionProvider);
      final repository = ref.watch(expenseRepositoryProvider);
      const statuses = [null, ...ExpenseStatus.values];
      final pages = await Future.wait([
        for (final status in statuses)
          repository.list(
            tripId,
            const ExpenseQuery().withStatus(status),
            limit: 1,
          ),
      ]);
      return {for (final (i, s) in statuses.indexed) s: pages[i].total};
    });

typedef TimelineKey = ({String tripId, ExpenseQuery query});

class TimelineData {
  const TimelineData({
    required this.expenses,
    required this.page,
    required this.hasMore,
  });

  final List<Expense> expenses;
  final int page;
  final bool hasMore;
}

/// The timeline for one search, a page at a time.
class TimelineController extends AsyncNotifier<TimelineData> {
  TimelineController(this._key);

  final TimelineKey _key;

  @override
  Future<TimelineData> build() async {
    ref
      ..watch(dataVersionProvider)
      ..watch(expenseRepositoryProvider);
    return _load(1, const []);
  }

  Future<TimelineData> _load(int page, List<Expense> before) async {
    final result = await ref
        .read(expenseRepositoryProvider)
        .list(_key.tripId, _key.query, page: page);
    return TimelineData(
      expenses: [...before, ...result.items],
      page: page,
      hasMore: result.hasMore,
    );
  }

  /// Throws if it fails, and keeps what is already on screen.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore) return;
    final next = await _load(current.page + 1, current.expenses);
    if (ref.mounted) state = AsyncData(next);
  }
}

final timelineProvider = AsyncNotifierProvider.autoDispose
    .family<TimelineController, TimelineData, TimelineKey>(
      TimelineController.new,
    );
