import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../core/services/location_service.dart';
import '../../core/services/photo_service.dart';
import '../../features/expenses/data/models/expense.dart';
import '../../features/expenses/data/models/history_entry.dart';
import '../../features/expenses/logic/split_draft.dart';
import '../../features/expenses/ui/screens/capture_photo_screen.dart';
import '../../features/expenses/ui/screens/payer_screen.dart';
import '../../features/expenses/ui/screens/split_screen.dart';
import '../../features/expenses/ui/widgets/duplicate_sheet.dart';
import '../fake_services.dart';
import '../fake_store.dart';
import '../seed.dart';
import 'gallery_scenarios.dart';

const _names = {
  Seed.kshitiz: 'Kshitiz',
  Seed.sagar: 'Sagar',
  Seed.rahul: 'Rahul',
  Seed.aman: 'Aman',
  Seed.mohit: 'Mohit',
};

/// A store to take single objects from.
FakeStore _sample() => FakeStore()
  ..currentUserId = Seed.kshitiz
  ..load(seedSampleData);

Scenario _location(String name, FakeLocationService service) => Scenario(
  'Add expense: $name',
  AppRoutes.addExpense,
  openTrip: Seed.manali,
  location: service,
);

Scenario _split(String name, SplitMethod method) => Scenario.page(
  'Split: $name',
  () => SplitScreen(
    total: 50000,
    draft: SplitDraft.everyone(Seed.manaliPeople).withMethod(method, 50000),
    names: _names,
    myId: Seed.kshitiz,
  ),
);

final expenseScenarios = [
  ScenarioGroup('Add expense', [
    ...loadStates('Add expense', AppRoutes.addExpense),
    const Scenario('Add expense: choose a trip', AppRoutes.addExpense),
    const Scenario(
      'Add expense: no trips',
      AppRoutes.addExpense,
      setUp: addSampleAccounts,
    ),
    const Scenario(
      'Add expense: archived trip',
      AppRoutes.addExpense,
      openTrip: Seed.manali,
      setUp: withArchivedTrip,
    ),
    _location(
      'location found',
      const FakeLocationService(start: LocationAccess.granted),
    ),
    _location(
      'low accuracy',
      const FakeLocationService(
        start: LocationAccess.granted,
        fix: LocationFix(latitude: 32.25, longitude: 77.18, accuracyM: 420),
      ),
    ),
    _location(
      'location blocked',
      const FakeLocationService(start: LocationAccess.blocked),
    ),
    _location(
      'location off',
      const FakeLocationService(start: LocationAccess.off),
    ),
    _location(
      'location not found',
      const FakeLocationService(start: LocationAccess.granted, fix: null),
    ),
    const Scenario.page('Photo', CapturePhotoScreen.new),
    Scenario.page(
      'Photo: taken',
      () => CapturePhotoScreen(start: const FakePhotoService().result),
    ),
    Scenario.page(
      'Photo: access refused',
      () => const CapturePhotoScreen(start: PhotoRefused()),
      photos: const FakePhotoService(PhotoRefused()),
    ),
    Scenario.page(
      'Photo: could not be opened',
      () => const CapturePhotoScreen(start: PhotoFailed()),
    ),
    Scenario.page(
      'Payer',
      () => PayerScreen(
        members: _sample().members[Seed.manali]!,
        selected: Seed.sagar,
        myId: Seed.kshitiz,
      ),
    ),
    _split('equal', SplitMethod.equal),
    _split('amounts', SplitMethod.amount),
    _split('percent', SplitMethod.percent),
    Scenario.page(
      'Possible duplicate',
      () => Scaffold(
        body: SafeArea(
          child: DuplicateSheet([_sample().expenses[Seed.dinner]!]),
        ),
      ),
    ),
  ]),
  ScenarioGroup('Expenses', [
    ...loadStates('Timeline', AppRoutes.expenses),
    const Scenario(
      'Timeline: empty',
      AppRoutes.expenses,
      openTrip: Seed.manali,
      setUp: withoutExpenses,
    ),
    const Scenario(
      'Timeline: many expenses',
      AppRoutes.expenses,
      openTrip: Seed.manali,
      setUp: _withManyExpenses,
    ),
    ...loadStates('Expense: confirmed', AppRoutes.expense(Seed.dinner)),
    Scenario(
      'Expense: waiting for me to confirm',
      AppRoutes.expense(Seed.hotel),
    ),
    Scenario(
      'Expense: waiting for someone else',
      AppRoutes.expense(Seed.hotel),
      signedInAs: Seed.rahul,
    ),
    Scenario(
      'Expense: disputed, edited, with a comment',
      AppRoutes.expense(Seed.dinner),
      setUp: withDispute,
    ),
    Scenario(
      'Expense: deleted',
      AppRoutes.expense(Seed.dinner),
      setUp: _withDeleted,
    ),
    Scenario(
      'Expense: no actions allowed',
      AppRoutes.expense(Seed.dinner),
      signedInAs: Seed.mohit,
    ),
    ...loadStates('Edit expense', AppRoutes.editExpense(Seed.dinner)),
    Scenario(
      'Edit expense: not allowed',
      AppRoutes.editExpense(Seed.dinner),
      signedInAs: Seed.mohit,
    ),
    ...loadStates('Dispute', AppRoutes.disputeExpense(Seed.hotel)),
    Scenario(
      'Dispute: open',
      AppRoutes.disputeExpense(Seed.dinner),
      setUp: withDispute,
    ),
    ...loadStates('History', AppRoutes.expenseHistory(Seed.dinner)),
    Scenario(
      'History: every kind of entry',
      AppRoutes.expenseHistory(Seed.dinner),
      setUp: withDispute,
    ),
  ]),
];

void withDispute(FakeStore store) {
  seedSampleData(store);
  final dinner = store.expenses[Seed.dinner]!;
  final evening = dinner.recordedAt;
  store
    ..expenses[Seed.dinner] = dinner.copyWith(
      status: ExpenseStatus.disputed,
      isEdited: true,
      version: 4,
    )
    ..addHistory(
      Seed.dinner,
      HistoryAction.edited,
      actorId: Seed.kshitiz,
      at: evening.add(const Duration(minutes: 20)),
      changes: const [
        FieldChange(field: 'amount', from: 45000, to: 50000),
        FieldChange(field: 'paidBy', from: Seed.rahul, to: Seed.sagar),
      ],
      reason: 'Forgot the soft drinks',
    )
    ..addHistory(
      Seed.dinner,
      HistoryAction.commented,
      actorId: Seed.aman,
      at: evening.add(const Duration(minutes: 25)),
      comment: 'Bill photo is a bit blurred',
    )
    ..addHistory(
      Seed.dinner,
      HistoryAction.disputed,
      actorId: Seed.mohit,
      at: evening.add(const Duration(minutes: 30)),
      changes: const [
        FieldChange(field: 'status', from: 'confirmed', to: 'disputed'),
      ],
      reason: 'wrong_amount',
      comment: 'The bill was 450',
    );
}

void _withDeleted(FakeStore store) {
  seedSampleData(store);
  store
    ..expenses[Seed.dinner] = store.expenses[Seed.dinner]!.copyWith(
      deletedAt: store.now().toUtc(),
    )
    ..addHistory(
      Seed.dinner,
      HistoryAction.deleted,
      actorId: Seed.kshitiz,
      reason: 'Entered twice',
    );
}

/// More than one page, over several days.
void _withManyExpenses(FakeStore store) {
  seedSampleData(store);
  final petrol = store.expenses[Seed.petrol]!;
  for (var i = 0; i < 30; i++) {
    final json = petrol.toJson()
      ..['id'] = 'many-$i'
      ..['description'] = 'Toll ${i + 1}'
      ..['recordedAt'] = petrol.recordedAt
          .subtract(Duration(hours: i * 5))
          .toIso8601String();
    store.expenses['many-$i'] = Expense.fromJson(json);
  }
}
