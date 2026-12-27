import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/app.dart';
import 'package:tripledger/app/config.dart';
import 'package:tripledger/app/data_source.dart';
import 'package:tripledger/core/network/session_store.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/auth/ui/widgets/code_field.dart';

import '../test/emailed_code.dart';
import '../test/helpers.dart';
import 'device.dart';

/// Signing in with an emailed code. The second test needs a seeded backend with
/// `EMAIL_DRIVER=file`, and a simulator, which can read this computer's files:
/// `--dart-define=API_URL=... --dart-define=OUTBOX=<its EMAIL_OUTBOX_DIR>`
const _outbox = String.fromEnvironment('OUTBOX');

const _email = 'kshitiz@example.com';

Future<void> _signIn(
  WidgetTester tester,
  List<Override> dataSource,
  String Function() readCode,
) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: dataSource,
      child: const TripLedgerApp(),
    ),
  );
  await settle(tester);
  await tapOn(tester, find.text('Email me a code instead'));
  await tester.enterText(field('Email or phone'), _email);
  await tapOn(tester, find.text('Email me a code'));
  await settle(tester, frames: 20);
  final code = readCode();
  final input = find.descendant(
    of: find.byType(CodeField),
    matching: find.byType(TextField),
  );

  await tester.enterText(input, code == '000000' ? '000001' : '000000');
  await tapOn(tester, find.text('Sign in to TripLedger'));
  await settle(tester);
  expect(find.textContaining('wrong or has expired'), findsOneWidget);

  // On iOS, a field that lost focus takes new text only after a tap.
  await tapOn(tester, input);
  await tester.enterText(input, code);
  await tapOn(tester, find.text('Sign in to TripLedger'));
  await settle(tester, frames: 20);
  expect(find.text('Welcome back, Kshitiz'), findsOneWidget);
}

void main() {
  startDeviceTest();

  testWidgets('sample data: sign in with a code', (tester) async {
    final store = FakeStore(delay: const Duration(milliseconds: 20))
      ..load(seedSampleData);
    await _signIn(tester, fakeOverrides(store), () => FakeLoginCode.digits);
  });

  testWidgets('real backend: sign in with an emailed code', (tester) async {
    const saved = KeychainValue('code-test');
    await saved.write(null);
    final overrides = await apiOverrides(
      baseUrl: AppConfig.apiUrl,
      sessions: SessionStore(saved),
      queue: null,
    );
    await _signIn(tester, overrides, () => emailedCode(_outbox, _email));
    expect((await SessionStore(saved).restore())?.user.name, 'Kshitiz');
    await saved.write(null);
  }, skip: _outbox.isEmpty);
}
