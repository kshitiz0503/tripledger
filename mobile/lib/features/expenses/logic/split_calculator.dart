import '../../../core/errors/app_exception.dart';
import '../data/models/expense.dart';
import '../data/models/expense_input.dart';

const totalBasisPoints = 10000;

/// Works out each person's share, in the order given, following API.md 3.5.
/// The shares always add up to [amount].
List<int> calculateShares(int amount, SplitInput split) {
  final people = split.participants;
  if (people.isEmpty) {
    throw const AppException(
      ErrorCode.validation,
      'Choose at least one person to split with.',
      fields: {'split': 'Required'},
    );
  }
  return switch (split.method) {
    SplitMethod.equal => _equal(amount, people.length),
    SplitMethod.amount => _exact(amount, [
      for (final p in people) p.amount ?? 0,
    ]),
    SplitMethod.percent => _percent(amount, [
      for (final p in people) p.basisPoints ?? 0,
    ]),
  };
}

/// Spare paise go to the first people in the list.
List<int> _equal(int amount, int count) {
  final base = amount ~/ count;
  final spare = amount % count;
  return [for (var i = 0; i < count; i++) i < spare ? base + 1 : base];
}

List<int> _exact(int amount, List<int> amounts) {
  if (amounts.any((a) => a < 0) || _sum(amounts) != amount) {
    throw const AppException(
      ErrorCode.splitMismatch,
      'The shares must add up to the total.',
    );
  }
  return amounts;
}

/// Each share is rounded down, and the last person takes the difference.
List<int> _percent(int amount, List<int> basisPoints) {
  if (basisPoints.any((p) => p < 0) || _sum(basisPoints) != totalBasisPoints) {
    throw const AppException(
      ErrorCode.splitMismatch,
      'The percentages must add up to 100%.',
    );
  }
  return scaleShares(amount, basisPoints, totalBasisPoints);
}

/// Splits [amount] in proportion to [weights], which add up to [total].
List<int> scaleShares(int amount, List<int> weights, int total) {
  final shares = [for (final w in weights) amount * w ~/ total];
  shares[shares.length - 1] += amount - _sum(shares);
  return shares;
}

/// Reads a typed percentage such as `33.33` into 3333. Null if not valid.
int? parsePercent(String input) {
  final match = RegExp(r'^(\d{1,3})(?:\.(\d{0,2}))?$')
      .firstMatch(input.trim().replaceAll('%', ''));
  if (match == null) return null;
  final value =
      int.parse(match[1]!) * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
  return value > totalBasisPoints ? null : value;
}

/// 3333 becomes `33.33`, and 2500 becomes `25`.
String formatPercent(int basisPoints) {
  final fraction = basisPoints % 100;
  return fraction == 0
      ? '${basisPoints ~/ 100}'
      : '${basisPoints ~/ 100}.${fraction.toString().padLeft(2, '0')}';
}

int _sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);
