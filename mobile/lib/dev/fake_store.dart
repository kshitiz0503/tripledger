import 'package:uuid/uuid.dart';

import '../core/errors/app_exception.dart';
import '../core/models/cover_photo.dart';
import '../core/models/person_ref.dart';
import '../features/auth/data/models/user.dart';
import '../features/balances/data/models/balances.dart';
import '../features/balances/logic/balance_calculator.dart';
import '../features/expenses/data/models/attachment.dart';
import '../features/expenses/data/models/expense.dart';
import '../features/expenses/data/models/history_entry.dart';
import '../features/members/data/models/invite.dart';
import '../features/members/data/models/member.dart';
import '../features/members/logic/permissions.dart';
import '../features/notifications/data/models/app_notification.dart';
import '../features/trips/data/models/trip.dart';

/// How the fake server answers. The gallery uses these to show each state.
enum FakeMode { normal, offline, failing, hanging }

class FakeAccount {
  FakeAccount(this.user, this.password);
  User user;
  String password;
}

/// A one-time sign-in code, with the rules in API.md.
class FakeLoginCode {
  FakeLoginCode({required this.userId, required this.sentAt});

  /// No email is really sent, so the code is always this one.
  static const digits = '042137';

  final String userId;
  final DateTime sentAt;
  int wrongGuesses = 0;
}

class FakeTrip {
  FakeTrip({required this.id, required this.input, required this.createdAt});
  final String id;
  TripInput input;
  final DateTime createdAt;
  DateTime? archivedAt;

  /// Attachment id.
  String? coverId;
}

class FakeInvite {
  FakeInvite(this.invite, {required this.tripId, required this.createdBy});
  final Invite invite;
  final String tripId;
  final String createdBy;
  bool revoked = false;
}

class FakePhoto {
  FakePhoto(this.attachment, {required this.tripId, required this.url});
  final Attachment attachment;
  final String tripId;
  final String url;
}

/// The one in-memory "database" behind every fake repository.
class FakeStore {
  FakeStore({
    DateTime Function()? now,
    this.delay = const Duration(milliseconds: 350),
  }) : now = now ?? DateTime.now;

  final DateTime Function() now;

  /// Wait before each answer, so loading states can be seen. Zero in tests.
  Duration delay;
  FakeMode mode = FakeMode.normal;

  String? currentUserId;
  String? resetToken;
  String? resetUserId;
  FakeLoginCode? loginCode;

  final accounts = <String, FakeAccount>{};
  final trips = <String, FakeTrip>{};
  final members = <String, List<Member>>{};
  final invites = <String, FakeInvite>{};
  final photos = <String, FakePhoto>{};
  final expenses = <String, Expense>{};
  final history = <String, List<HistoryEntry>>{};
  final settlements = <String, Settlement>{};

  /// Trip id by settlement id.
  final settlementTrips = <String, String>{};
  final settlementClientIds = <String, String>{};

  /// Notifications by user id, oldest first.
  final notifications = <String, List<AppNotification>>{};

  /// Trip ids each person has muted.
  final muted = <String, Set<String>>{};

  /// Fills the store, in a chain of `..` calls.
  void load(void Function(FakeStore store) data) => data(this);

  static const _uuid = Uuid();
  String newId() => _uuid.v4();

  /// Runs one "request" with the current delay and failure mode.
  Future<T> run<T>(T Function() body) async {
    if (mode == FakeMode.hanging) return Future.any(const []);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    switch (mode) {
      case FakeMode.offline:
        throw const AppException.offline();
      case FakeMode.failing:
        throw const AppException(
          ErrorCode.server,
          'The server had a problem. Try again in a moment.',
        );
      case FakeMode.normal || FakeMode.hanging:
        return body();
    }
  }

  // ---- people

  String get me =>
      currentUserId ??
      (throw const AppException(
        ErrorCode.unauthenticated,
        'Your session has ended. Log in again.',
      ));

  PersonRef person(String id) =>
      PersonRef(id: id, name: accounts[id]!.user.name);

  // ---- trips

  FakeTrip trip(String tripId) => trips[tripId] ?? (throw notFound('Trip'));

  Member? memberOf(String tripId, String userId) => (members[tripId] ?? [])
      .where((member) => member.userId == userId)
      .firstOrNull;

  /// The caller's membership. A trip looks missing to anyone who is not in it.
  Member access(String tripId) {
    final member = memberOf(tripId, me);
    if (member == null || !member.isActive) throw notFound('Trip');
    return member;
  }

  TripPermissions permissions(String tripId) => TripPermissions(
    userId: me,
    isAdmin: access(tripId).isAdmin,
    isArchived: trip(tripId).archivedAt != null,
  );

  void requireAdmin(String tripId) {
    if (!permissions(tripId).canManageTrip) throw forbidden();
  }

  TripStatus statusOf(FakeTrip trip) {
    if (trip.archivedAt != null) return TripStatus.archived;
    final now = this.now();
    final today = DateTime(now.year, now.month, now.day);
    return trip.input.endDate.isBefore(today)
        ? TripStatus.past
        : TripStatus.active;
  }

  List<Expense> expensesOf(String tripId, {bool withDeleted = false}) => [
    for (final expense in expenses.values)
      if (expense.tripId == tripId && (withDeleted || !expense.isDeleted))
        expense,
  ]..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));

  List<MemberBalance> balancesOf(String tripId) => calculateBalances(
    people: [
      for (final member in members[tripId]!)
        PersonRef(id: member.userId, name: member.name),
    ],
    expenses: expensesOf(tripId),
    settlements: settlementsOf(tripId),
  );

  Iterable<Settlement> settlementsOf(String tripId) =>
      settlements.values.where((s) => settlementTrips[s.id] == tripId);

  void addSettlement(String tripId, Settlement settlement) {
    settlements[settlement.id] = settlement;
    settlementTrips[settlement.id] = tripId;
  }

  TripSummary summary(String tripId) {
    final trip = this.trip(tripId);
    final spent = expensesOf(tripId);
    return TripSummary(
      id: tripId,
      name: trip.input.name,
      destination: trip.input.destination,
      startDate: trip.input.startDate,
      endDate: trip.input.endDate,
      status: statusOf(trip),
      memberCount: members[tripId]!.where((m) => m.isActive).length,
      expenseCount: spent.length,
      totalSpent: spent.fold(0, (total, e) => total + e.amount),
      cover: coverOf(tripId),
    );
  }

  CoverPhoto? coverOf(String tripId) {
    final id = trip(tripId).coverId;
    return id == null
        ? null
        : CoverPhoto(
            id: id,
            url: photos[id]!.url,
            expiresAt: now().toUtc().add(const Duration(minutes: 10)),
          );
  }

  TripDetail detail(String tripId) {
    final role = access(tripId).role;
    final row = summary(tripId);
    final trip = this.trip(tripId);
    return TripDetail(
      id: row.id,
      name: row.name,
      destination: row.destination,
      startDate: row.startDate,
      endDate: row.endDate,
      status: row.status,
      memberCount: row.memberCount,
      expenseCount: row.expenseCount,
      totalSpent: row.totalSpent,
      cover: row.cover,
      currency: trip.input.currency ?? 'INR',
      requirePayerConfirmation: trip.input.requirePayerConfirmation,
      myRole: role,
      myNet: balancesOf(tripId).firstWhere((b) => b.userId == me).net,
      muted: muted[me]?.contains(tripId) ?? false,
      members: List.of(members[tripId]!),
      latestExpenses: expensesOf(tripId).take(3).toList(),
    );
  }

  FakeInvite addInvite(String tripId, String code, {String? createdBy}) =>
      invites[code] = FakeInvite(
        Invite(
          id: newId(),
          code: code,
          url: 'https://tripledger.example/join/$code',
          expiresAt: now().toUtc().add(const Duration(days: 7)),
          uses: 0,
          maxUses: 20,
        ),
        tripId: tripId,
        createdBy: createdBy ?? members[tripId]!.first.userId,
      );

  // ---- expenses

  Expense expense(String expenseId) {
    final expense = expenses[expenseId] ?? (throw notFound('Expense'));
    access(expense.tripId);
    return expense;
  }

  void addHistory(
    String expenseId,
    HistoryAction action, {
    String? actorId,
    DateTime? at,
    List<FieldChange> changes = const [],
    String? reason,
    String? comment,
  }) => history
      .putIfAbsent(expenseId, () => [])
      .add(
        HistoryEntry(
          id: newId(),
          action: action,
          actor: person(actorId ?? me),
          changes: changes,
          reason: reason,
          comment: comment,
          createdAt: (at ?? now()).toUtc(),
        ),
      );

  Iterable<String> activeIds(String tripId, {bool adminsOnly = false}) => [
    for (final m in members[tripId]!)
      if (m.isActive && (m.isAdmin || !adminsOnly)) m.userId,
  ];

  /// Follows the rules in API.md 3.8. Nobody is notified about their own action,
  /// and only an [urgent] one reaches somebody who muted the trip.
  void notify(
    Iterable<String> userIds,
    NotificationType type, {
    required String tripId,
    NotificationData Function(String userId)? data,
    bool Function(NotificationData data)? urgent,
    String? expenseId,
    String? settlementId,
  }) {
    final active = activeIds(tripId);
    for (final userId in userIds.toSet().where((id) => id != me)) {
      final removed = type == NotificationType.memberRemoved;
      if (!removed && !active.contains(userId)) continue;
      final details = data?.call(userId) ?? const NotificationData();
      final silent = muted[userId]?.contains(tripId) ?? false;
      if (silent && !removed && !(urgent?.call(details) ?? false)) continue;
      notifications
          .putIfAbsent(userId, () => [])
          .add(
            AppNotification(
              id: newId(),
              type: type,
              message: '',
              tripId: tripId,
              tripName: trip(tripId).input.name,
              actor: person(me),
              data: details,
              expenseId: expenseId,
              settlementId: settlementId,
              createdAt: now().toUtc(),
            ),
          );
    }
  }

  // ---- errors

  static AppException notFound(String what) =>
      AppException(ErrorCode.notFound, '$what not found.');

  static AppException forbidden() => const AppException(
    ErrorCode.forbidden,
    'You do not have permission to do this.',
  );

  static AppException invalid(String field, String message) =>
      AppException(ErrorCode.validation, message, fields: {field: message});
}
