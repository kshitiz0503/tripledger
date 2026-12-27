import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/data_version.dart';
import '../data/balance_repository.dart';
import '../data/models/balances.dart';

final balancesProvider = FutureProvider.autoDispose.family<Balances, String>((
  ref,
  tripId,
) {
  ref.watch(dataVersionProvider);
  return ref.watch(balanceRepositoryProvider).balances(tripId);
});

final repaymentPlanProvider = FutureProvider.autoDispose
    .family<List<Repayment>, String>((ref, tripId) {
      ref.watch(dataVersionProvider);
      return ref.watch(balanceRepositoryProvider).plan(tripId);
    });

final settlementsProvider = FutureProvider.autoDispose
    .family<List<Settlement>, String>((ref, tripId) {
      ref.watch(dataVersionProvider);
      return ref.watch(balanceRepositoryProvider).settlements(tripId);
    });

/// Both parts of the balances screen, so it never shows one without the other.
final balanceViewProvider = FutureProvider.autoDispose
    .family<({Balances balances, List<Repayment> plan}), String>((
      ref,
      tripId,
    ) async {
      final balances = ref.watch(balancesProvider(tripId).future);
      final plan = ref.watch(repaymentPlanProvider(tripId).future);
      final (b, p) = await (balances, plan).wait.onError<ParallelWaitError>(
        (error, _) => throw error.errors.$1 ?? error.errors.$2,
      );
      return (balances: b, plan: p);
    });

/// Everything that changes repayments.
class BalanceActions {
  BalanceActions(this._ref);

  final Ref _ref;

  void _changed() => _ref.read(dataVersionProvider.notifier).changed();

  Future<void> record(String tripId, SettlementInput input) async {
    await _ref.read(balanceRepositoryProvider).record(tripId, input);
    _changed();
  }

  Future<void> cancel(String settlementId, String reason) async {
    await _ref
        .read(balanceRepositoryProvider)
        .cancel(settlementId, reason: reason);
    _changed();
  }
}

final balanceActionsProvider = Provider<BalanceActions>(BalanceActions.new);
