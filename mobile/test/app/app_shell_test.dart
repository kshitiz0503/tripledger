import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('tabs and Add open, and Add closes again', (tester) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(tester, const Scenario('', AppRoutes.home));
    expect(find.text('Your trips (2)'), findsOneWidget);
    for (final tab in ['Expenses', 'Balances']) {
      await tapOn(tester, find.text(tab));
      expect(find.text('Choose a trip'), findsOneWidget);
    }
    await tapOn(tester, find.bySemanticsLabel('Add expense'));
    expect(find.text('Profile'), findsNothing);
    await tapOn(tester, find.byTooltip('Close'));
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('an unknown link shows a page with a way out', (tester) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(tester, const Scenario('', '/nowhere'));
    await tapOn(tester, find.text('Go to home'));
    expect(find.text('Your trips (2)'), findsOneWidget);
  });
}
