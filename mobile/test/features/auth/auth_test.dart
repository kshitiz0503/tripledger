import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/features/auth/logic/auth_validation.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  const signedOut = Scenario('', AppRoutes.home, signedInAs: null);

  Future<void> open(WidgetTester tester, Scenario scenario) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(tester, scenario);
  }

  test('identifiers', () {
    expect(AuthValidation.normalIdentifier('98765 43210'), '+919876543210');
    expect(AuthValidation.normalIdentifier(' A@B.com '), 'a@b.com');
    expect(AuthValidation.identifier('a@b.com'), isNull);
    expect(AuthValidation.identifier('+44 7911 123456'), isNull);
    for (final text in ['', 'abc', 'a@b', '12345']) {
      expect(AuthValidation.identifier(text), isNotNull, reason: text);
    }
  });

  testWidgets('sign in: wrong input, wrong password, then right', (
    tester,
  ) async {
    await open(tester, signedOut);
    await tapOn(tester, find.text('Sign in to TripLedger'));
    expect(find.text('Enter your email or phone.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(field('Email or phone'), 'kshitiz@example.com');
    await tester.enterText(field('Password'), 'wrong-one');
    await tapOn(tester, find.text('Sign in to TripLedger'));
    expect(
      find.text('The email, phone or password is not right.'),
      findsOneWidget,
    );

    await tester.enterText(field('Password'), 'travel123');
    await tapOn(tester, find.text('Sign in to TripLedger'));
    expect(find.text('Welcome back, Kshitiz'), findsOneWidget);
  });

  testWidgets('register: checks, a taken email, then a new account', (
    tester,
  ) async {
    await open(tester, signedOut);
    await tapOn(tester, find.text('Create account'));
    await tester.enterText(field('Password'), 'short');
    await tapOn(tester, find.text('Create TripLedger account'));
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Use at least 8 characters.'), findsOneWidget);

    await tester.enterText(field('Full name'), 'Neha');
    await tester.enterText(field('Email or phone'), 'sagar@example.com');
    await tester.enterText(field('Password'), 'long-enough');
    await tapOn(tester, find.text('Create TripLedger account'));
    expect(find.textContaining('already exists'), findsOneWidget);

    await tester.enterText(field('Email or phone'), '9876543210');
    await tapOn(tester, find.text('Create TripLedger account'));
    expect(find.text('Welcome back, Neha'), findsOneWidget);
    expect(find.text('No trips yet'), findsOneWidget);
  });

  testWidgets('forgot password never says whether the account exists', (
    tester,
  ) async {
    await open(tester, signedOut);
    await tapOn(tester, find.text('Forgot password?'));
    await tester.enterText(field('Email or phone'), 'nobody@example.com');
    await tapOn(tester, find.text('Send reset link'));
    expect(
      find.textContaining('If an account uses nobody@example.com'),
      findsOneWidget,
    );
    await tapOn(tester, find.text('Return to sign in'));
    expect(find.text('Sign in to TripLedger'), findsOneWidget);
  });

  testWidgets('set a new password, and an expired link', (tester) async {
    Scenario named(String name) =>
        scenarioGroups.first.scenarios.firstWhere((s) => s.name == name);
    await open(tester, named('Set a new password'));
    await tester.enterText(field('New password'), 'new-password');
    await tester.enterText(field('Repeat new password'), 'different');
    await tapOn(tester, find.text('Save new password'));
    expect(find.text('The two passwords do not match.'), findsOneWidget);
    await tester.enterText(field('Repeat new password'), 'new-password');
    await tapOn(tester, find.text('Save new password'));
    expect(find.text('Password changed'), findsOneWidget);

    await open(tester, named('Set a new password: expired link'));
    await tester.enterText(field('New password'), 'new-password');
    await tester.enterText(field('Repeat new password'), 'new-password');
    await tapOn(tester, find.text('Save new password'));
    expect(find.text('Request a new link'), findsOneWidget);
  });

  testWidgets('Apple and Google are hidden in the app', (tester) async {
    await open(tester, signedOut);
    expect(find.text('Apple'), findsNothing);
    expect(find.text('Google'), findsNothing);
  });
}
