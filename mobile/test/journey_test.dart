import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/journey.dart';
import 'helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final (name, size, scale) in [
    ('normal phone', const Size(390, 844), 1.0),
    ('small phone, 200% text', const Size(320, 640), 2.0),
  ]) {
    testWidgets('from login to settled: $name', (tester) async {
      setPhone(tester, size, textScale: scale);
      await runJourney(tester);
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    });
  }
}
