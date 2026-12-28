import 'package:flutter/widgets.dart';

import '../../app/routes.dart';
import '../../core/config/feature_flags.dart';
import '../../core/services/location_service.dart';
import '../../core/services/photo_service.dart';
import '../../features/expenses/data/models/attachment.dart';
import '../../features/expenses/data/models/expense.dart';
import '../../features/sync/logic/sync_queue.dart';
import '../../features/auth/ui/screens/login_screen.dart';
import '../fake_services.dart';
import '../fake_store.dart';
import '../seed.dart';
import 'expense_scenarios.dart';
import 'money_scenarios.dart';

/// One screen in one state: where the app opens, and the data behind it.
class Scenario {
  const Scenario(
    this.name,
    this.route, {
    this.setUp = seedSampleData,
    this.mode = FakeMode.normal,
    this.signedInAs = Seed.kshitiz,
    this.flags = const FeatureFlags(),
    this.openTrip,
    this.queue = const [],
    this.photos = const FakePhotoService(),
    this.location = const FakeLocationService(),
    this.page,
  });

  /// A screen that has no route of its own, such as the split screen.
  const Scenario.page(
    this.name,
    Widget Function() this.page, {
    this.photos = const FakePhotoService(),
  }) : route = '',
       setUp = seedSampleData,
       mode = FakeMode.normal,
       signedInAs = Seed.kshitiz,
       flags = const FeatureFlags(),
       openTrip = null,
       queue = const [],
       location = const FakeLocationService();

  final String name;
  final String route;
  final void Function(FakeStore store) setUp;
  final FakeMode mode;
  final String? signedInAs;
  final FeatureFlags flags;

  /// The trip the Expenses, Add and Balances tabs start with.
  final String? openTrip;
  final List<QueueItem> queue;
  final PhotoService photos;
  final LocationService location;
  final Widget Function()? page;
}

class ScenarioGroup {
  const ScenarioGroup(this.title, this.scenarios);
  final String title;
  final List<Scenario> scenarios;
}

/// Loading, error and content for a screen that loads data.
List<Scenario> loadStates(
  String name,
  String route, {
  String? openTrip = Seed.manali,
  void Function(FakeStore store) setUp = seedSampleData,
}) => [
  Scenario(name, route, openTrip: openTrip, setUp: setUp),
  Scenario(
    '$name: loading',
    route,
    openTrip: openTrip,
    setUp: setUp,
    mode: FakeMode.hanging,
  ),
  Scenario(
    '$name: error',
    route,
    openTrip: openTrip,
    setUp: setUp,
    mode: FakeMode.failing,
  ),
  Scenario(
    '$name: no internet',
    route,
    openTrip: openTrip,
    setUp: setUp,
    mode: FakeMode.offline,
  ),
];

final scenarioGroups = [
  const ScenarioGroup('Sign in', [
    Scenario('Sign in and create account', AppRoutes.login, signedInAs: null),
    Scenario(
      'Sign in: with Apple and Google (off)',
      AppRoutes.login,
      signedInAs: null,
      flags: FeatureFlags.all(),
    ),
    Scenario.page('Sign in: email me a code', _codeSignIn),
    Scenario.page('Sign in: enter the code', _codeSent),
    Scenario('Forgot password', AppRoutes.forgotPassword, signedInAs: null),
    Scenario(
      'Set a new password',
      '${AppRoutes.resetPassword}?token=$galleryToken',
      signedInAs: null,
      setUp: _withResetToken,
    ),
    Scenario(
      'Set a new password: expired link',
      '${AppRoutes.resetPassword}?token=old',
      signedInAs: null,
    ),
    Scenario(
      'Verify email (off)',
      '${AppRoutes.verifyEmail}?email=kshitiz@example.com',
      flags: FeatureFlags.all(),
    ),
  ]),
  ScenarioGroup('Home and trips', [
    ...loadStates('Home', AppRoutes.home, openTrip: null),
    const Scenario('Home: empty', AppRoutes.home, setUp: addSampleAccounts),
    const Scenario('Create trip', AppRoutes.createTrip),
    ...loadStates('Trip', AppRoutes.trip(Seed.manali)),
    Scenario(
      'Trip: no expenses',
      AppRoutes.trip(Seed.manali),
      setUp: withoutExpenses,
    ),
    Scenario(
      'Trip: archived',
      AppRoutes.trip(Seed.manali),
      setUp: withArchivedTrip,
    ),
    ...loadStates('Trip settings', AppRoutes.tripSettings(Seed.manali)),
    Scenario(
      'Trip settings: not an admin',
      AppRoutes.tripSettings(Seed.manali),
      signedInAs: Seed.mohit,
    ),
    const Scenario(
      'Home: with a chosen trip photo',
      AppRoutes.home,
      setUp: _withCover,
    ),
  ]),
  ScenarioGroup('Members and invites', [
    ...loadStates('Members', AppRoutes.tripMembers(Seed.manali)),
    Scenario(
      'Members: not an admin',
      AppRoutes.tripMembers(Seed.manali),
      signedInAs: Seed.mohit,
    ),
    ...loadStates(
      'Invite',
      AppRoutes.tripInvite(Seed.goa),
      setUp: _withInvites,
    ),
    Scenario('Invite: no link yet', AppRoutes.tripInvite(Seed.manali)),
    ...loadStates(
      'Invitation',
      AppRoutes.join(galleryInvite),
      setUp: _withInvites,
    ).map(_asMohit),
    Scenario(
      'Invitation: with decline (off)',
      AppRoutes.join(galleryInvite),
      signedInAs: Seed.mohit,
      setUp: _withInvites,
      flags: const FeatureFlags.all(),
    ),
    Scenario(
      'Invitation: signed out',
      AppRoutes.join(galleryInvite),
      signedInAs: null,
      setUp: _withInvites,
    ),
    Scenario(
      'Invitation: already a member',
      AppRoutes.join(galleryInvite),
      setUp: _withInvites,
    ),
    Scenario(
      'Invitation: expired or revoked',
      AppRoutes.join(galleryRevokedInvite),
      signedInAs: Seed.mohit,
      setUp: _withInvites,
    ),
    Scenario(
      'Invitation: not found',
      AppRoutes.join('unknown0'),
      signedInAs: Seed.mohit,
    ),
  ]),
  ...expenseScenarios,
  ...moneyScenarios,
];

Scenario _asMohit(Scenario s) => Scenario(
  s.name,
  s.route,
  setUp: s.setUp,
  mode: s.mode,
  signedInAs: Seed.mohit,
);

// ---- data for single scenarios

const galleryToken = 'gallery-token';
const galleryInvite = 'goa2026abc';
const galleryRevokedInvite = 'goa2026old';

Widget _codeSignIn() => const LoginScreen(startWithCode: true);
Widget _codeSent() => const LoginScreen(codeSentTo: 'kshitiz@example.com');

void _withCover(FakeStore store) {
  seedSampleData(store);
  store.photos['cover'] = FakePhoto(
    Attachment(
      id: 'cover',
      source: PhotoSource.gallery,
      mimeType: 'image/jpeg',
      size: 1,
      uploadedAt: store.now(),
    ),
    tripId: Seed.manali,
    url: 'asset:assets/covers/lake.jpg',
  );
  store.trips[Seed.manali]!.coverId = 'cover';
}

void _withResetToken(FakeStore store) {
  seedSampleData(store);
  store
    ..resetToken = galleryToken
    ..resetUserId = Seed.kshitiz;
}

void withoutExpenses(FakeStore store) {
  seedSampleData(store);
  store.expenses.removeWhere((_, e) => e.tripId == Seed.manali);
  store.notifications.clear();
}

void withArchivedTrip(FakeStore store) {
  seedSampleData(store);
  store.trips[Seed.manali]!.archivedAt = store.now();
}

void _withInvites(FakeStore store) {
  seedSampleData(store);
  store.addInvite(Seed.goa, galleryInvite);
  store.addInvite(Seed.goa, galleryRevokedInvite).revoked = true;
}
