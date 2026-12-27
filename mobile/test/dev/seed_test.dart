import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/core/errors/app_exception.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/balances/data/fake_balance_repository.dart';
import 'package:tripledger/features/balances/data/models/balances.dart';
import 'package:tripledger/features/expenses/data/fake_expense_repository.dart';
import 'package:tripledger/features/expenses/data/models/attachment.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/expenses/data/models/expense_input.dart';
import 'package:tripledger/features/expenses/data/models/expense_query.dart';
import 'package:tripledger/features/expenses/data/models/history_entry.dart';
import 'package:tripledger/features/expenses/logic/split_calculator.dart';
import 'package:tripledger/features/trips/data/fake_trip_repository.dart';
import 'package:tripledger/features/trips/data/models/trip.dart';

import '../helpers.dart';

Matcher _fails(ErrorCode code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

void main() {
  late FakeStore store;
  late FakeExpenseRepository expenses;
  late FakeBalanceRepository balances;
  late FakeTripRepository trips;

  setUp(() {
    store = testStore();
    expenses = FakeExpenseRepository(store);
    balances = FakeBalanceRepository(store);
    trips = FakeTripRepository(store);
  });

  Future<Map<String, int>> nets() async => {
    for (final m in (await balances.balances(Seed.manali)).members)
      m.name: m.net,
  };

  Future<Expense> addExpense({
    String clientId = 'c1',
    int amount = 50000,
    String paidBy = Seed.kshitiz,
    SplitInput? split,
    List<String>? photos,
  }) async {
    final photo = await expenses.uploadPhoto(
      Seed.manali,
      const LocalPhoto(path: '/x.jpg', source: PhotoSource.camera, size: 10),
    );
    return expenses.create(
      Seed.manali,
      ExpenseInput(
        clientId: clientId,
        description: 'Tea',
        amount: amount,
        category: ExpenseCategory.food,
        paymentMethod: PaymentMethod.cash,
        paidBy: paidBy,
        attachmentIds: photos ?? [photo.id],
        recordedAt: store.now(),
        location: const ExpenseLocation.none(),
        split:
            split ??
            SplitInput(
              method: SplitMethod.equal,
              participants: [for (final p in Seed.manaliPeople) SplitEntry(p)],
            ),
      ),
    );
  }

  group('the Manali trip matches section 7', () {
    test('expenses', () async {
      final page = await expenses.list(Seed.manali, const ExpenseQuery());
      expect(
        [
          for (final e in page.items.reversed)
            (
              e.description,
              e.amount,
              e.paidBy.name,
              e.addedBy.name,
              e.status.name,
            ),
        ],
        [
          ('Hotel booking', 500000, 'Kshitiz', 'Rahul', 'pending'),
          ('Breakfast', 60000, 'Sagar', 'Sagar', 'confirmed'),
          ('Petrol', 120000, 'Rahul', 'Rahul', 'confirmed'),
          ('Paragliding', 250000, 'Aman', 'Aman', 'confirmed'),
          ('Dinner', 50000, 'Sagar', 'Kshitiz', 'confirmed'),
        ],
      );
    });

    test('total and balances', () async {
      expect((await trips.detail(Seed.manali)).totalSpent, 980000);
      expect((await trips.detail(Seed.manali)).myNet, 304000);
      expect(await nets(), {
        'Kshitiz': 304000,
        'Sagar': -86000,
        'Rahul': -76000,
        'Aman': 54000,
        'Mohit': -196000,
      });
    });

    test('suggested repayments, in order', () async {
      expect(
        [
          for (final r in await balances.plan(Seed.manali))
            (r.from.name, r.to.name, r.amount),
        ],
        [
          ('Mohit', 'Kshitiz', 196000),
          ('Sagar', 'Kshitiz', 86000),
          ('Rahul', 'Kshitiz', 22000),
          ('Rahul', 'Aman', 54000),
        ],
      );
    });

    test('Dinner shows that Sagar confirmed it', () async {
      final history = await expenses.history(Seed.dinner);
      expect(
        [for (final h in history) (h.action, h.actor.name)],
        [
          (HistoryAction.confirmed, 'Sagar'),
          (HistoryAction.created, 'Kshitiz'),
        ],
      );
    });

    test('Goa is past and fully settled', () async {
      final past = await trips.list(status: TripStatus.past);
      expect(past.single.name, 'Goa Trip');
      final goa = await balances.balances(Seed.goa);
      expect(goa.members.map((m) => m.net), everyElement(0));
    });
  });

  test('paying every suggestion leaves everyone at 0', () async {
    for (final (i, r) in (await balances.plan(Seed.manali)).indexed) {
      await balances.record(
        Seed.manali,
        SettlementInput(
          clientId: '$i',
          from: r.from.id,
          to: r.to.id,
          amount: r.amount,
          paymentMethod: PaymentMethod.upi,
        ),
      );
    }
    expect((await nets()).values, everyElement(0));
    expect(await balances.plan(Seed.manali), isEmpty);
  });

  test('a new expense reaches the total and balances', () async {
    await addExpense();
    expect((await trips.detail(Seed.manali)).totalSpent, 1030000);
    expect((await nets())['Kshitiz'], 304000 + 40000);
  });

  test('a repeated clientId does not add twice', () async {
    final first = await addExpense();
    final second = await addExpense();
    expect(second.id, first.id);
    expect((await trips.detail(Seed.manali)).expenseCount, 6);
  });

  test('no photo, no expense', () async {
    await expectLater(addExpense(photos: []), _fails(ErrorCode.validation));
    expect((await trips.detail(Seed.manali)).expenseCount, 5);
  });

  test('status depends on the payer and the trip rule', () async {
    expect((await addExpense()).status, ExpenseStatus.confirmed);
    final other = await addExpense(clientId: 'c2', paidBy: Seed.aman);
    expect(other.status, ExpenseStatus.pending);
    expect(other.addedBy.id, Seed.kshitiz);
  });

  test('editing the amount needs a reason and the latest version', () async {
    await expectLater(
      expenses.edit(Seed.dinner, const ExpenseEdit(version: 1, amount: 55000)),
      _fails(ErrorCode.reasonRequired),
    );
    final edited = await expenses.edit(
      Seed.dinner,
      const ExpenseEdit(version: 1, amount: 55000, reason: 'Dessert'),
    );
    expect(edited.isEdited, isTrue);
    expect(edited.status, ExpenseStatus.pending);
    expect(edited.split.participants.map((p) => p.share), everyElement(11000));
    await expectLater(
      expenses.edit(Seed.dinner, const ExpenseEdit(version: 1, amount: 1)),
      _fails(ErrorCode.conflict),
    );
  });

  test('roles are enforced', () async {
    store.currentUserId = Seed.mohit;
    await expectLater(
      expenses.confirm(Seed.hotel),
      _fails(ErrorCode.forbidden),
    );
    await expectLater(
      expenses.delete(Seed.petrol, reason: 'x'),
      _fails(ErrorCode.forbidden),
    );
    await expectLater(trips.detail(Seed.goa), _fails(ErrorCode.notFound));
    store.currentUserId = Seed.kshitiz;
    expect(
      (await expenses.confirm(Seed.hotel)).status,
      ExpenseStatus.confirmed,
    );
  });

  test('deleting keeps the history and leaves the totals', () async {
    await expenses.delete(Seed.dinner, reason: 'Entered twice');
    expect((await trips.detail(Seed.manali)).totalSpent, 930000);
    final history = await expenses.history(Seed.dinner);
    expect(history.first.reason, 'Entered twice');
  });

  test('random changes: balances always add up to 0', () async {
    final random = Random(3);
    for (var i = 0; i < 200; i++) {
      final people = List.of(Seed.manaliPeople)..shuffle(random);
      final chosen = people.take(random.nextInt(5) + 1).toList();
      final first = random.nextInt(totalBasisPoints + 1);
      await addExpense(
        clientId: 'r$i',
        amount: random.nextInt(10000000) + 1,
        paidBy: people.last,
        split: chosen.length == 2
            ? SplitInput(
                method: SplitMethod.percent,
                participants: [
                  SplitEntry(chosen[0], basisPoints: first),
                  SplitEntry(chosen[1], basisPoints: totalBasisPoints - first),
                ],
              )
            : SplitInput(
                method: SplitMethod.equal,
                participants: [for (final p in chosen) SplitEntry(p)],
              ),
      );
      expect((await nets()).values.fold(0, (a, b) => a + b), 0);
    }
  });
}
