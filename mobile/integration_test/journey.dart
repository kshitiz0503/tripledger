import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/app.dart';
import 'package:tripledger/app/data_source.dart';
import 'package:tripledger/core/services/location_service.dart';
import 'package:tripledger/core/services/photo_service.dart';
import 'package:tripledger/dev/fake_services.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/seed.dart';

import '../test/helpers.dart';

/// Log in, create a trip, add an expense with proof, and settle it.
///
/// It runs on this computer in `test/journey_test.dart`, and on a phone in
/// `integration_test/`. The camera and GPS are stand-ins, because a test cannot
/// press the phone's own buttons.
Future<void> runJourney(WidgetTester tester) async {
  final store = FakeStore(delay: const Duration(milliseconds: 20))
    ..load(seedSampleData);
  await runJourneyWith(tester, fakeOverrides(store), const FakePhotoService());
}

/// The same journey on any data source that has the sample accounts.
Future<void> runJourneyWith(
  WidgetTester tester,
  List<Override> dataSource,
  PhotoService photos,
) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        ...dataSource,
        photoServiceProvider.overrideWithValue(photos),
        locationServiceProvider.overrideWithValue(const FakeLocationService()),
      ],
      child: const TripLedgerApp(),
    ),
  );
  await settle(tester);

  // Log in.
  await tester.enterText(field('Email or phone'), 'kshitiz@example.com');
  await tester.enterText(field('Password'), Seed.password);
  await tapOn(tester, find.text('Sign in to TripLedger'));
  expect(find.text('Welcome back, Kshitiz'), findsOneWidget);
  expect(find.text('Manali Trip 2026'), findsOneWidget);

  // Create a trip with Sagar.
  await tapOn(tester, find.text('New trip'));
  await tester.enterText(field('Trip name'), 'Spiti Loop');
  await tester.enterText(field('Destination'), 'Spiti Valley');
  for (var i = 0; i < 2; i++) {
    await tapOn(tester, find.text('Choose date'));
    await tapOn(tester, find.text('OK'));
  }
  await tapOn(tester, find.text('Sagar'));
  await tapOn(tester, find.text('Create trip and invite'));
  await tapOn(tester, find.text('Open trip'));
  expect(find.text('Members (2)'), findsOneWidget);

  // Add an expense. It is refused until there is a photo.
  await tapOn(tester, find.text('Add'));
  await tester.enterText(field('Amount (₹)'), '1001');
  await tester.enterText(field('Description'), 'Homestay');
  await tapOn(tester, find.widgetWithText(ChoiceChip, 'Stay'));
  await tapOn(tester, find.widgetWithText(ChoiceChip, 'UPI'));
  await tapOn(tester, find.text('Save expense'));
  expect(find.text('Add at least one photo as proof.'), findsOneWidget);
  await tapOn(tester, find.text('Take or choose a photo'));
  await tapOn(tester, find.text('Camera'));
  await tapOn(tester, find.text('Use this photo'));
  await tapOn(tester, find.text('Skip'));
  await tapOn(tester, find.text('Save expense'));
  expect(find.text('Expense details'), findsOneWidget);
  await tapOn(tester, find.byTooltip('Back'));

  // Timeline.
  await tapOn(tester, find.text('Expenses'));
  expect(find.text('Homestay'), findsOneWidget);
  expect(find.text('Confirmed (1)'), findsOneWidget);

  // Balances, then settle.
  await tapOn(tester, find.text('Balances'));
  expect(find.text('Sagar owes Kshitiz'), findsOneWidget);
  await tapOn(tester, find.text('Settle ₹500.50'));
  await tapOn(tester, find.text('Record ₹500.50 repayment'));
  await tapOn(tester, find.text('Record repayment').last);
  expect(find.text('Everyone is settled'), findsOneWidget);
}
