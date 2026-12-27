import '../../../core/network/api_client.dart';
import 'balance_repository.dart';
import 'models/balances.dart';

class ApiBalanceRepository implements BalanceRepository {
  ApiBalanceRepository(this._api);

  final ApiClient _api;

  @override
  Future<Balances> balances(String tripId) async =>
      Balances.fromJson(await _api.getObject('/trips/$tripId/balances'));

  @override
  Future<List<Repayment>> plan(String tripId) =>
      _api.getList('/trips/$tripId/settlements/plan', Repayment.fromJson);

  @override
  Future<List<Settlement>> settlements(String tripId) =>
      _api.getList('/trips/$tripId/settlements', Settlement.fromJson);

  @override
  Future<Settlement> record(String tripId, SettlementInput input) async =>
      Settlement.fromJson(
        await _api.post('/trips/$tripId/settlements', body: input.toJson()),
      );

  @override
  Future<void> cancel(String settlementId, {required String reason}) =>
      _api.delete('/settlements/$settlementId', body: {'reason': reason});
}
