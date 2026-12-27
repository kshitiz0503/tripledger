import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';

import '../helpers.dart';

/// The main button of a page must be in view without any scrolling.
void main() {
  setUpAll(loadAppFonts);

  final pages = {
    AppRoutes.addExpense: 'Save expense',
    AppRoutes.editExpense(Seed.dinner): 'Save changes',
    AppRoutes.expense(Seed.hotel): 'Confirm payment',
    AppRoutes.disputeExpense(Seed.hotel): 'Send dispute',
    AppRoutes.settleUp(
      Seed.manali,
      from: Seed.mohit,
      to: Seed.kshitiz,
      amount: 196000,
    ): 'Record ₹1,960 repayment',
    AppRoutes.createTrip: 'Create trip and invite',
    AppRoutes.tripSettings(Seed.manali): 'Save trip changes',
    AppRoutes.changePassword: 'Save new password',
  };

  for (final MapEntry(key: route, value: label) in pages.entries) {
    testWidgets('$label is always in view', (tester) async {
      for (final (size, scale, keyboard) in [
        (const Size(390, 844), 1.0, 0.0),
        (const Size(390, 844), 1.0, 336.0),
        (const Size(320, 640), 2.0, 0.0),
      ]) {
        setPhone(tester, size, textScale: scale);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await openScenario(tester, Scenario('', route, openTrip: Seed.manali));
        expect(tester.takeException(), isNull);
        final button = find.text(label);
        expect(button.hitTestable(), findsOneWidget);
        expect(
          tester.getBottomLeft(button).dy,
          lessThanOrEqualTo(size.height - keyboard),
        );
      }
    });
  }

  testWidgets('it stays while the page scrolls, and shows errors', (
    tester,
  ) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(
      tester,
      const Scenario('', AppRoutes.addExpense, openTrip: Seed.manali),
    );
    final before = tester.getCenter(find.text('Save expense'));
    await tester.drag(find.text('Payment proof'), const Offset(0, -400));
    await settle(tester);
    expect(tester.getCenter(find.text('Save expense')), before);
    await tester.tap(find.text('Save expense'));
    await settle(tester);
    expect(
      find.textContaining('Some details are missing').hitTestable(),
      findsOneWidget,
    );
  });
}
