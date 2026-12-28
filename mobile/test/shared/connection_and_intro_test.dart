import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/app.dart';
import 'package:tripledger/app/data_source.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/intro/intro.dart';
import 'package:tripledger/features/trips/logic/trip_providers.dart';
import 'package:tripledger/shared/widgets/loading_state.dart';
import 'package:tripledger/shared/widgets/offline_notice.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  group('no connection', () {
    late FakeStore store;

    Future<void> open(WidgetTester tester, String route, FakeMode mode) async {
      setPhone(tester, const Size(390, 844));
      await openScenario(
        tester,
        Scenario(
          '',
          route,
          mode: mode,
          setUp: (s) => seedSampleData(store = s),
        ),
      );
    }

    testWidgets('shows the shapes, then loads by itself', (tester) async {
      await open(tester, AppRoutes.home, FakeMode.offline);
      expect(find.text(OfflineNotice.title), findsOneWidget);
      expect(find.byType(LoadingState), findsOneWidget);
      expect(find.text('Try again'), findsNothing);

      // Still offline: nothing jumps.
      await tester.pump(OfflineNotice.interval);
      await settle(tester);
      expect(find.text(OfflineNotice.title), findsOneWidget);

      store.mode = FakeMode.normal;
      await tester.pump(OfflineNotice.interval);
      await settle(tester);
      expect(find.text(OfflineNotice.title), findsNothing);
      expect(find.byType(LoadingState), findsNothing);
      expect(find.text('Manali Trip 2026'), findsOneWidget);
    });

    testWidgets('keeps what is on screen, and what is typed', (tester) async {
      await open(tester, AppRoutes.tripSettings(Seed.manali), FakeMode.normal);
      await tester.enterText(field('Trip name'), 'Manali again');
      store.mode = FakeMode.offline;
      // Anything that reloads the trip.
      ProviderScope.containerOf(tester.element(find.text('Trip name')))
          .invalidate(tripDetailProvider(Seed.manali));
      await settle(tester);
      expect(find.text(OfflineNotice.title), findsOneWidget);
      expect(find.text('Manali again'), findsOneWidget);
      store.mode = FakeMode.normal;
      await tester.pump(OfflineNotice.interval);
      await settle(tester);
      expect(find.text(OfflineNotice.title), findsNothing);
      expect(find.text('Manali again'), findsOneWidget);
    });

    testWidgets('a server problem still has a button', (tester) async {
      await open(tester, AppRoutes.home, FakeMode.failing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text(OfflineNotice.title), findsNothing);
    });
  });

  group('opening animation', () {
    Future<void> start(WidgetTester tester) async {
      setPhone(tester, const Size(390, 844));
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: fakeOverrides(testStore()..currentUserId = null),
          child: const TripLedgerApp(intro: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    final slogan = find.text(Intro.slogan);

    testWidgets('plays, then leaves the app', (tester) async {
      await start(tester);
      for (var i = 0; i < 28; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
        expect(slogan, findsOneWidget);
      }
      await settle(tester, frames: 4);
      expect(slogan, findsNothing);
      expect(find.text('Sign in to TripLedger'), findsOneWidget);
    });

    testWidgets('a tap skips it', (tester) async {
      await start(tester);
      await tester.tapAt(const Offset(200, 600));
      await settle(tester, frames: 8);
      expect(slogan, findsNothing);
    });

    testWidgets('stands still, and is short, with "reduce motion"', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await start(tester);
      expect(slogan, findsOneWidget);
      await tester.pump(Intro.stillLength);
      await tester.pump();
      expect(slogan, findsNothing);
    });
  });
}
