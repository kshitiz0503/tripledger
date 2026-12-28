import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/core/errors/app_exception.dart';
import 'package:tripledger/core/network/api_client.dart';
import 'package:tripledger/core/network/session_store.dart';
import 'package:tripledger/features/auth/data/api_auth_repository.dart';
import 'package:tripledger/features/auth/data/models/user.dart';
import 'package:tripledger/features/balances/data/api_balance_repository.dart';
import 'package:tripledger/features/balances/data/models/balances.dart';
import 'package:tripledger/features/expenses/data/api_expense_repository.dart';
import 'package:tripledger/features/expenses/data/models/attachment.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/expenses/data/models/expense_input.dart';
import 'package:tripledger/features/expenses/data/models/expense_query.dart';
import 'package:tripledger/features/expenses/data/models/history_entry.dart';
import 'package:tripledger/features/map/data/api_map_repository.dart';
import 'package:tripledger/features/members/data/api_member_repository.dart';
import 'package:tripledger/features/members/data/models/member.dart';
import 'package:tripledger/features/notifications/data/api_notification_repository.dart';
import 'package:tripledger/features/notifications/data/models/app_notification.dart';
import 'package:tripledger/features/notifications/notification_strings.dart';
import 'package:tripledger/features/profile/data/api_profile_repository.dart';
import 'package:tripledger/features/reports/data/api_report_repository.dart';
import 'package:tripledger/features/trips/data/api_trip_repository.dart';
import 'package:tripledger/features/trips/data/models/trip.dart';
import 'package:uuid/uuid.dart';

import '../emailed_code.dart';

/// Runs the app's repositories against a real, seeded backend. Skipped unless
/// BACKEND_URL is set. It writes data, so use a test database.
///
/// `BACKEND_URL=http://127.0.0.1:5055/api/v1 flutter test test/live`
final _url = Platform.environment['BACKEND_URL'];

/// The backend's EMAIL_OUTBOX_DIR, where `EMAIL_DRIVER=file` writes messages.
final _outbox = Platform.environment['OUTBOX'];

class _Memory implements SecureValue {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String? value) async => this.value = value;
}

/// One phone.
class _Phone {
  late final api = ApiClient(baseUrl: _url!, sessions: SessionStore(_Memory()));
  late final auth = ApiAuthRepository(api);
  late final profile = ApiProfileRepository(api);
  late final trips = ApiTripRepository(api, now: DateTime.now);
  late final members = ApiMemberRepository(api);
  late final expenses = ApiExpenseRepository(api, now: DateTime.now);
  late final balances = ApiBalanceRepository(api);
  late final reports = ApiReportRepository(api);
  late final notifications = ApiNotificationRepository(api);

  Future<User> register(String name) async => (await auth.register(
    name: name,
    password: 'long-enough',
    email: '${const Uuid().v4()}@example.com',
  )).user;
}

Matcher _fails(ErrorCode code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

const _photo = LocalPhoto(
  path: 'assets/sample/dinner.jpg',
  source: PhotoSource.camera,
  size: 20000,
);

void main() {
  group(
    'real backend',
    skip: _url == null ? 'BACKEND_URL is not set' : null,
    () {
      test(
        'signs in with an emailed code',
        skip: _outbox == null ? 'OUTBOX is not set' : null,
        () async {
          final phone = _Phone();
          final email = (await phone.register('Asha')).email!;
          await phone.auth.requestLoginCode(email);
          final code = emailedCode(_outbox!, email);
          final wrong = code == '000000' ? '000001' : '000000';
          Future<AuthSession> use(String code) =>
              _Phone().auth.loginWithCode(identifier: email, code: code);

          await expectLater(use(wrong), _fails(ErrorCode.unauthenticated));
          expect((await use(code)).user.email, email);
          await expectLater(use(code), _fails(ErrorCode.unauthenticated));
          // The password still works, and an unknown address looks the same.
          await phone.auth.login(identifier: email, password: 'long-enough');
          await phone.auth.requestLoginCode('nobody@example.com');
        },
      );

      test('the seeded Manali trip shows the section 7 numbers', () async {
        final phone = _Phone();
        await expectLater(
          phone.auth.login(identifier: 'kshitiz@example.com', password: 'no'),
          _fails(ErrorCode.unauthenticated),
        );
        await phone.auth.login(
          identifier: 'kshitiz@example.com',
          password: 'travel123',
        );
        final trip = (await phone.trips.list()).firstWhere(
          (t) => t.name == 'Manali Trip 2026',
        );
        expect(trip.totalSpent, 980000);
        expect((await phone.trips.detail(trip.id)).myNet, 304000);
        final balances = await phone.balances.balances(trip.id);
        expect(
          {for (final m in balances.members) m.name: m.net},
          {
            'Kshitiz': 304000,
            'Sagar': -86000,
            'Rahul': -76000,
            'Aman': 54000,
            'Mohit': -196000,
          },
        );
        expect(
          [
            for (final r in await phone.balances.plan(trip.id))
              (r.from.name, r.to.name, r.amount),
          ],
          [
            ('Mohit', 'Kshitiz', 196000),
            ('Sagar', 'Kshitiz', 86000),
            ('Rahul', 'Kshitiz', 22000),
            ('Rahul', 'Aman', 54000),
          ],
        );
        expect((await phone.reports.summary(trip.id)).totalSpent, 980000);
        final map = await ApiMapRepository(phone.expenses).places(trip.id);
        expect(map.places.fold(0, (sum, p) => sum + p.total), 980000);
        final found = await phone.expenses.list(
          trip.id,
          const ExpenseQuery(search: 'old manali'),
        );
        expect(found.items.single.description, 'Dinner');
      });

      test('two people share a trip from start to finish', () async {
        final asha = _Phone();
        final ravi = _Phone();
        final ashaId = (await asha.register('Asha')).id;
        final raviId = (await ravi.register('Ravi')).id;

        // Trip and invite.
        final trip = await asha.trips.create(
          TripInput(
            name: 'Spiti Loop',
            destination: 'Spiti Valley',
            startDate: DateTime(2026, 12, 27),
            endDate: DateTime(2026, 12, 30),
            requirePayerConfirmation: true,
            currency: 'INR',
          ),
        );
        expect(trip.isAdmin, isTrue);
        final invite = await asha.members.createInvite(trip.id);
        expect(
          (await ravi.members.previewInvite(invite.code)).invitedBy,
          'Asha',
        );
        await expectLater(
          ravi.trips.detail(trip.id),
          _fails(ErrorCode.notFound),
        );
        expect((await ravi.members.acceptInvite(invite.code)).memberCount, 2);
        await expectLater(
          ravi.members.acceptInvite(invite.code),
          _fails(ErrorCode.conflict),
        );
        await expectLater(
          ravi.members.invites(trip.id),
          _fails(ErrorCode.forbidden),
        );

        // Expense with proof, paid by Ravi and added by Asha.
        final photo = await asha.expenses.uploadPhoto(trip.id, _photo);
        final input = ExpenseInput(
          clientId: const Uuid().v4(),
          description: 'Homestay',
          amount: 10001,
          category: ExpenseCategory.stay,
          paymentMethod: PaymentMethod.upi,
          paidBy: raviId,
          attachmentIds: [photo.id],
          recordedAt: DateTime.now(),
          location: const ExpenseLocation(
            source: LocationSource.gps,
            latitude: 32.25,
            longitude: 78.03,
            accuracyM: 12,
          ),
          split: SplitInput(
            method: SplitMethod.percent,
            participants: [
              SplitEntry(ashaId, basisPoints: 3333),
              SplitEntry(raviId, basisPoints: 6667),
            ],
          ),
        );
        await expectLater(
          asha.expenses.create(trip.id, input.withAttachments(const [])),
          _fails(ErrorCode.validation),
        );
        final saved = await asha.expenses.create(trip.id, input);
        expect(saved.status, ExpenseStatus.pending);
        expect(saved.addedBy.id, ashaId);
        expect(
          [for (final p in saved.split.participants) p.share],
          [3333, 6668],
        );
        final again = await asha.expenses.create(trip.id, input);
        expect(again.id, saved.id, reason: 'a retry must not add twice');

        // The photo can be opened.
        final link = await ravi.expenses.photoLink(photo.id);
        final client = HttpClient();
        final answer = await (await client.getUrl(Uri.parse(link.url))).close();
        expect(answer.statusCode, 200);
        await answer.drain<void>();
        client.close();

        // Duplicate check, confirm and dispute.
        final similar = await asha.expenses.checkDuplicates(
          trip.id,
          DuplicateCheck(
            amount: 10001,
            category: ExpenseCategory.stay,
            recordedAt: DateTime.now(),
          ),
        );
        expect(similar.single.id, saved.id);
        await expectLater(
          asha.expenses.confirm(saved.id),
          _fails(ErrorCode.forbidden),
        );
        expect(
          (await ravi.expenses.confirm(saved.id)).status,
          ExpenseStatus.confirmed,
        );
        await expectLater(
          asha.expenses.dispute(saved.id, DisputeReason.other),
          _fails(ErrorCode.validation),
        );
        final disputed = await asha.expenses.dispute(
          saved.id,
          DisputeReason.wrongAmount,
          comment: 'It was 90',
        );
        expect(disputed.status, ExpenseStatus.disputed);
        expect((await asha.balances.balances(trip.id)).disputedCount, 1);

        // Edit: a reason, the latest version, and a second person's photo.
        await expectLater(
          ravi.expenses.edit(
            saved.id,
            ExpenseEdit(version: disputed.version, amount: 9000),
          ),
          _fails(ErrorCode.reasonRequired),
        );
        final second = await ravi.expenses.uploadPhoto(trip.id, _photo);
        final edited = await ravi.expenses.edit(
          saved.id,
          ExpenseEdit(
            version: disputed.version,
            amount: 9000,
            attachmentIds: [photo.id, second.id],
            reason: 'Bill was 90',
          ),
        );
        expect(edited.isEdited, isTrue);
        expect(edited.status, ExpenseStatus.confirmed);
        expect(edited.attachments.length, 2);
        await expectLater(
          asha.expenses.edit(
            saved.id,
            ExpenseEdit(version: disputed.version, description: 'Old version'),
          ),
          _fails(ErrorCode.conflict),
        );

        // Settle, cancel, and settle again after leaving.
        final debt = (await asha.balances.plan(trip.id)).single;
        SettlementInput pay() => SettlementInput(
          clientId: const Uuid().v4(),
          from: debt.from.id,
          to: debt.to.id,
          amount: debt.amount,
          paymentMethod: PaymentMethod.cash,
          reference: 'by hand',
        );
        final paid = await asha.balances.record(trip.id, pay());
        expect(await asha.balances.plan(trip.id), isEmpty);
        await asha.balances.cancel(paid.id, reason: 'Mistake');
        expect(
          (await asha.balances.settlements(trip.id)).single.status,
          SettlementStatus.cancelled,
        );
        await expectLater(
          asha.members.remove(trip.id, ashaId),
          _fails(ErrorCode.conflict),
        );
        await ravi.members.remove(trip.id, raviId);
        await asha.balances.record(trip.id, pay());
        expect(await asha.balances.plan(trip.id), isEmpty);
        expect((await asha.members.list(trip.id)).map((m) => m.status), [
          MemberStatus.active,
          MemberStatus.left,
        ]);
        expect((await asha.members.contacts()).single.name, 'Ravi');

        // Delete, change the trip, archive.
        await asha.expenses.delete(saved.id, reason: 'Test');
        expect((await asha.trips.detail(trip.id)).totalSpent, 0);
        await asha.members.revokeInvite(trip.id, invite.id);
        await expectLater(
          ravi.members.previewInvite(invite.code),
          _fails(ErrorCode.inviteExpired),
        );
        await asha.trips.archive(trip.id);
        expect(
          (await asha.trips.list(status: TripStatus.archived)).single.id,
          trip.id,
        );
      });

      test('notifications, the unread count and muting', () async {
        final asha = _Phone();
        final ravi = _Phone();
        final ashaId = (await asha.register('Asha')).id;
        final raviId = (await ravi.register('Ravi')).id;
        final trip = await asha.trips.create(
          TripInput(
            name: 'Goa',
            destination: 'Goa',
            startDate: DateTime(2026, 12, 27),
            endDate: DateTime(2026, 12, 30),
            requirePayerConfirmation: true,
            currency: 'INR',
          ),
        );
        final invite = await asha.members.createInvite(trip.id);
        await ravi.members.acceptInvite(invite.code);

        Future<String> newest(_Phone phone) async =>
            NotificationStrings.messageOf(
              (await phone.notifications.list()).items.first,
            );
        Future<Expense> spend(String what, {required String paidBy}) async {
          final proof = await asha.expenses.uploadPhoto(trip.id, _photo);
          return asha.expenses.create(
            trip.id,
            ExpenseInput(
              clientId: const Uuid().v4(),
              description: what,
              amount: 90000,
              category: ExpenseCategory.food,
              paymentMethod: PaymentMethod.upi,
              paidBy: paidBy,
              attachmentIds: [proof.id],
              recordedAt: DateTime.now(),
              location: const ExpenseLocation.none(),
              split: SplitInput(
                method: SplitMethod.equal,
                participants: [SplitEntry(ashaId), SplitEntry(raviId)],
              ),
            ),
          );
        }

        expect(await newest(asha), 'Ravi joined Goa.');
        expect(await ravi.notifications.unreadCount(), 0);

        final lunch = await spend('Lunch', paidBy: raviId);
        expect(
          await newest(ravi),
          'Asha recorded Lunch, ₹900, as paid by you. Is this right?',
        );
        await ravi.expenses.dispute(lunch.id, DisputeReason.wrongAmount);
        expect(await newest(asha), 'Ravi disputed Lunch, ₹900: wrong amount.');
        await spend('Tea', paidBy: ashaId);
        expect(await newest(ravi), 'Asha added Tea, ₹900. Your share is ₹450.');

        // Reading.
        expect(await ravi.notifications.unreadCount(), 2);
        final list = await ravi.notifications.list();
        await ravi.notifications.markRead(list.items.first.id);
        expect(await ravi.notifications.unreadCount(), 1);
        await ravi.notifications.markAllRead();
        expect(await ravi.notifications.unreadCount(), 0);

        // Muting, for Ravi only. A request to confirm still arrives.
        await ravi.trips.setMuted(trip.id, muted: true);
        expect((await ravi.trips.detail(trip.id)).muted, isTrue);
        expect((await asha.trips.detail(trip.id)).muted, isFalse);
        await spend('Snacks', paidBy: ashaId);
        expect(await ravi.notifications.unreadCount(), 0);
        await spend('Dinner', paidBy: raviId);
        expect(await ravi.notifications.unreadCount(), 1);

        await asha.members.remove(trip.id, raviId);
        final last = (await ravi.notifications.list()).items.first;
        expect(last.type, NotificationType.memberRemoved);
        await expectLater(
          ravi.trips.detail(trip.id),
          _fails(ErrorCode.notFound),
        );
      });

      test('cover photo, history, comments and local days', () async {
        final asha = _Phone();
        final ravi = _Phone();
        final ashaId = (await asha.register('Asha')).id;
        final raviId = (await ravi.register('Ravi')).id;
        final trip = await asha.trips.create(
          TripInput(
            name: 'Goa',
            destination: 'Goa',
            startDate: DateTime(2026, 12, 27),
            endDate: DateTime(2026, 12, 30),
            requirePayerConfirmation: true,
            currency: 'INR',
          ),
        );
        expect(trip.cover, isNull);
        final invite = await asha.members.createInvite(trip.id);

        // Cover.
        final photo = await asha.expenses.uploadPhoto(trip.id, _photo);
        await asha.trips.setCover(trip.id, photo.id);
        final cover = (await asha.trips.list()).single.cover!;
        expect(cover.id, photo.id);
        expect(
          (await asha.trips.detail(trip.id)).cover!.url,
          cover.url,
          reason: 'the same link, so the photo is not downloaded again',
        );
        expect(
          (await ravi.members.previewInvite(invite.code)).cover!.id,
          photo.id,
        );
        await ravi.members.acceptInvite(invite.code);
        await expectLater(
          ravi.trips.setCover(trip.id, null),
          _fails(ErrorCode.forbidden),
        );
        final client = HttpClient();
        final answer = await (await client.getUrl(Uri.parse(cover.url)))
            .close();
        expect(answer.statusCode, 200);
        await answer.drain<void>();
        client.close();

        // 00:30 today where this phone is: often still yesterday in UTC.
        final today = DateTime.now();
        final early = DateTime(today.year, today.month, today.day, 0, 30);
        final proof = await asha.expenses.uploadPhoto(trip.id, _photo);
        final expense = await asha.expenses.create(
          trip.id,
          ExpenseInput(
            clientId: const Uuid().v4(),
            description: 'Night bus',
            amount: 90000,
            category: ExpenseCategory.travel,
            paymentMethod: PaymentMethod.upi,
            paidBy: raviId,
            attachmentIds: [proof.id],
            recordedAt: early,
            location: const ExpenseLocation.none(),
            split: SplitInput(
              method: SplitMethod.equal,
              participants: [SplitEntry(ashaId), SplitEntry(raviId)],
            ),
          ),
        );
        final found = await asha.expenses.list(
          trip.id,
          ExpenseQuery(from: today, to: today),
        );
        expect(found.items.single.id, expense.id);

        // History and comments.
        await ravi.expenses.dispute(
          expense.id,
          DisputeReason.wrongAmount,
          comment: 'It was 800',
        );
        await asha.expenses.comment(expense.id, 'I will fix it');
        await asha.expenses.edit(
          expense.id,
          ExpenseEdit(version: 2, amount: 80000, reason: 'Wrong amount'),
        );
        await ravi.expenses.confirm(expense.id);
        final history = await ravi.expenses.history(expense.id);
        expect(
          [for (final h in history) (h.action.name, h.actor.name)],
          [
            ('confirmed', 'Ravi'),
            ('edited', 'Asha'),
            ('commented', 'Asha'),
            ('disputed', 'Ravi'),
            ('created', 'Asha'),
          ],
        );
        expect(history[2].comment, 'I will fix it');
        expect(history[3].reason, DisputeReason.wrongAmount.wire);
        expect(history[3].comment, 'It was 800');

        await asha.trips.setCover(trip.id, null);
        expect((await asha.trips.detail(trip.id)).cover, isNull);
      });

      test('profile, password and the session', () async {
        final phone = _Phone();
        await phone.register('Neha');
        final user = await phone.profile.update(
          name: 'Neha S',
          askLocation: false,
        );
        expect(user.name, 'Neha S');
        expect(user.preferences.askLocation, isFalse);
        expect(user.preferences.pushEnabled, isTrue);
        await expectLater(
          phone.profile.changePassword(
            currentPassword: 'wrong',
            newPassword: 'another-one',
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.fields.keys,
              'fields',
              contains('currentPassword'),
            ),
          ),
        );

        // The access token runs out: many requests renew it only once.
        final session = phone.api.sessions.current!;
        phone.api.sessions.current = AuthSession(
          user: session.user,
          accessToken: 'expired',
          refreshToken: session.refreshToken,
        );
        final names = await Future.wait([
          for (var i = 0; i < 6; i++) phone.profile.me().then((u) => u.name),
        ]);
        expect(names, everyElement('Neha S'));
        expect(
          phone.api.sessions.current!.refreshToken,
          isNot(session.refreshToken),
        );

        // A session the server has ended signs the phone out.
        final ended = phone.auth.sessionEnded.first;
        phone.api.sessions.current = AuthSession(
          user: session.user,
          accessToken: 'expired',
          refreshToken: 'unknown',
        );
        await expectLater(
          phone.profile.me(),
          _fails(ErrorCode.unauthenticated),
        );
        await ended;
        expect(phone.api.sessions.current, isNull);
      });

      test('no server means offline', () async {
        final api = ApiClient(
          baseUrl: 'http://127.0.0.1:1/api/v1',
          sessions: SessionStore(_Memory()),
        );
        await expectLater(
          ApiTripRepository(api, now: DateTime.now).list(),
          _fails(ErrorCode.offline),
        );
      });
    },
  );
}
