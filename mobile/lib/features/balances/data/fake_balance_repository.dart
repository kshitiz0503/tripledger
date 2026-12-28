import '../../../core/errors/app_exception.dart';
import '../../../dev/fake_store.dart';
import '../../expenses/data/models/expense.dart';
import '../../notifications/data/models/app_notification.dart';
import '../logic/balance_calculator.dart';
import 'balance_repository.dart';
import 'models/balances.dart';

class FakeBalanceRepository implements BalanceRepository {
  FakeBalanceRepository(this._store);

  final FakeStore _store;

  @override
  Future<Balances> balances(String tripId) => _store.run(() {
    _store.access(tripId);
    final expenses = _store.expensesOf(tripId);
    return Balances(
      currency: _store.trip(tripId).input.currency ?? 'INR',
      totalSpent: expenses.fold(0, (total, e) => total + e.amount),
      disputedCount: expenses
          .where((e) => e.status == ExpenseStatus.disputed)
          .length,
      members: _store.balancesOf(tripId),
    );
  });

  @override
  Future<List<Repayment>> plan(String tripId) => _store.run(() {
    _store.access(tripId);
    return planRepayments(_store.balancesOf(tripId));
  });

  @override
  Future<List<Settlement>> settlements(String tripId) => _store.run(() {
    _store.access(tripId);
    return [..._store.settlementsOf(tripId)]
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  });

  @override
  Future<Settlement> record(String tripId, SettlementInput input) =>
      _store.run(() {
        if (!_store
            .permissions(tripId)
            .canRecordRepayment(from: input.from, to: input.to)) {
          throw FakeStore.forbidden();
        }
        final repeatedId =
            _store.settlementClientIds['${_store.me}/${input.clientId}'];
        if (repeatedId != null) return _store.settlements[repeatedId]!;
        if (input.from == input.to) {
          throw FakeStore.invalid('to', 'Choose two different people.');
        }
        if (input.amount <= 0) {
          throw FakeStore.invalid('amount', 'Enter an amount above ₹0.');
        }
        for (final id in [input.from, input.to]) {
          if (_store.memberOf(tripId, id) == null) {
            throw FakeStore.notFound('Member');
          }
        }
        final settlement = Settlement(
          id: _store.newId(),
          from: _store.person(input.from),
          to: _store.person(input.to),
          amount: input.amount,
          paymentMethod: input.paymentMethod,
          reference: input.reference,
          recordedBy: _store.person(_store.me),
          status: SettlementStatus.recorded,
          recordedAt: _store.now().toUtc(),
        );
        _store.addSettlement(tripId, settlement);
        _store.settlementClientIds['${_store.me}/${input.clientId}'] =
            settlement.id;
        _notify(tripId, settlement, NotificationType.settlementRecorded);
        return settlement;
      });

  @override
  Future<void> cancel(String settlementId, {required String reason}) =>
      _store.run(() {
        final settlement =
            _store.settlements[settlementId] ??
            (throw FakeStore.notFound('Repayment'));
        if (!_store
            .permissions(_store.settlementTrips[settlementId]!)
            .canCancelRepayment(settlement)) {
          throw FakeStore.forbidden();
        }
        if (reason.trim().isEmpty) {
          throw const AppException(
            ErrorCode.reasonRequired,
            'Enter a reason for cancelling this repayment.',
          );
        }
        _store.settlements[settlementId] = settlement.cancelled(reason.trim());
        _notify(
          _store.settlementTrips[settlementId]!,
          settlement,
          NotificationType.settlementCancelled,
        );
      });

  void _notify(String tripId, Settlement settlement, NotificationType type) =>
      _store.notify(
        [settlement.from.id, settlement.to.id],
        type,
        tripId: tripId,
        settlementId: settlement.id,
        data: (_) => NotificationData(amount: settlement.amount),
      );
}
