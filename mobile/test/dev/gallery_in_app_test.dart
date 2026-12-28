import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/app.dart';
import 'package:tripledger/app/data_source.dart';

import '../helpers.dart';

/// Opens previews the way a person does: inside the running app.
void main() {
  setUpAll(loadAppFonts);

  for (final route in ['/gallery/1/0', '/gallery/1/6', '/gallery/4/0']) {
    testWidgets('preview $route opens inside the app', (tester) async {
      setPhone(tester, const Size(390, 844));
      // As when the phone opens the app with this link.
      tester.platformDispatcher.defaultRouteNameTestValue = route;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: fakeOverrides(testStore()),
          child: const TripLedgerApp(),
        ),
      );
      await settle(tester);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(find.text('Profile'), findsOneWidget);
      await tapOn(tester, find.byTooltip('Change theme'));
      await tapOn(tester, find.byTooltip('Change text size'));
      expect(tester.takeException(), isNull);
      await tapOn(tester, find.byTooltip('Close preview'));
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });
  }
}
