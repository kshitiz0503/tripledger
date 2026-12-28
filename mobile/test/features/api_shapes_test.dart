import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/core/models/person_ref.dart';
import 'package:tripledger/features/balances/data/models/balances.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/expenses/data/models/expense_input.dart';
import 'package:tripledger/features/expenses/data/models/history_entry.dart';
import 'package:tripledger/features/expenses/ui/history_labels.dart';
import 'package:tripledger/features/map/data/models/trip_map.dart';
import 'package:tripledger/features/members/data/models/invite.dart';
import 'package:tripledger/features/notifications/data/models/app_notification.dart';
import 'package:tripledger/features/reports/data/models/report.dart';
import 'package:tripledger/features/trips/data/models/trip.dart';

/// Examples copied from API.md. Reading then writing must change nothing.
void main() {
  void same(String example, Object Function(Map<String, dynamic>) read) {
    final json = jsonDecode(example) as Map<String, dynamic>;
    final written = jsonDecode(jsonEncode(read(json))) as Map<String, dynamic>;
    json.removeWhere((_, value) => value == null);
    expect(written, json);
  }

  test('expense', () {
    same(
      '''
{"id":"6663...05","tripId":"6660...10",
"clientId":"0b0e6c1e-6a0f-4a55-9d0e-0f4b3a1c7f11","description":"Dinner",
"amount":50000,"currency":"INR","category":"food","paymentMethod":"upi",
"paidBy":{"id":"665f...02","name":"Sagar"},
"addedBy":{"id":"665f...01","name":"Kshitiz"},
"status":"pending","isEdited":false,"version":1,
"attachments":[{"id":"6662...01","source":"camera"}],
"location":{"source":"gps","latitude":32.253,"longitude":77.178,
"accuracyM":12,"address":"Old Manali"},
"split":{"method":"equal","participants":[
{"userId":"665f...01","name":"Kshitiz","share":10000}]},
"recordedAt":"2026-12-26T15:12:00.000Z",
"serverCreatedAt":"2026-12-26T15:12:02.114Z","deletedAt":null}''',
      Expense.fromJson,
    );
  });

  test('history, balances, plan, trip, invite, report, map, notification', () {
    same('''
{"id":"6664...02","action":"edited",
"actor":{"id":"665f...01","name":"Kshitiz"},
"changes":[{"field":"amount","from":50000,"to":55000}],
"reason":"Forgot to include the dessert",
"createdAt":"2026-12-27T04:35:00.000Z"}''', HistoryEntry.fromJson);
    same('''
{"currency":"INR","totalSpent":980000,"disputedCount":0,"members":[
{"userId":"665f...01","name":"Kshitiz","paid":500000,"share":196000,
"net":304000}]}''', Balances.fromJson);
    same(
      '''
{"from":{"id":"665f...05","name":"Mohit"},
"to":{"id":"665f...01","name":"Kshitiz"},"amount":196000}''',
      Repayment.fromJson,
    );
    same('''
{"id":"6660...10","name":"Manali Trip 2026",
"destination":"Manali, Himachal Pradesh","startDate":"2026-12-26",
"endDate":"2026-12-29","status":"active","memberCount":5,"expenseCount":5,
"totalSpent":980000}''', TripSummary.fromJson);
    same('''
{"id":"6661...01","code":"k7Pq2xVb9T","url":"https://x/join/k7Pq2xVb9T",
"expiresAt":"2027-01-02T10:00:00.000Z"}''', Invite.fromJson);
    same('''
{"totalSpent":980000,
"byCategory":[{"category":"stay","amount":500000,"count":1}],
"byPerson":[{"userId":"665f...01","name":"Kshitiz","paid":500000,
"share":196000}]}''', ReportSummary.fromJson);
    same(
      '''
{"places":[{"address":"Old Manali","latitude":32.253,"longitude":77.178,
"total":50000,"expenseIds":["6663...05"]}],"withoutGpsCount":0}''',
      TripMap.fromJson,
    );
    same('''
{"id":"6665...01","type":"expense_added","message":"Is this right?",
"tripId":"6660...10","tripName":"Manali Trip 2026",
"actor":{"id":"665f...03","name":"Rahul"},
"expenseId":"6663...01","settlementId":null,
"data":{"description":"Hotel booking","amount":500000,"share":100000,
"isPayer":true,"needsConfirmation":true},"readAt":null,
"createdAt":"2026-12-26T04:01:00.000Z"}''', AppNotification.fromJson);
  });

  // Shapes the backend code sends that API.md does not show.
  test('repayment, as the backend sends it', () {
    same('''
{"id":"6667...01","from":{"id":"665f...05","name":"Mohit"},
"to":{"id":"665f...01","name":"Kshitiz"},"amount":196000,
"paymentMethod":"upi","reference":null,
"recordedBy":{"id":"665f...05","name":"Mohit"},"status":"recorded",
"recordedAt":"2026-12-29T10:00:00.000Z"}''', Settlement.fromJson);
  });

  test('a missing name does not break anything', () {
    expect(
      PersonRef.fromJson(const {'id': 'x', 'name': null}).name,
      'Former member',
    );
  });

  test('photo changes in the history are counted, not listed as ids', () {
    const change = FieldChange(
      field: 'attachmentIds',
      from: ['a'],
      to: ['a', 'b'],
    );
    expect(change.show(change.from, const {}), '1');
    expect(change.show(change.to, const {}), '2');
  });

  test('new expense body', () {
    final body = jsonDecode(
      jsonEncode(
        ExpenseInput(
          clientId: 'c',
          description: 'Dinner',
          amount: 50000,
          category: ExpenseCategory.food,
          paymentMethod: PaymentMethod.upi,
          paidBy: 'a',
          attachmentIds: const ['p'],
          recordedAt: DateTime.utc(2026, 12, 26, 15, 12),
          location: const ExpenseLocation.none(),
          split: const SplitInput(
            method: SplitMethod.percent,
            participants: [
              SplitEntry('a', basisPoints: 3333),
              SplitEntry('b', basisPoints: 6667),
            ],
          ),
        ),
      ),
    );
    expect(body, {
      'clientId': 'c',
      'description': 'Dinner',
      'amount': 50000,
      'currency': 'INR',
      'category': 'food',
      'paymentMethod': 'upi',
      'paidBy': 'a',
      'attachmentIds': ['p'],
      'recordedAt': '2026-12-26T15:12:00.000Z',
      'location': {'source': 'none'},
      'split': {
        'method': 'percent',
        'participants': [
          {'userId': 'a', 'percent': 33.33},
          {'userId': 'b', 'percent': 66.67},
        ],
      },
    });
  });
}
