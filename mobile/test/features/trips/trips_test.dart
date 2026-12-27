import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';
import 'package:tripledger/features/members/logic/member_providers.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> open(WidgetTester tester, Scenario scenario) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(tester, scenario);
  }

  testWidgets('home shows my net and what waits for me', (tester) async {
    await open(tester, const Scenario('', AppRoutes.home));
    expect(find.text('+₹3,040'), findsOneWidget);
    expect(find.text('Waiting for you to confirm'), findsOneWidget);
    expect(find.text('Hotel booking'), findsOneWidget);
    expect(find.text('₹9,800'), findsOneWidget);
  });

  testWidgets('"All confirmed" means every expense', (tester) async {
    await open(
      tester,
      Scenario(
        '',
        AppRoutes.home,
        setUp: (store) {
          seedSampleData(store);
          // Nobody was asked to confirm this one.
          store.expenses[Seed.hotel] = store.expenses[Seed.hotel]!.copyWith(
            status: ExpenseStatus.recorded,
          );
        },
      ),
    );
    // Goa only.
    expect(find.text('All confirmed', skipOffstage: false), findsOneWidget);
  });

  testWidgets('an admin sets and removes the trip photo', (tester) async {
    late FakeStore store;
    await open(
      tester,
      Scenario(
        '',
        AppRoutes.tripSettings(Seed.manali),
        setUp: (s) => seedSampleData(store = s),
      ),
    );
    expect(find.text('Remove photo'), findsNothing);
    await tapOn(tester, find.text('Choose a photo'));
    await tapOn(tester, find.text('Choose from gallery'));
    expect(store.trips[Seed.manali]!.coverId, isNotNull);
    await tapOn(tester, find.text('Remove photo'));
    expect(store.trips[Seed.manali]!.coverId, isNull);
  });

  testWidgets('a failure after creating never makes a second trip', (
    tester,
  ) async {
    late FakeStore store;
    await open(
      tester,
      Scenario(
        '',
        AppRoutes.createTrip,
        setUp: (s) => seedSampleData(store = s),
      ),
    );
    await tester.enterText(field('Trip name'), 'Goa again');
    await tester.enterText(field('Destination'), 'Goa');
    for (var i = 0; i < 2; i++) {
      await tapOn(tester, find.text('Choose date'));
      await tapOn(tester, find.text('OK'));
    }
    await tapOn(tester, find.text('Mohit'));
    // Mohit cannot be added any more, but the trip can be made.
    for (final people in store.members.values) {
      people.removeWhere((m) => m.userId == Seed.mohit);
    }
    await tapOn(tester, find.text('Create trip and invite'));
    expect(find.text('Invite people'), findsOneWidget);
    expect(find.textContaining('something was not added'), findsOneWidget);
    expect(store.trips.length, 3);
  });

  testWidgets('a new trip appears on Home', (tester) async {
    await open(tester, const Scenario('', AppRoutes.home));
    await tapOn(tester, find.text('New trip'));
    await tapOn(tester, find.text('Create trip and invite'));
    expect(find.text('Enter a trip name.'), findsOneWidget);
    expect(find.text('Choose a start date.'), findsOneWidget);

    await tester.enterText(field('Trip name'), 'Spiti Loop');
    await tester.enterText(field('Destination'), 'Spiti Valley');
    for (var i = 0; i < 2; i++) {
      await tapOn(tester, find.text('Choose date'));
      await tapOn(tester, find.text('OK'));
    }
    await tapOn(tester, find.text('Mohit'));
    await tapOn(tester, find.text('Create trip and invite'));
    expect(find.text('Invite people'), findsOneWidget);

    await tapOn(tester, find.text('Create invite link'));
    expect(find.text('Share invite link'), findsOneWidget);
    await tapOn(tester, find.text('Open trip'));
    expect(find.text('Members (2)'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Back'));
    expect(find.text('Your trips (3)'), findsOneWidget);
    expect(find.text('Spiti Loop'), findsOneWidget);
  });

  testWidgets('archiving moves a trip and makes it read only', (tester) async {
    await open(tester, Scenario('', AppRoutes.tripSettings(Seed.manali)));
    await tapOn(tester, find.text('Archive trip'));
    await tapOn(tester, find.text('Archive trip').last);
    expect(find.text('Archived trips'), findsOneWidget);
    await tapOn(tester, find.text('Manali Trip 2026'));
    expect(find.textContaining('This trip is archived'), findsOneWidget);
  });

  testWidgets('members see no admin actions', (tester) async {
    await open(
      tester,
      Scenario('', AppRoutes.tripMembers(Seed.manali), signedInAs: Seed.mohit),
    );
    expect(find.byTooltip('Invite people'), findsNothing);
    expect(find.byTooltip('Manage Sagar'), findsNothing);
    expect(find.text('Active invite links'), findsNothing);
    await tapOn(tester, find.text('Leave Manali Trip 2026'));
    expect(find.textContaining('Your balance is -₹1,960'), findsOneWidget);
    await tapOn(tester, find.text('Leave trip'));
    expect(find.text('No trips yet'), findsOneWidget);
  });

  testWidgets('an admin changes roles and removes people', (tester) async {
    await open(tester, Scenario('', AppRoutes.tripMembers(Seed.manali)));
    await tapOn(tester, find.byTooltip('Manage Sagar'));
    await tapOn(tester, find.text('Make admin'));
    expect(find.text('Admin'), findsNWidgets(2));
    await tapOn(tester, find.byTooltip('Manage Mohit'));
    await tapOn(tester, find.text('Remove from trip'));
    await tapOn(tester, find.text('Remove member'));
    expect(find.text('Left the trip'), findsOneWidget);
  });

  testWidgets('the last admin cannot leave', (tester) async {
    await open(tester, Scenario('', AppRoutes.tripMembers(Seed.manali)));
    await tapOn(tester, find.text('Leave Manali Trip 2026'));
    await tapOn(tester, find.text('Leave trip'));
    expect(find.textContaining('at least one admin'), findsOneWidget);
  });

  testWidgets('joining: sign in first, then accept', (tester) async {
    final scenario = scenarioGroups[2].scenarios.firstWhere(
      (s) => s.name == 'Invitation: signed out',
    );
    await open(tester, scenario);
    expect(find.text('Invited by Kshitiz'), findsOneWidget);
    await tapOn(tester, find.text('Sign in to join'));
    await tester.enterText(field('Email or phone'), 'mohit@example.com');
    await tester.enterText(field('Password'), 'travel123');
    await tapOn(tester, find.text('Sign in to TripLedger'));
    await tapOn(tester, find.text('Accept and join trip'));
    expect(find.text('Members (4)'), findsOneWidget);
  });

  testWidgets('a revoked invite stops working', (tester) async {
    final scenario = scenarioGroups[2].scenarios.firstWhere(
      (s) => s.name == 'Invitation: expired or revoked',
    );
    await open(tester, scenario);
    expect(find.text('This invite no longer works'), findsOneWidget);
    expect(find.text('Request new invite'), findsNothing);
  });

  test('invite codes from links', () {
    expect(inviteCodeFrom('https://x.y/join/abc123DEF_'), 'abc123DEF_');
    expect(inviteCodeFrom(' abc123DEF '), 'abc123DEF');
    expect(inviteCodeFrom('hello there'), isNull);
    expect(inviteCodeFrom(''), isNull);
  });
}
