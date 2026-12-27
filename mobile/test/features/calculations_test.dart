import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/core/errors/app_exception.dart';
import 'package:tripledger/core/models/person_ref.dart';
import 'package:tripledger/features/balances/data/models/balances.dart';
import 'package:tripledger/features/balances/logic/balance_calculator.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/expenses/data/models/expense_input.dart';
import 'package:tripledger/features/expenses/logic/split_calculator.dart';

SplitInput _equal(int people) => SplitInput(
  method: SplitMethod.equal,
  participants: [for (var i = 0; i < people; i++) SplitEntry('$i')],
);

SplitInput _percent(List<int> basisPoints) => SplitInput(
  method: SplitMethod.percent,
  participants: [
    for (final (i, p) in basisPoints.indexed) SplitEntry('$i', basisPoints: p),
  ],
);

/// Random whole numbers, all 0 or more, that add up to [total].
List<int> _parts(Random random, int total, int count) {
  final cuts = [for (var i = 1; i < count; i++) random.nextInt(total + 1)]
    ..sort();
  final edges = [0, ...cuts, total];
  return [for (var i = 0; i < count; i++) edges[i + 1] - edges[i]];
}

int _sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);

void main() {
  group('splits', () {
    test('spare paise go to the first people', () {
      expect(calculateShares(10000, _equal(3)), [3334, 3333, 3333]);
      expect(calculateShares(2, _equal(5)), [1, 1, 0, 0, 0]);
    });

    test('the last person takes the rounding of percentages', () {
      expect(calculateShares(10000, _percent([3333, 3333, 3334])), [
        3333,
        3333,
        3334,
      ]);
      expect(calculateShares(1, _percent([5000, 5000])), [0, 1]);
    });

    test('wrong totals are refused', () {
      final mismatch = throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          ErrorCode.splitMismatch,
        ),
      );
      expect(() => calculateShares(100, _percent([5000, 4999])), mismatch);
      expect(
        () => calculateShares(
          100,
          const SplitInput(
            method: SplitMethod.amount,
            participants: [SplitEntry('a', amount: 99)],
          ),
        ),
        mismatch,
      );
      expect(
        () => calculateShares(100, _equal(0)),
        throwsA(isA<AppException>()),
      );
    });

    test('random splits always add up exactly', () {
      final random = Random(7);
      for (var i = 0; i < 20000; i++) {
        final amount = random.nextInt(1 << 32);
        final people = random.nextInt(12) + 1;
        final equal = calculateShares(amount, _equal(people));
        expect(_sum(equal), amount);
        expect(equal.reduce(max) - equal.reduce(min), lessThanOrEqualTo(1));

        final weights = _parts(random, totalBasisPoints, people);
        final percent = calculateShares(amount, _percent(weights));
        expect(_sum(percent), amount);
        expect(percent.every((share) => share >= 0), isTrue);
      }
    });

    test('percentages are read without decimals', () {
      expect(parsePercent('33.33'), 3333);
      expect(parsePercent('100'), 10000);
      expect(parsePercent('0.07'), 7);
      expect(parsePercent('12.'), 1200);
      for (final text in ['', '100.01', '1.234', 'x', '-1']) {
        expect(parsePercent(text), isNull, reason: text);
      }
      expect(formatPercent(3333), '33.33');
      expect(formatPercent(2500), '25');
    });
  });

  test('random trips: balances add to 0 and the plan settles them', () {
    final random = Random(11);
    for (var i = 0; i < 3000; i++) {
      final count = random.nextInt(9) + 2;
      final nets = <int>[
        for (var p = 1; p < count; p++) random.nextInt(1 << 24) - (1 << 23),
      ];
      nets.add(-_sum(nets));
      final balances = [
        for (final (p, net) in nets.indexed)
          MemberBalance(userId: '$p', name: '$p', paid: 0, share: 0, net: net),
      ];
      final plan = planRepayments(balances);
      expect(plan.length, lessThan(count));
      final after = calculateBalances(
        people: [for (var p = 0; p < count; p++) PersonRef(id: '$p', name: '')],
        expenses: const [],
        settlements: [
          for (final r in plan)
            Settlement(
              id: '',
              from: r.from,
              to: r.to,
              amount: r.amount,
              paymentMethod: PaymentMethod.upi,
              recordedBy: r.from,
              status: SettlementStatus.recorded,
              recordedAt: DateTime(2026),
            ),
        ],
      );
      for (final (p, balance) in after.indexed) {
        expect(nets[p] + balance.net, 0);
      }
    }
  });
}
