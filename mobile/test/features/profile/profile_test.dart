import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/expenses/data/models/expense_input.dart';
import 'package:tripledger/features/sync/logic/sync_queue.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeStore store;

  Future<void> open(
    WidgetTester tester,
    String route, {
    List<QueueItem> queue = const [],
  }) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(
      tester,
      Scenario(
        '',
        route,
        openTrip: Seed.manali,
        queue: queue,
        setUp: (s) => seedSampleData(store = s),
      ),
    );
  }

  QueueItem edit() => QueueItem(
    id: Seed.dinner,
    tripId: Seed.manali,
    title: 'Dinner',
    amount: 55000,
    photos: const [],
    uploaded: {},
    edit: const ExpenseEdit(version: 1, amount: 55000, reason: 'Dessert'),
    expenseId: Seed.dinner,
  );

  testWidgets('notifications: open one, then mark all read', (tester) async {
    await open(tester, AppRoutes.home);
    await tapOn(tester, find.byTooltip('Notifications, 2 unread'));
    await tapOn(tester, find.text('Payment confirmed'));
    expect(find.text('Expense details'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Back'));
    expect(find.text('New'), findsOneWidget);
    await tapOn(tester, find.text('Mark all as read'));
    expect(find.text('New'), findsNothing);
    await tapOn(tester, find.byTooltip('Back'));
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });

  testWidgets('map: choose a place, or use the list', (tester) async {
    await open(tester, AppRoutes.tripMap(Seed.manali));
    await tapOn(tester, find.text('₹1,200'));
    expect(find.text('Petrol'), findsOneWidget);
    await tapOn(tester, find.text('List'));
    await tapOn(tester, find.text('Mall Road, Manali'));
    expect(find.text('Hotel booking', skipOffstage: false), findsOneWidget);
    expect(find.text('Breakfast', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a queued edit meets a conflict: use mine', (tester) async {
    await open(tester, AppRoutes.syncQueue, queue: [edit()]);
    store.expenses[Seed.dinner] = store.expenses[Seed.dinner]!.copyWith(
      amount: 52000,
      version: 2,
    );
    await tapOn(tester, find.text('Send now'));
    expect(find.text('Someone else changed this expense'), findsOneWidget);
    expect(find.text('₹520'), findsOneWidget);
    await tapOn(tester, find.text('Use mine'));
    expect(find.textContaining('Sent'), findsWidgets);
    expect(store.expenses[Seed.dinner]!.amount, 55000);
  });

  testWidgets('signing out warns about the queue', (tester) async {
    await open(tester, AppRoutes.profile, queue: [edit()]);
    await tapOn(tester, find.text('Sign out'));
    expect(find.text('Sign out and lose the queue?'), findsOneWidget);
    await tapOn(tester, find.text('Sign out').last);
    expect(find.text('Sign in to TripLedger'), findsOneWidget);
  });

  testWidgets('name and settings are saved', (tester) async {
    await open(tester, AppRoutes.profile);
    await tapOn(tester, find.byTooltip('Edit name'));
    await tester.enterText(field('Name'), 'Kshitiz M');
    await tapOn(tester, find.text('Save name'));
    expect(find.text('Kshitiz M'), findsOneWidget);
    await tapOn(tester, find.text('Offer to save the place'));
    expect(store.accounts[Seed.kshitiz]!.user.preferences.askLocation, isFalse);
    await tapOn(tester, find.bySemanticsLabel('Add expense'));
    await settle(tester);
    expect(
      find.text('No place will be saved.', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('change password', (tester) async {
    await open(tester, AppRoutes.privacy);
    expect(find.text('Delete account', skipOffstage: false), findsNothing);
    await tapOn(tester, find.text('Change password'));
    await tester.enterText(field('Current password'), 'wrong');
    await tester.enterText(field('New password'), 'better-one');
    await tester.enterText(field('Repeat new password'), 'better-one');
    await tapOn(tester, find.text('Save new password'));
    expect(find.text('Your current password is not right.'), findsOneWidget);
    await tester.enterText(field('Current password'), Seed.password);
    await tapOn(tester, find.text('Save new password'));
    expect(find.text('Account and privacy'), findsOneWidget);
    expect(store.accounts[Seed.kshitiz]!.password, 'better-one');
  });
}
