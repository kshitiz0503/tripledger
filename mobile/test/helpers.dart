import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/core/theme/app_text.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/gallery/scenario_app.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/shared/widgets/app_text_field.dart';

/// Tests use a placeholder font unless the real ones are loaded.
Future<void> loadAppFonts() async {
  const files = {
    AppText.displayFamily: ['AfacadFlux-SemiBold', 'AfacadFlux-Bold'],
    AppText.bodyFamily: ['InstrumentSans-Regular', 'InstrumentSans-SemiBold'],
    AppText.monoFamily: ['SplineSansMono-Medium'],
  };
  for (final MapEntry(key: family, value: names) in files.entries) {
    final loader = FontLoader(family);
    for (final name in names) {
      final bytes = File('assets/fonts/$name.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
  await (FontLoader(
    'MaterialIcons',
  )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

/// Lets fake requests, photos and transitions finish.
Future<void> settle(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Opens a gallery scenario as a whole app, without delays.
Future<void> openScenario(WidgetTester tester, Scenario scenario) async {
  await tester.pumpWidget(
    ScenarioApp(
      scenario,
      key: UniqueKey(),
      now: testNow,
      delay: Duration.zero,
      mapTiles: false,
    ),
  );
  await settle(tester);
}

/// Scrolls to [finder] if needed, then taps it.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pump(const Duration(milliseconds: 100));
  await settle(tester, frames: 3);
  await tester.tap(finder.first);
  await settle(tester);
}

/// The text field under [label].
Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(AppTextField)),
  matching: find.byType(TextField),
);

void setPhone(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// A moment during the Manali trip: 26 Dec 2026, 21:30 in India.
DateTime testNow() => DateTime.utc(2026, 12, 26, 16).toLocal();

/// Sample data with no delay, signed in as Kshitiz.
FakeStore testStore({String? signedInAs = Seed.kshitiz}) {
  final store = FakeStore(now: testNow, delay: Duration.zero);
  seedSampleData(store);
  return store..currentUserId = signedInAs;
}
