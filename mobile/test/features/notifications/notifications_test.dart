import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/app.dart';
import 'package:tripledger/app/data_source.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/core/data/clock.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/auth/data/models/user.dart';
import 'package:tripledger/features/auth/logic/session_controller.dart';
import 'package:tripledger/features/balances/data/fake_balance_repository.dart';
import 'package:tripledger/features/balances/data/models/balances.dart';
import 'package:tripledger/features/expenses/data/fake_expense_repository.dart';
import 'package:tripledger/features/expenses/data/models/attachment.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/expenses/data/models/expense_input.dart';
import 'package:tripledger/features/members/data/fake_member_repository.dart';
import 'package:tripledger/features/members/data/models/member.dart';
import 'package:tripledger/features/notifications/data/fake_notification_repository.dart';
import 'package:tripledger/features/notifications/data/models/app_notification.dart';
import 'package:tripledger/features/notifications/logic/notification_watcher.dart';
import 'package:tripledger/features/notifications/notification_strings.dart';
import 'package:tripledger/features/trips/data/fake_trip_repository.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeStore store;

  Future<void> open(WidgetTester tester, String path) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(
      tester,
      Scenario('', path, setUp: (s) => seedSampleData(store = s)),
    );
  }

  /// The whole app, as `main.dart` starts it, on Home.
  Future<void> openApp(WidgetTester tester) async {
    setPhone(tester, const Size(390, 844));
    store = FakeStore(now: testNow, delay: Duration.zero)
      ..load(seedSampleData)
      ..currentUserId = Seed.kshitiz;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...fakeOverrides(store),
          clockProvider.overrideWithValue(testNow),
          initialSessionProvider.overrideWithValue(
            AuthSession(
              user: store.accounts[Seed.kshitiz]!.user,
              accessToken: '',
              refreshToken: '',
            ),
          ),
        ],
        child: const TripLedgerApp(),
      ),
    );
    await settle(tester);
  }

  /// Something [userId] does on their own phone.
  Future<T> as<T>(String userId, Future<T> Function() action) async {
    final me = store.currentUserId;
    store.currentUserId = userId;
    try {
      return await action();
    } finally {
      store.currentUserId = me;
    }
  }

  Future<Expense> add(String paidBy, {List<String>? split}) async {
    final expenses = FakeExpenseRepository(store);
    final photo = await expenses.uploadPhoto(
      Seed.manali,
      const LocalPhoto(
        path: 'asset:assets/sample/dinner.jpg',
        source: PhotoSource.camera,
        size: 1,
      ),
    );
    return expenses.create(
      Seed.manali,
      ExpenseInput(
        clientId: store.newId(),
        description: 'Tea',
        amount: 10000,
        category: ExpenseCategory.food,
        paymentMethod: PaymentMethod.cash,
        paidBy: paidBy,
        attachmentIds: [photo.id],
        recordedAt: testNow(),
        location: const ExpenseLocation.none(),
        split: SplitInput(
          method: SplitMethod.equal,
          participants: [
            for (final id in split ?? [Seed.kshitiz, Seed.sagar])
              SplitEntry(id),
          ],
        ),
      ),
    );
  }

  group('who is told', () {
    setUp(() {
      store = FakeStore(now: testNow, delay: Duration.zero)
        ..load(seedSampleData)
        ..notifications.clear()
        ..currentUserId = Seed.sagar;
    });

    Map<String, String> told() => {
      for (final MapEntry(:key, :value) in store.notifications.entries)
        key: value.map(NotificationStrings.messageOf).join('|'),
    };

    test('a new expense: every member, with their own share', () async {
      await add(Seed.sagar);
      expect(told(), {
        Seed.kshitiz: 'Sagar added Tea, ₹100. Your share is ₹50.',
        for (final id in [Seed.rahul, Seed.aman, Seed.mohit])
          id: 'Sagar added Tea, ₹100. You are not in this split.',
      });
    });

    test('a payer outside the split is told once', () async {
      await add(Seed.rahul);
      expect(told()[Seed.rahul], startsWith('Sagar '));
      expect(store.notifications[Seed.rahul], hasLength(1));
      expect(store.notifications[Seed.rahul]!.single.data.isPayer, isTrue);
    });

    test('a muted trip only lets important ones through', () async {
      await as(
        Seed.kshitiz,
        () => FakeTripRepository(store).setMuted(Seed.manali, muted: true),
      );
      final tea = await add(Seed.sagar);
      expect(store.notifications[Seed.kshitiz], isNull);
      expect(store.notifications[Seed.rahul], hasLength(1));
      await FakeExpenseRepository(store).delete(tea.id, reason: 'Wrong');
      expect(store.notifications[Seed.kshitiz], isNull);
    });

    test('repayments, roles and leaving', () async {
      final balances = FakeBalanceRepository(store);
      final paid = await balances.record(
        Seed.manali,
        SettlementInput(
          clientId: 'x',
          from: Seed.sagar,
          to: Seed.kshitiz,
          amount: 86000,
          paymentMethod: PaymentMethod.upi,
        ),
      );
      await balances.cancel(paid.id, reason: 'Twice');
      final members = FakeMemberRepository(store);
      store.currentUserId = Seed.kshitiz;
      await members.changeRole(Seed.manali, Seed.aman, MemberRole.admin);
      await members.remove(Seed.manali, Seed.mohit);
      await as(Seed.rahul, () => members.remove(Seed.manali, Seed.rahul));
      const trip = 'Manali Trip 2026';
      expect(told(), {
        Seed.kshitiz:
            'Sagar recorded a ₹860 repayment.|'
            'Sagar cancelled a ₹860 repayment.|Rahul left $trip.',
        Seed.aman: 'Kshitiz made you an admin of $trip.|Rahul left $trip.',
        Seed.mohit: 'Kshitiz removed you from $trip.',
      });
    });
  });

  testWidgets('the bell and the screen follow what others do', (tester) async {
    await openApp(tester);
    expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
    expect(find.text('₹9,800'), findsOneWidget);

    await tester.runAsync(() => as(Seed.sagar, () => add(Seed.sagar)));
    await settle(tester);
    expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
    await tester.pump(NotificationWatcher.interval);
    await settle(tester);
    expect(find.byTooltip('Notifications, 3 unread'), findsOneWidget);
    expect(find.text('₹9,900'), findsOneWidget);
  });

  testWidgets('losing the connection leaves the screen as it is', (
    tester,
  ) async {
    await openApp(tester);
    store.mode = FakeMode.offline;
    await tester.pump(NotificationWatcher.interval);
    await settle(tester);
    expect(find.text('₹9,800'), findsOneWidget);
    expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);
  });

  testWidgets('coming back to the app checks at once', (tester) async {
    await openApp(tester);
    final binding = tester.binding;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await tester.runAsync(() => as(Seed.sagar, () => add(Seed.sagar)));
    await tester.pump(NotificationWatcher.interval * 2);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(find.byTooltip('Notifications, 3 unread'), findsOneWidget);
  });

  testWidgets('a trip can be muted', (tester) async {
    await open(tester, AppRoutes.tripSettings(Seed.manali));
    await tapOn(tester, find.text('Mute this trip'));
    expect(store.muted[Seed.kshitiz], {Seed.manali});
    await tapOn(tester, find.text('Mute this trip'));
    expect(store.muted[Seed.kshitiz], isEmpty);
  });

  testWidgets('being removed from a trip opens nothing', (tester) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(
      tester,
      Scenario(
        '',
        AppRoutes.home,
        setUp: (s) {
          seedSampleData(store = s);
          s.notifications[Seed.kshitiz]!.add(
            AppNotification(
              id: 'gone',
              type: NotificationType.memberRemoved,
              message: '',
              tripId: 'missing',
              tripName: 'Old trip',
              actor: s.person(Seed.rahul),
              createdAt: testNow().toUtc(),
            ),
          );
        },
      ),
    );
    await tapOn(tester, find.byTooltip('Notifications, 3 unread'));
    await tapOn(tester, find.text('Rahul removed you from Old trip.'));
    expect(find.text('Rahul removed you from Old trip.'), findsOneWidget);
    final unread = await tester.runAsync(
      () => FakeNotificationRepository(store).unreadCount(),
    );
    expect(unread, 2);
  });

  test('an unknown type shows the sentence from the server', () {
    final item = AppNotification.fromJson({
      'id': '1',
      'type': 'something_new',
      'message': 'Something new happened.',
      'tripId': 't',
      'tripName': 'Goa',
      'actor': {'id': 'a', 'name': 'Asha'},
      'createdAt': '2026-12-26T04:01:00.000Z',
    });
    expect(NotificationStrings.messageOf(item), 'Something new happened.');
  });
}
