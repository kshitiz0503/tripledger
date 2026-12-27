import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/core/theme/app_theme.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/gallery/scenario_app.dart';

import '../helpers.dart';

/// Set SHOTS to a folder to save a picture of every scenario:
/// `SHOTS=/tmp/shots flutter test test/dev/gallery_test.dart`
final _shots = Platform.environment['SHOTS'];

/// Every screen in every state must fit, and be usable by touch and by a
/// screen reader.
void main() {
  setUpAll(loadAppFonts);

  Future<void> save(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_shots/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final (g, group) in scenarioGroups.indexed) {
    for (final (i, scenario) in group.scenarios.indexed) {
      testWidgets('${group.title} / ${scenario.name}', (tester) async {
        final handle = tester.ensureSemantics();
        for (final (dark, width, scale) in [
          (false, 390.0, 1.0),
          (true, 390.0, 1.0),
          (false, 320.0, 1.0),
          (true, 320.0, 2.0),
        ]) {
          setPhone(tester, Size(width, 844), textScale: scale);
          await tester.pumpWidget(
            RepaintBoundary(
              key: const ValueKey('shot'),
              child: Theme(
                data: dark ? AppTheme.dark : AppTheme.light,
                child: ScenarioApp(
                  scenario,
                  key: UniqueKey(),
                  now: testNow,
                  delay: Duration.zero,
                  mapTiles: false,
                ),
              ),
            ),
          );
          final variant = '${dark ? 'dark' : 'light'}-$width-x$scale';
          await settle(tester);
          if (_shots != null) {
            // Photos are read from disk, which needs real time.
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 60)),
            );
            await settle(tester);
            final id =
                '${g.toString().padLeft(2, '0')}-'
                '${i.toString().padLeft(2, '0')}';
            await save(tester, '$variant/$id');
          }
          expect(tester.takeException(), isNull, reason: variant);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          // Measured on a very tall screen, where no text is cut in half by the
          // edge of the page, and everything below the fold is checked too.
          tester.view.physicalSize = Size(width, 4000);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '$variant, tall');
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        await tester.pumpWidget(const SizedBox());
        handle.dispose();
      });
    }
  }
}
