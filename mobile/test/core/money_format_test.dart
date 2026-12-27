import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/core/money/money_format.dart';

void main() {
  test('formats with Indian grouping', () {
    expect(formatPaise(0), '₹0');
    expect(formatPaise(99900), '₹999');
    expect(formatPaise(980000), '₹9,800');
    expect(formatPaise(10000000), '₹1,00,000');
    expect(formatPaise(1234567890), '₹1,23,45,678.90');
    expect(formatPaise(5), '₹0.05');
  });

  test('shows signs for balances', () {
    expect(formatPaise(304000, signed: true), '+₹3,040');
    expect(formatPaise(-86000, signed: true), '-₹860');
    expect(formatPaise(0, signed: true), '₹0');
  });

  test('reads typed amounts exactly', () {
    expect(parseRupees('500'), 50000);
    expect(parseRupees('1,250.5'), 125050);
    expect(parseRupees('₹ 0.07'), 7);
    expect(parseRupees('.5'), 50);
    expect(parseRupees('12.'), 1200);
    // 0.29 * 100 is 28.999... with doubles.
    expect(parseRupees('0.29'), 29);
  });

  test('rejects invalid amounts', () {
    for (final text in [
      '',
      '.',
      'abc',
      '1.234',
      '1.2.3',
      '-5',
      '12345678901',
    ]) {
      expect(parseRupees(text), isNull, reason: text);
    }
  });

  test('formatting then reading gives the same amount', () {
    final random = Random(1);
    for (var i = 0; i < 5000; i++) {
      final paise = random.nextInt(1 << 32);
      expect(parseRupees(formatPaise(paise)), paise);
    }
  });
}
