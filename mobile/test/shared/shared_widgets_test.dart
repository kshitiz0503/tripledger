import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/core/theme/app_theme.dart';
import 'package:tripledger/dev/gallery/shared_widgets_page.dart';
import 'package:tripledger/shared/widgets/app_button.dart';
import 'package:tripledger/shared/widgets/confirm_sheet.dart';
import 'package:tripledger/shared/widgets/member_avatar.dart';

import '../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  Widget host(Widget child, {ThemeData? theme}) =>
      MaterialApp(theme: theme ?? AppTheme.light, home: child);

  // The gallery is one long page, so a tall view lays out every widget at once.
  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    for (final width in [320.0, 390.0, 430.0]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('all widgets fit: $name, $width wide, text x$scale', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          setPhone(tester, Size(width, 6000), textScale: scale);
          await tester.pumpWidget(
            host(const SharedWidgetsPage(), theme: theme),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        });
      }
    }
  }

  testWidgets('a loading button cannot be pressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(AppButton(label: 'Save', loading: true, onPressed: () => taps++)),
    );
    await tester.tap(find.byType(AppButton));
    expect(taps, 0);
  });

  testWidgets('confirm sheet needs a reason when asked for one', (
    tester,
  ) async {
    ConfirmResult? result;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => AppButton(
            label: 'Open',
            onPressed: () async => result = await showConfirmSheet(
              context,
              title: 'Delete this expense?',
              message: 'History is kept.',
              confirmLabel: 'Delete expense',
              reasonLabel: 'Reason',
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete expense'));
    await tester.pump();
    expect(find.text('Enter a reason.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' Entered twice ');
    await tester.tap(find.text('Delete expense'));
    await tester.pumpAndSettle();
    expect(result?.reason, 'Entered twice');
  });

  test('avatar initials', () {
    expect(MemberAvatar.initials('Kshitiz'), 'K');
    expect(MemberAvatar.initials(' aman  verma '), 'AV');
    expect(MemberAvatar.initials(''), '?');
  });
}
