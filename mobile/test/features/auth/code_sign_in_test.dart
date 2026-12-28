import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/core/errors/app_exception.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/gallery/scenario_app.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/auth/data/fake_auth_repository.dart';
import 'package:tripledger/features/auth/data/models/user.dart';
import 'package:tripledger/features/auth/ui/widgets/code_field.dart';
import 'package:tripledger/shared/widgets/app_button.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  const email = 'kshitiz@example.com';
  final codeInput = find.descendant(
    of: find.byType(CodeField),
    matching: find.byType(TextField),
  );

  group('screen', () {
    late DateTime now;

    Future<void> open(
      WidgetTester tester, {
      FakeMode mode = FakeMode.normal,
      String route = AppRoutes.home,
    }) async {
      now = testNow();
      setPhone(tester, const Size(390, 844));
      await tester.pumpWidget(
        ScenarioApp(
          Scenario('', route, signedInAs: null, mode: mode),
          now: () => now,
          delay: Duration.zero,
          mapTiles: false,
        ),
      );
      await settle(tester);
    }

    Future<void> askForCode(WidgetTester tester, String identifier) async {
      await tapOn(tester, find.text('Email me a code instead'));
      await tester.enterText(field('Email or phone'), identifier);
      await tapOn(tester, find.text('Email me a code'));
    }

    testWidgets('checks the input, refuses a wrong code, then signs in', (
      tester,
    ) async {
      await open(tester);
      await tapOn(tester, find.text('Email me a code instead'));
      expect(find.text('Password'), findsNothing);
      await tapOn(tester, find.text('Email me a code'));
      expect(find.text('Enter your email or phone.'), findsOneWidget);

      await tester.enterText(field('Email or phone'), email);
      await tapOn(tester, find.text('Email me a code'));
      expect(find.textContaining('If $email has an account'), findsOneWidget);

      await tester.enterText(codeInput, '123');
      await tapOn(tester, find.text('Sign in to TripLedger'));
      expect(find.text('Enter all 6 digits.'), findsOneWidget);

      await tester.enterText(codeInput, '999999');
      await tapOn(tester, find.text('Sign in to TripLedger'));
      expect(find.textContaining('wrong or has expired'), findsOneWidget);
      expect(find.textContaining('password is not right'), findsNothing);
      expect(find.text('999999'), findsNothing);

      await tester.enterText(codeInput, FakeLoginCode.digits);
      await tapOn(tester, find.text('Sign in to TripLedger'));
      expect(find.text('Welcome back, Kshitiz'), findsOneWidget);
    });

    testWidgets('each digit has its own box', (tester) async {
      await open(tester);
      await askForCode(tester, email);
      List<String> boxes() => [
        for (final text in tester.widgetList<Text>(
          find.descendant(
            of: find.descendant(
              of: find.byType(CodeField),
              matching: find.byType(AnimatedContainer),
            ),
            matching: find.byType(Text),
          ),
        ))
          text.data!,
      ];
      expect(boxes(), ['', '', '', '', '', '']);

      // Tapping any box opens the keyboard, at the next empty box.
      await tapOn(tester, codeInput);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(codeInput, '042');
      await tester.pump();
      expect(boxes(), ['0', '4', '2', '', '', '']);

      // Deleting, and pasting a code with a space or too many digits.
      await tester.enterText(codeInput, '04');
      await tester.pump();
      expect(boxes(), ['0', '4', '', '', '', '']);
      await tester.enterText(codeInput, '042 1379');
      await tester.pump();
      expect(boxes(), ['0', '4', '2', '1', '3', '7']);
    });

    testWidgets('returns to the page that was asked for', (tester) async {
      await open(tester, route: AppRoutes.privacy);
      await askForCode(tester, email);
      await tester.enterText(codeInput, FakeLoginCode.digits);
      await tapOn(tester, find.text('Sign in to TripLedger'));
      expect(find.text('Sign in to TripLedger'), findsNothing);
      expect(find.text('Welcome back, Kshitiz'), findsNothing);
    });

    testWidgets('never says whether the account exists', (tester) async {
      await open(tester);
      await askForCode(tester, 'nobody@example.com');
      expect(
        find.textContaining('If nobody@example.com has an account'),
        findsOneWidget,
      );
    });

    testWidgets('a new code can be asked for after a minute', (tester) async {
      await open(tester);
      await askForCode(tester, email);
      final wait = find.textContaining('Send a new code in');
      expect(wait, findsOneWidget);
      expect(
        tester
            .widget<AppButton>(
              find.ancestor(of: wait, matching: find.byType(AppButton)),
            )
            .onPressed,
        isNull,
      );

      now = now.add(const Duration(seconds: 61));
      await tester.pump(const Duration(seconds: 1));
      await tapOn(tester, find.text('Send a new code'));
      expect(wait, findsOneWidget);
    });

    testWidgets('the email stays when changing the way to sign in', (
      tester,
    ) async {
      await open(tester);
      await askForCode(tester, email);
      await tapOn(tester, find.text('Change email or phone'));
      expect(find.text(email), findsOneWidget);
      await tapOn(tester, find.text('Use my password instead'));
      expect(find.text(email), findsOneWidget);
      await tester.enterText(field('Password'), 'travel123');
      await tapOn(tester, find.text('Sign in to TripLedger'));
      expect(find.text('Welcome back, Kshitiz'), findsOneWidget);
    });

    testWidgets('offline: says so and stays on the first step', (tester) async {
      await open(tester, mode: FakeMode.offline);
      await askForCode(tester, email);
      expect(find.textContaining('You are offline'), findsOneWidget);
      expect(find.byType(CodeField), findsNothing);
    });
  });

  group('sample data follows the rules in API.md', () {
    late DateTime now;
    late FakeStore store;
    late FakeAuthRepository auth;

    setUp(() {
      now = testNow();
      store = FakeStore(now: () => now, delay: Duration.zero);
      seedSampleData(store);
      store.currentUserId = null;
      auth = FakeAuthRepository(store);
    });

    Future<AuthSession> use(String code, {String as = email}) =>
        auth.loginWithCode(identifier: as, code: code);
    final refused = throwsA(
      isA<AppException>().having(
        (e) => e.code,
        'code',
        ErrorCode.unauthenticated,
      ),
    );

    test('works once', () async {
      await auth.requestLoginCode(email);
      expect((await use(FakeLoginCode.digits)).user.name, 'Kshitiz');
      await expectLater(use(FakeLoginCode.digits), refused);
    });

    test('expires after 10 minutes', () async {
      await auth.requestLoginCode(email);
      now = now.add(const Duration(minutes: 10));
      await expectLater(use(FakeLoginCode.digits), refused);
    });

    test('is thrown away after 5 wrong guesses', () async {
      await auth.requestLoginCode(email);
      for (var i = 0; i < 5; i++) {
        await expectLater(use('999999'), refused);
      }
      await expectLater(use(FakeLoginCode.digits), refused);
    });

    test('works only for the account it was sent to', () async {
      await auth.requestLoginCode(email);
      await expectLater(
        use(FakeLoginCode.digits, as: 'sagar@example.com'),
        refused,
      );
    });
  });
}
