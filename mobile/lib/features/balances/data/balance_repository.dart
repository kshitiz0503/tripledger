import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/balances.dart';

abstract interface class BalanceRepository {
  Future<Balances> balances(String tripId);
  Future<List<Repayment>> plan(String tripId);
  Future<List<Settlement>> settlements(String tripId);
  Future<Settlement> record(String tripId, SettlementInput input);
  Future<void> cancel(String settlementId, {required String reason});
}

/// Set in `app/data_source.dart`.
final balanceRepositoryProvider = Provider<BalanceRepository>(
  (ref) => throw UnimplementedError(),
);
