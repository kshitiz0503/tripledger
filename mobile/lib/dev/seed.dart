import '../core/models/person_ref.dart';
import '../features/auth/data/models/user.dart';
import '../features/balances/data/models/balances.dart';
import '../features/expenses/data/models/attachment.dart';
import '../features/expenses/data/models/expense.dart';
import '../features/expenses/data/models/expense_input.dart';
import '../features/expenses/data/models/history_entry.dart';
import '../features/expenses/logic/split_calculator.dart';
import '../features/members/data/models/member.dart';
import '../features/notifications/data/models/app_notification.dart';
import '../features/trips/data/models/trip.dart';
import 'fake_store.dart';

/// Ids and login details of the sample data.
abstract final class Seed {
  static const kshitiz = '665f00000000000000000001';
  static const sagar = '665f00000000000000000002';
  static const rahul = '665f00000000000000000003';
  static const aman = '665f00000000000000000004';
  static const mohit = '665f00000000000000000005';
  static const manaliPeople = [kshitiz, sagar, rahul, aman, mohit];

  static const manali = '666000000000000000000010';
  static const goa = '666000000000000000000011';

  static const hotel = '666300000000000000000001';
  static const breakfast = '666300000000000000000002';
  static const petrol = '666300000000000000000003';
  static const paragliding = '666300000000000000000004';
  static const dinner = '666300000000000000000005';

  /// Every sample account uses this password: `kshitiz@example.com`,
  /// `sagar@example.com` and so on.
  static const password = 'travel123';
}

/// Indian time, whatever time zone this phone or computer is in.
DateTime _ist(int month, int day, int hour, int minute) => DateTime.utc(
  2026,
  month,
  day,
  hour,
  minute,
).subtract(const Duration(hours: 5, minutes: 30));

void addSampleAccounts(FakeStore store) {
  const names = {
    Seed.kshitiz: 'Kshitiz',
    Seed.sagar: 'Sagar',
    Seed.rahul: 'Rahul',
    Seed.aman: 'Aman',
    Seed.mohit: 'Mohit',
  };
  for (final MapEntry(key: id, value: name) in names.entries) {
    store.accounts[id] = FakeAccount(
      User(id: id, name: name, email: '${name.toLowerCase()}@example.com'),
      Seed.password,
    );
  }
}

/// The Manali and Goa trips from the wireframe.
void seedSampleData(FakeStore store) {
  addSampleAccounts(store);
  _trip(
    store,
    id: Seed.manali,
    name: 'Manali Trip 2026',
    destination: 'Manali, Himachal Pradesh',
    start: DateTime(2026, 12, 26),
    end: DateTime(2026, 12, 29),
    people: Seed.manaliPeople,
    joined: _ist(12, 20, 18, 0),
  );
  _trip(
    store,
    id: Seed.goa,
    name: 'Goa Trip',
    destination: 'Goa',
    start: DateTime(2026, 11, 14),
    end: DateTime(2026, 11, 16),
    people: const [Seed.kshitiz, Seed.sagar, Seed.rahul],
    joined: _ist(11, 10, 18, 0),
  );
  _manaliExpenses(store);
  _goaExpenses(store);
  _notifications(store);
}

void _trip(
  FakeStore store, {
  required String id,
  required String name,
  required String destination,
  required DateTime start,
  required DateTime end,
  required List<String> people,
  required DateTime joined,
}) {
  store.trips[id] = FakeTrip(
    id: id,
    createdAt: joined,
    input: TripInput(
      name: name,
      destination: destination,
      startDate: start,
      endDate: end,
      requirePayerConfirmation: true,
      currency: 'INR',
    ),
  );
  store.members[id] = [
    for (final (i, userId) in people.indexed)
      Member(
        userId: userId,
        name: store.person(userId).name,
        role: i == 0 ? MemberRole.admin : MemberRole.member,
        status: MemberStatus.active,
        joinedAt: joined.add(Duration(minutes: i)),
      ),
  ];
}

void _manaliExpenses(FakeStore store) {
  void add(
    String id,
    String description,
    int amount,
    ExpenseCategory category,
    PaymentMethod method, {
    required String paidBy,
    required String addedBy,
    required DateTime at,
    required ExpenseLocation location,
    ExpenseStatus status = ExpenseStatus.confirmed,
    PhotoSource source = PhotoSource.camera,
  }) => _expense(
    store,
    id: id,
    tripId: Seed.manali,
    description: description,
    amount: amount,
    category: category,
    method: method,
    paidBy: paidBy,
    addedBy: addedBy,
    people: Seed.manaliPeople,
    at: at,
    location: location,
    status: status,
    source: source,
  );

  add(
    Seed.hotel,
    'Hotel booking',
    500000,
    ExpenseCategory.stay,
    PaymentMethod.card,
    paidBy: Seed.kshitiz,
    addedBy: Seed.rahul,
    at: _ist(12, 26, 9, 30),
    location: _gps(32.2396, 77.1887, 18, 'Mall Road, Manali'),
    status: ExpenseStatus.pending,
  );
  add(
    Seed.breakfast,
    'Breakfast',
    60000,
    ExpenseCategory.food,
    PaymentMethod.upi,
    paidBy: Seed.sagar,
    addedBy: Seed.sagar,
    at: _ist(12, 26, 11, 15),
    location: _gps(32.2432, 77.1892, 10, 'Mall Road, Manali'),
  );
  add(
    Seed.petrol,
    'Petrol',
    120000,
    ExpenseCategory.travel,
    PaymentMethod.card,
    paidBy: Seed.rahul,
    addedBy: Seed.rahul,
    at: _ist(12, 26, 13, 30),
    location: _gps(31.9579, 77.1095, 15, 'Kullu'),
    source: PhotoSource.gallery,
  );
  add(
    Seed.paragliding,
    'Paragliding',
    250000,
    ExpenseCategory.activities,
    PaymentMethod.cash,
    paidBy: Seed.aman,
    addedBy: Seed.aman,
    at: _ist(12, 26, 16, 0),
    location: _gps(32.3166, 77.1571, 20, 'Solang Valley'),
  );
  add(
    Seed.dinner,
    'Dinner',
    50000,
    ExpenseCategory.food,
    PaymentMethod.upi,
    paidBy: Seed.sagar,
    addedBy: Seed.kshitiz,
    at: _ist(12, 26, 20, 42),
    location: _gps(32.2530, 77.1780, 12, 'Old Manali'),
  );
  // Kshitiz recorded this for Sagar, so Sagar had to confirm it.
  store.addHistory(
    Seed.dinner,
    HistoryAction.confirmed,
    actorId: Seed.sagar,
    at: _ist(12, 26, 20, 55),
    changes: const [
      FieldChange(field: 'status', from: 'pending', to: 'confirmed'),
    ],
  );
}

void _goaExpenses(FakeStore store) {
  const people = [Seed.kshitiz, Seed.sagar, Seed.rahul];
  void add(
    String id,
    String description,
    int amount,
    ExpenseCategory category,
    PaymentMethod method,
    String paidBy,
    DateTime at,
    ExpenseLocation location,
  ) => _expense(
    store,
    id: id,
    tripId: Seed.goa,
    description: description,
    amount: amount,
    category: category,
    method: method,
    paidBy: paidBy,
    addedBy: paidBy,
    people: people,
    at: at,
    location: location,
  );

  add(
    '666300000000000000000011',
    'Beach lunch',
    180000,
    ExpenseCategory.food,
    PaymentMethod.card,
    Seed.kshitiz,
    _ist(11, 14, 13, 45),
    _gps(15.5440, 73.7550, 11, 'Calangute'),
  );
  add(
    '666300000000000000000012',
    'Scooter rental',
    120000,
    ExpenseCategory.travel,
    PaymentMethod.upi,
    Seed.sagar,
    _ist(11, 15, 10, 20),
    _gps(15.5439, 73.7553, 16, 'Calangute'),
  );
  add(
    '666300000000000000000013',
    'Ferry tickets',
    30000,
    ExpenseCategory.travel,
    PaymentMethod.cash,
    Seed.rahul,
    _ist(11, 15, 17, 10),
    _gps(15.4909, 73.8278, 14, 'Panaji'),
  );
  for (final (i, to, amount) in [
    (1, Seed.kshitiz, 70000),
    (2, Seed.sagar, 10000),
  ]) {
    final id = '66670000000000000000000$i';
    store.addSettlement(
      Seed.goa,
      Settlement(
        id: id,
        from: store.person(Seed.rahul),
        to: store.person(to),
        amount: amount,
        paymentMethod: PaymentMethod.upi,
        recordedBy: store.person(Seed.rahul),
        status: SettlementStatus.recorded,
        recordedAt: _ist(11, 17, 11, i),
      ),
    );
  }
}

ExpenseLocation _gps(double lat, double lng, double accuracy, String address) =>
    ExpenseLocation(
      source: LocationSource.gps,
      latitude: lat,
      longitude: lng,
      accuracyM: accuracy,
      address: address,
    );

void _expense(
  FakeStore store, {
  required String id,
  required String tripId,
  required String description,
  required int amount,
  required ExpenseCategory category,
  required PaymentMethod method,
  required String paidBy,
  required String addedBy,
  required List<String> people,
  required DateTime at,
  required ExpenseLocation location,
  ExpenseStatus status = ExpenseStatus.confirmed,
  PhotoSource source = PhotoSource.camera,
}) {
  final photoId = 'photo-$id';
  store.photos[photoId] = FakePhoto(
    Attachment(
      id: photoId,
      source: source,
      mimeType: 'image/jpeg',
      size: 60000,
      uploadedAt: at,
    ),
    tripId: tripId,
    url:
        'asset:assets/sample/'
        '${description.toLowerCase().replaceAll(' ', '_')}.jpg',
  );
  final shares = calculateShares(
    amount,
    SplitInput(
      method: SplitMethod.equal,
      participants: [for (final person in people) SplitEntry(person)],
    ),
  );
  final PersonRef recorder = store.person(addedBy);
  store.expenses[id] = Expense(
    id: id,
    tripId: tripId,
    clientId: 'seed-$id',
    description: description,
    amount: amount,
    currency: 'INR',
    category: category,
    paymentMethod: method,
    paidBy: store.person(paidBy),
    addedBy: recorder,
    status: status,
    isEdited: false,
    version: 1,
    attachments: [AttachmentRef(id: photoId, source: source)],
    location: location,
    split: ExpenseSplit(
      method: SplitMethod.equal,
      participants: [
        for (final (i, person) in people.indexed)
          SplitShare(
            userId: person,
            name: store.person(person).name,
            share: shares[i],
          ),
      ],
    ),
    recordedAt: at,
    serverCreatedAt: at.add(const Duration(seconds: 2)),
  );
  store.addHistory(id, HistoryAction.created, actorId: addedBy, at: at);
}

void _notifications(FakeStore store) {
  void add(
    String id,
    NotificationType type,
    String expenseId,
    DateTime at, {
    required String by,
    bool unread = false,
  }) {
    final expense = store.expenses[expenseId]!;
    final isPayer = expense.paidBy.id == Seed.kshitiz;
    store.notifications
        .putIfAbsent(Seed.kshitiz, () => [])
        .add(
          AppNotification(
            id: id,
            type: type,
            message: '',
            tripId: Seed.manali,
            tripName: store.trip(Seed.manali).input.name,
            actor: store.person(by),
            data: NotificationData(
              description: expense.description,
              amount: expense.amount,
              share: expense.split.participants
                  .firstWhere((p) => p.userId == Seed.kshitiz)
                  .share,
              isPayer: isPayer,
              needsConfirmation:
                  isPayer && type == NotificationType.expenseAdded,
            ),
            expenseId: expenseId,
            createdAt: at,
            readAt: unread ? null : at,
          ),
        );
  }

  add(
    'n1',
    NotificationType.expenseAdded,
    Seed.hotel,
    _ist(12, 26, 9, 31),
    by: Seed.rahul,
    unread: true,
  );
  add(
    'n2',
    NotificationType.expenseAdded,
    Seed.petrol,
    _ist(12, 26, 13, 31),
    by: Seed.rahul,
  );
  add(
    'n3',
    NotificationType.expenseAdded,
    Seed.paragliding,
    _ist(12, 26, 16, 1),
    by: Seed.aman,
  );
  add(
    'n4',
    NotificationType.expenseConfirmed,
    Seed.dinner,
    _ist(12, 26, 20, 55),
    by: Seed.sagar,
    unread: true,
  );
}
