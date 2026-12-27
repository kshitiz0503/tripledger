import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/expenses/logic/split_draft.dart';
import 'package:tripledger/features/sync/logic/sync_queue.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeStore store;
  final scenario = Scenario(
    '',
    AppRoutes.trip(Seed.manali),
    openTrip: Seed.manali,
    setUp: (s) {
      seedSampleData(s);
      store = s;
    },
  );

  Future<void> open(WidgetTester tester) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(tester, scenario);
    await tapOn(tester, find.bySemanticsLabel('Add expense'));
  }

  Future<void> fill(
    WidgetTester tester, {
    String amount = '750',
    String name = 'Taxi',
    String category = 'Travel',
    bool photo = true,
  }) async {
    await tester.enterText(field('Amount (₹)'), amount);
    await tester.enterText(field('Description'), name);
    await tapOn(tester, find.widgetWithText(ChoiceChip, category));
    await tapOn(tester, find.widgetWithText(ChoiceChip, 'UPI'));
    if (!photo) return;
    await tapOn(tester, find.text('Take or choose a photo'));
    await tapOn(tester, find.text('Camera'));
    await tapOn(tester, find.text('Use this photo'));
  }

  testWidgets('cannot be saved without a photo', (tester) async {
    await open(tester);
    await fill(tester, photo: false);
    await tapOn(tester, find.text('Save expense'));
    expect(find.text('Add at least one photo as proof.'), findsOneWidget);
    expect(store.expenses.length, 8);
  });

  testWidgets('an empty form names every missing detail', (tester) async {
    await open(tester);
    await tapOn(tester, find.text('Save expense'));
    for (final text in [
      'Enter an amount above ₹0.',
      'Enter a description.',
      'Choose a category.',
      'Choose how it was paid.',
      'Add at least one photo as proof.',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('a new expense changes the total', (tester) async {
    await open(tester);
    await fill(tester);
    await tapOn(tester, find.text('Save expense'));
    expect(find.text('Expense details'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Back'));
    expect(find.text('₹10,550'), findsOneWidget);
    final added = store.expenses.values.last;
    expect(added.addedBy.id, Seed.kshitiz);
    expect(added.amount, 75000);
    expect(added.split.participants.map((p) => p.share), everyElement(15000));
  });

  testWidgets('another payer means it waits for them', (tester) async {
    await open(tester);
    await fill(tester);
    await tapOn(tester, find.text('Change'));
    expect(
      find.text('Set automatically. It can never be changed.'),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Sagar'));
    await tapOn(tester, find.text('Use this payer'));
    await tapOn(tester, find.text('Save and ask for confirmation'));
    expect(find.text('Waiting for Sagar to confirm.'), findsOneWidget);
    expect(find.text('Confirm payment'), findsNothing);
  });

  testWidgets('splitting by percent, leaving one person out', (tester) async {
    await open(tester);
    await fill(tester, amount: '100.01');
    await tapOn(tester, find.textContaining('Split equally'));
    await tapOn(tester, find.text('Mohit'));
    await tapOn(tester, find.text('Aman'));
    await tapOn(tester, find.text('Percent'));
    expect(find.text('100% / 100%'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '50');
    await settle(tester);
    expect(find.textContaining('too much'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '30');
    await tester.enterText(find.byType(TextField).at(2), '20');
    await settle(tester);
    await tapOn(tester, find.text('Use this split'));
    await tapOn(tester, find.text('Save expense'));
    final split = store.expenses.values.last.split;
    expect([for (final p in split.participants) p.share], [5000, 3000, 2001]);
  });

  testWidgets('a similar expense brings a warning, not a block', (
    tester,
  ) async {
    await open(tester);
    await fill(
      tester,
      amount: '500',
      name: 'Dinner',
      category: 'Food and drinks',
    );
    await tapOn(tester, find.text('Save expense'));
    expect(find.text('Is this a duplicate?'), findsOneWidget);
    await tapOn(tester, find.text('Go back and check'));
    expect(store.expenses.length, 8);
    await tapOn(tester, find.text('Save expense'));
    await tapOn(tester, find.text('Save anyway'));
    expect(store.expenses.length, 9);
  });

  testWidgets('location is explained first, then read once', (tester) async {
    await open(tester);
    await fill(tester);
    await tester.ensureVisible(find.text('Save where this was spent?'));
    await tapOn(tester, find.text('Use my location'));
    expect(find.textContaining('Old Manali'), findsWidgets);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    await tapOn(tester, find.text('Save expense'));
    final place = store.expenses.values.last.location;
    expect(place.source, LocationSource.gps);
    expect(place.address, 'Old Manali');
  });

  testWidgets('a place can be typed instead', (tester) async {
    await open(tester);
    await fill(tester);
    await tapOn(tester, find.text('Type a place'));
    await tester.enterText(field('Place name'), 'Rohtang Pass');
    await tapOn(tester, find.text('Use this place'));
    await tapOn(tester, find.text('Save expense'));
    final place = store.expenses.values.last.location;
    expect(place.source, LocationSource.manual);
    expect(place.address, 'Rohtang Pass');
  });

  testWidgets('offline: queue it, then send it once', (tester) async {
    await open(tester);
    await fill(tester);
    store.mode = FakeMode.offline;
    await tapOn(tester, find.text('Save expense'));
    await tapOn(tester, find.text('Save to offline queue'));
    expect(store.expenses.length, 8);

    final container = ProviderScope.containerOf(
      tester.element(find.text('Manali Trip 2026').first),
    );
    final queue = container.read(syncQueueProvider.notifier);
    await queue.syncAll();
    expect(
      container.read(syncQueueProvider).single.status,
      QueueStatus.waiting,
    );
    store.mode = FakeMode.normal;
    await queue.syncAll();
    await queue.syncAll();
    expect(container.read(syncQueueProvider).single.status, QueueStatus.done);
    expect(store.expenses.length, 9);
    await settle(tester);
  });

  test('a saved percent split can be edited without its percents', () {
    final saved = store.expenses[Seed.dinner]!.copyWith(
      split: const ExpenseSplit(
        method: SplitMethod.percent,
        participants: [
          SplitShare(userId: Seed.kshitiz, name: '', share: 16665),
          SplitShare(userId: Seed.sagar, name: '', share: 33335),
        ],
      ),
    );
    final draft = SplitDraft.fromExpense(saved, Seed.manaliPeople);
    expect(draft.basisPoints[Seed.kshitiz], 3333);
    expect(draft.basisPoints[Seed.sagar], 6667);
  });
}
