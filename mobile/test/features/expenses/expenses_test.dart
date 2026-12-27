import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/expense_scenarios.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/expenses/data/models/history_entry.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeStore store;

  Future<void> open(
    WidgetTester tester,
    String route, {
    String as = Seed.kshitiz,
    void Function(FakeStore) setUp = seedSampleData,
  }) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(
      tester,
      Scenario(
        '',
        route,
        openTrip: Seed.manali,
        signedInAs: as,
        setUp: (s) {
          setUp(s);
          store = s;
        },
      ),
    );
  }

  List<HistoryAction> actions(String id) => [
    for (final entry in store.history[id]!) entry.action,
  ];

  testWidgets('timeline: status, search and filters', (tester) async {
    await open(tester, AppRoutes.expenses);
    expect(find.text('Today · 26 Dec 2026'), findsOneWidget);
    expect(find.text('All (5)'), findsOneWidget);
    await tapOn(tester, find.text('Pending (1)'));
    expect(find.text('Hotel booking'), findsOneWidget);
    expect(find.text('Dinner'), findsNothing);
    await tapOn(tester, find.text('All (5)'));

    await tester.enterText(find.byType(TextField), 'mall road');
    await settle(tester);
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Dinner'), findsNothing);
    await tapOn(tester, find.byTooltip('Clear search'));

    await tapOn(tester, find.byTooltip('Filters'));
    await tapOn(tester, find.widgetWithText(ChoiceChip, 'Sagar'));
    await tapOn(tester, find.widgetWithText(ChoiceChip, 'UPI'));
    await tapOn(tester, find.text('Show results'));
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Petrol'), findsNothing);
    expect(find.byTooltip('Filters, 2 on'), findsOneWidget);
  });

  testWidgets('timeline loads more pages', (tester) async {
    final many = scenarioGroups
        .expand((g) => g.scenarios)
        .firstWhere((s) => s.name == 'Timeline: many expenses');
    await open(tester, AppRoutes.expenses, setUp: many.setUp);
    expect(find.text('Toll 30'), findsNothing);
    await tapOn(tester, find.text('Show more'));
    expect(find.text('Toll 30', skipOffstage: false), findsOneWidget);
    expect(find.text('Show more', skipOffstage: false), findsNothing);
  });

  testWidgets('only the payer sees Confirm payment', (tester) async {
    await open(tester, AppRoutes.expense(Seed.hotel), as: Seed.rahul);
    expect(find.text('Confirm payment'), findsNothing);
    expect(find.text('Waiting for Kshitiz to confirm.'), findsOneWidget);

    await open(tester, AppRoutes.expense(Seed.hotel));
    await tapOn(tester, find.text('Confirm payment'));
    expect(find.text('Confirm payment'), findsNothing);
    expect(actions(Seed.hotel).last, HistoryAction.confirmed);
  });

  testWidgets('a member can dispute but not edit or delete', (tester) async {
    await open(tester, AppRoutes.expense(Seed.petrol), as: Seed.mohit);
    expect(find.text('Edit expense'), findsNothing);
    expect(find.text('Delete expense'), findsNothing);
    await tapOn(tester, find.text('Dispute expense'));
    await tapOn(tester, find.text('Something else'));
    await tapOn(tester, find.text('Send dispute'));
    expect(find.text('Say what is wrong.'), findsOneWidget);
    await tester.enterText(field('Details'), 'Not our car');
    await tapOn(tester, find.text('Send dispute'));
    expect(find.text('Open dispute'), findsOneWidget);
    expect(store.history[Seed.petrol]!.last.comment, 'Not our car');
  });

  testWidgets('editing the amount needs a reason', (tester) async {
    await open(tester, AppRoutes.expense(Seed.dinner));
    await tapOn(tester, find.text('Edit expense'));
    await tapOn(tester, find.text('Save changes'));
    expect(find.text('Nothing has changed yet.'), findsOneWidget);

    await tester.enterText(field('Amount (₹)'), '550');
    await settle(tester);
    await tapOn(tester, find.text('Save changes'));
    expect(find.text('Say why the amount or payer changed.'), findsOneWidget);
    await tester.enterText(field('Reason for the change'), 'Dessert');
    await tapOn(tester, find.text('Save changes'));
    expect(find.text('Expense details'), findsOneWidget);
    expect(find.text('₹550'), findsOneWidget);
    expect(find.text('Edited'), findsOneWidget);

    await tapOn(tester, find.text('Change history'));
    expect(find.text('Reason: Dessert'), findsOneWidget);
  });

  testWidgets('an edit made on an old version is not lost silently', (
    tester,
  ) async {
    await open(tester, AppRoutes.editExpense(Seed.dinner));
    final old = store.expenses[Seed.dinner]!;
    store.expenses[Seed.dinner] = old.copyWith(
      description: 'Big dinner',
      version: 2,
    );
    await tester.enterText(field('Description'), 'My dinner');
    await tapOn(tester, find.text('Save changes'));
    expect(find.textContaining('Someone else changed'), findsOneWidget);
    await tapOn(tester, find.text('Load the latest version'));
    expect(find.text('Big dinner'), findsWidgets);
  });

  testWidgets('deleting needs a reason and keeps the record', (tester) async {
    await open(tester, AppRoutes.expense(Seed.dinner));
    await tapOn(tester, find.text('Delete expense'));
    await tapOn(tester, find.text('Delete expense').last);
    expect(find.text('Enter a reason.'), findsOneWidget);
    await tester.enterText(field('Why are you deleting it?'), 'Twice');
    await tapOn(tester, find.text('Delete expense').last);
    expect(find.text('Deleted'), findsOneWidget);
    expect(find.text('Edit expense'), findsNothing);
    expect(actions(Seed.dinner).last, HistoryAction.deleted);
  });

  testWidgets('comments are added and listed', (tester) async {
    await open(tester, AppRoutes.expense(Seed.dinner));
    await tester.enterText(field('Add a comment'), 'Looks right');
    await tapOn(tester, find.text('Send comment'));
    expect(find.text('Looks right'), findsOneWidget);
    expect(actions(Seed.dinner).last, HistoryAction.commented);
  });

  testWidgets('history names people, not ids', (tester) async {
    await open(
      tester,
      AppRoutes.expenseHistory(Seed.dinner),
      setUp: withDispute,
    );
    expect(find.text('Rahul'), findsOneWidget);
    expect(find.textContaining(Seed.rahul), findsNothing);
    expect(find.text('Reason: The amount is wrong'), findsOneWidget);
  });
}
