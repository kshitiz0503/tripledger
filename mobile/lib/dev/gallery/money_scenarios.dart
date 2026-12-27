import '../../app/routes.dart';
import '../../core/config/feature_flags.dart';
import '../../features/balances/logic/balance_calculator.dart';
import '../../features/balances/data/models/balances.dart';
import '../../features/expenses/data/models/attachment.dart';
import '../../features/expenses/data/models/expense.dart';
import '../../features/expenses/data/models/expense_input.dart';
import '../../features/sync/logic/sync_queue.dart';
import '../fake_store.dart';
import '../seed.dart';
import 'expense_scenarios.dart';
import 'gallery_scenarios.dart';

final _settleRoute = AppRoutes.settleUp(
  Seed.manali,
  from: Seed.mohit,
  to: Seed.kshitiz,
  amount: 196000,
);

/// Screens of steps 7 and 8.
final moneyScenarios = [
  ScenarioGroup('Balances and reports', [
    ...loadStates('Balances', AppRoutes.balances),
    const Scenario(
      'Balances: with reminders (off)',
      AppRoutes.balances,
      openTrip: Seed.manali,
      flags: FeatureFlags.all(),
    ),
    const Scenario(
      'Balances: everyone settled',
      AppRoutes.balances,
      openTrip: Seed.goa,
    ),
    const Scenario(
      'Balances: no expenses',
      AppRoutes.balances,
      openTrip: Seed.manali,
      setUp: withoutExpenses,
    ),
    const Scenario(
      'Balances: with a dispute',
      AppRoutes.balances,
      openTrip: Seed.manali,
      setUp: withDispute,
    ),
    ...loadStates('Record repayment', _settleRoute),
    Scenario(
      'Record repayment: attach receipt (off)',
      _settleRoute,
      flags: const FeatureFlags.all(),
    ),
    Scenario(
      'Record repayment: not allowed',
      _settleRoute,
      signedInAs: Seed.aman,
    ),
    ...loadStates('Repayment history', AppRoutes.repayments(Seed.goa)),
    Scenario('Repayment history: empty', AppRoutes.repayments(Seed.manali)),
    Scenario(
      'Repayment history: one cancelled',
      AppRoutes.repayments(Seed.manali),
      setUp: _withRepayments,
    ),
    Scenario(
      'Repayment history: confirm and dispute (off)',
      AppRoutes.repayments(Seed.manali),
      setUp: _withRepayments,
      flags: const FeatureFlags.all(),
    ),
    ...loadStates('Reports', AppRoutes.tripReports(Seed.manali)),
    Scenario(
      'Reports: empty',
      AppRoutes.tripReports(Seed.manali),
      setUp: withoutExpenses,
    ),
  ]),
  ScenarioGroup('Notifications, map and queue', [
    ...loadStates('Notifications', AppRoutes.notifications),
    const Scenario(
      'Notifications: empty',
      AppRoutes.notifications,
      setUp: withoutExpenses,
    ),
    ...loadStates('Map', AppRoutes.tripMap(Seed.manali)),
    Scenario(
      'Map: a place chosen',
      AppRoutes.tripMap(Seed.manali, expenseId: Seed.hotel),
    ),
    Scenario(
      'Map: some without GPS',
      AppRoutes.tripMap(Seed.manali),
      setUp: _withoutSomeGps,
    ),
    Scenario(
      'Map: empty',
      AppRoutes.tripMap(Seed.manali),
      setUp: withoutExpenses,
    ),
    const Scenario('Queue: empty', AppRoutes.syncQueue),
    Scenario('Queue: every state', AppRoutes.syncQueue, queue: _queue()),
  ]),
  ScenarioGroup('Profile', [
    ...loadStates('Profile', AppRoutes.profile),
    ...loadStates('Account and privacy', AppRoutes.privacy),
    const Scenario(
      'Account and privacy: extra settings (off)',
      AppRoutes.privacy,
      flags: FeatureFlags.all(),
    ),
    const Scenario('Change password', AppRoutes.changePassword),
  ]),
];

void _withRepayments(FakeStore store) {
  seedSampleData(store);
  for (final (i, r) in planRepayments(
    store.balancesOf(Seed.manali),
  ).take(2).indexed) {
    store.addSettlement(
      Seed.manali,
      Settlement(
        id: 's$i',
        from: r.from,
        to: r.to,
        amount: r.amount,
        paymentMethod: PaymentMethod.upi,
        reference: 'UPI 48213',
        recordedBy: r.from,
        status: i == 0 ? SettlementStatus.recorded : SettlementStatus.cancelled,
        recordedAt: store.now().toUtc().subtract(Duration(minutes: 10 * i)),
        cancelReason: i == 0 ? null : 'Recorded by mistake',
      ),
    );
  }
}

void _withoutSomeGps(FakeStore store) {
  seedSampleData(store);
  store.expenses[Seed.petrol] = store.expenses[Seed.petrol]!.copyWith(
    location: const ExpenseLocation.none(),
  );
}

List<QueueItem> _queue() {
  const photo = LocalPhoto(
    path: 'asset:assets/sample/dinner.jpg',
    source: PhotoSource.camera,
    size: 48000,
  );
  final store = FakeStore()..load(seedSampleData);

  QueueItem item(
    String id,
    String title,
    int amount,
    QueueStatus status, {
    String? message,
    int photosSent = 0,
    int tries = 0,
  }) => QueueItem(
    id: id,
    tripId: Seed.manali,
    title: title,
    amount: amount,
    photos: const [photo, photo],
    uploaded: {},
    input: ExpenseInput(
      clientId: id,
      description: title,
      amount: amount,
      category: ExpenseCategory.food,
      paymentMethod: PaymentMethod.upi,
      paidBy: Seed.kshitiz,
      attachmentIds: const [],
      recordedAt: store.expenses[Seed.dinner]!.recordedAt,
      location: const ExpenseLocation.none(),
      split: SplitInput(
        method: SplitMethod.equal,
        participants: [for (final id in Seed.manaliPeople) SplitEntry(id)],
      ),
    ),
    status: status,
    message: message,
    photosSent: photosSent,
    tries: tries,
    finishedAt: store.expenses[Seed.dinner]!.recordedAt,
  );

  return [
    item('q1', 'Tea at Rohtang', 24000, QueueStatus.waiting),
    item('q2', 'Snow boots', 80000, QueueStatus.sending, photosSent: 1),
    item(
      'q3',
      'Taxi to Kullu',
      150000,
      QueueStatus.failed,
      message: 'The server had a problem. Try again in a moment.',
      tries: 1,
    ),
    item(
      'q4',
      'Lunch',
      64000,
      QueueStatus.refused,
      message: 'This person is no longer in the trip.',
    ),
    QueueItem(
      id: Seed.dinner,
      tripId: Seed.manali,
      title: 'Dinner',
      amount: 55000,
      photos: const [],
      uploaded: {},
      edit: const ExpenseEdit(version: 1, amount: 55000, reason: 'Dessert'),
      expenseId: Seed.dinner,
      status: QueueStatus.conflict,
      latest: store.expenses[Seed.dinner],
    ),
    item('q5', 'Entry tickets', 30000, QueueStatus.alreadySaved),
    item('q6', 'Breakfast', 60000, QueueStatus.done),
  ];
}
