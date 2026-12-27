import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/feature_flags.dart';
import '../dev/gallery/gallery_routes.dart';
import '../features/auth/logic/session_controller.dart';
import '../features/auth/ui/screens/email_verification_screen.dart';
import '../features/auth/ui/screens/forgot_password_screen.dart';
import '../features/auth/ui/screens/login_screen.dart';
import '../features/auth/ui/screens/reset_password_screen.dart';
import '../features/balances/ui/screens/balances_screen.dart';
import '../features/balances/ui/screens/repayments_screen.dart';
import '../features/balances/ui/screens/settle_screen.dart';
import '../features/expenses/ui/screens/add_expense_screen.dart';
import '../features/expenses/ui/screens/dispute_screen.dart';
import '../features/expenses/ui/screens/edit_expense_screen.dart';
import '../features/expenses/ui/screens/expense_details_screen.dart';
import '../features/expenses/ui/screens/history_screen.dart';
import '../features/expenses/ui/screens/timeline_screen.dart';
import '../features/map/ui/screens/map_screen.dart';
import '../features/members/ui/screens/invitation_screen.dart';
import '../features/members/ui/screens/invite_screen.dart';
import '../features/members/ui/screens/members_screen.dart';
import '../features/notifications/ui/screens/notifications_screen.dart';
import '../features/profile/ui/screens/change_password_screen.dart';
import '../features/profile/ui/screens/privacy_screen.dart';
import '../features/profile/ui/screens/profile_screen.dart';
import '../features/reports/ui/screens/reports_screen.dart';
import '../features/sync/ui/screens/sync_queue_screen.dart';
import '../features/trips/ui/screens/create_trip_screen.dart';
import '../features/trips/ui/screens/home_screen.dart';
import '../features/trips/ui/screens/trip_dashboard_screen.dart';
import '../features/trips/ui/screens/trip_settings_screen.dart';
import '../shared/widgets/app_button.dart';
import '../shared/widgets/screen_header.dart';
import '../shared/widgets/state_panel.dart';
import 'app_shell.dart';
import 'app_strings.dart';
import 'config.dart';
import 'routes.dart';

/// Set by the gallery and tests, to open the app at one screen. Null means the
/// link the app was opened with, or home.
final initialLocationProvider = Provider<String?>((ref) => null);

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>();
  final sessionChanged = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanged.value++);

  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: ref.watch(initialLocationProvider) ?? AppRoutes.home,
    // Without this, a gallery preview would follow the link the phone opened
    // the app with, which can be the preview itself.
    overridePlatformDefaultLocation: ref.watch(initialLocationProvider) != null,
    refreshListenable: sessionChanged,
    redirect: (_, state) => _redirect(
      state,
      signedIn: ref.read(sessionProvider) != null,
      flags: ref.read(featureFlagsProvider),
    ),
    errorBuilder: (_, _) => const _PageMissing(),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => AppRoutes.home),
      ..._authRoutes,
      _tabs,
      ..._pages(rootKey),
      if (AppConfig.showGallery) ...galleryRoutes(rootKey),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanged.dispose();
  });
  return router;
});

const _signedOutOnly = {AppRoutes.login, AppRoutes.forgotPassword};

String? _redirect(
  GoRouterState state, {
  required bool signedIn,
  required FeatureFlags flags,
}) {
  final path = state.uri.path;
  if (path.startsWith(AppRoutes.gallery)) return null;
  final off =
      (!flags.passwordReset &&
          (path == AppRoutes.forgotPassword ||
              path == AppRoutes.resetPassword)) ||
      (!flags.notifications && path == AppRoutes.notifications) ||
      (!flags.history &&
          path.startsWith('/expense/') &&
          path.endsWith('/history'));
  if (off) return AppRoutes.home;
  if (path == AppRoutes.verifyEmail) {
    return flags.emailVerification ? null : AppRoutes.home;
  }
  if (path == AppRoutes.resetPassword || path.startsWith(AppRoutes.join(''))) {
    return null;
  }
  if (!signedIn) {
    if (_signedOutOnly.contains(path)) return null;
    // Come back to this page after signing in.
    return Uri(
      path: AppRoutes.login,
      queryParameters: path == '/' || path == AppRoutes.home
          ? null
          : {'next': state.uri.toString()},
    ).toString();
  }
  if (!_signedOutOnly.contains(path)) return null;
  final next = state.uri.queryParameters['next'];
  // Only pages inside this app.
  return next != null && next.startsWith('/') && !next.startsWith('//')
      ? next
      : AppRoutes.home;
}

final _authRoutes = [
  GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
  GoRoute(
    path: AppRoutes.forgotPassword,
    builder: (_, _) => const ForgotPasswordScreen(),
  ),
  GoRoute(
    path: AppRoutes.resetPassword,
    builder: (_, state) =>
        ResetPasswordScreen(token: state.uri.queryParameters['token'] ?? ''),
  ),
  GoRoute(
    path: AppRoutes.verifyEmail,
    builder: (_, state) => EmailVerificationScreen(
      email: state.uri.queryParameters['email'] ?? '',
    ),
  ),
];

String _tripId(GoRouterState state) => state.pathParameters['tripId']!;
String _id(GoRouterState state) => state.pathParameters['id']!;

final _tabs = StatefulShellRoute.indexedStack(
  builder: (_, _, shell) => AppShell(shell: shell),
  branches: [
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const HomeScreen(),
          routes: [
            GoRoute(
              path: 'trips/:tripId',
              builder: (_, state) => TripDashboardScreen(
                key: ValueKey(_tripId(state)),
                tripId: _tripId(state),
              ),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: AppRoutes.expenses,
          builder: (_, _) => const TimelineScreen(),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: AppRoutes.balances,
          builder: (_, _) => const BalancesScreen(),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, _) => const ProfileScreen(),
        ),
      ],
    ),
  ],
);

/// Pages that cover the bottom bar.
List<RouteBase> _pages(GlobalKey<NavigatorState> rootKey) {
  GoRoute page(String path, Widget Function(GoRouterState state) screen) =>
      GoRoute(
        path: path,
        parentNavigatorKey: rootKey,
        builder: (_, state) => screen(state),
      );
  return [
    page(
      AppRoutes.join(':code'),
      (state) => InvitationScreen(code: state.pathParameters['code']!),
    ),
    page(AppRoutes.createTrip, (_) => const CreateTripScreen()),
    page(
      AppRoutes.tripSettings(':tripId'),
      (state) => TripSettingsScreen(tripId: _tripId(state)),
    ),
    page(
      AppRoutes.tripMembers(':tripId'),
      (state) => MembersScreen(tripId: _tripId(state)),
    ),
    page(
      AppRoutes.tripInvite(':tripId'),
      (state) => InviteScreen(tripId: _tripId(state)),
    ),
    page(
      AppRoutes.tripReports(':tripId'),
      (state) => ReportsScreen(tripId: _tripId(state)),
    ),
    page(
      AppRoutes.tripMap(':tripId'),
      (state) => MapScreen(
        tripId: _tripId(state),
        expenseId: state.uri.queryParameters['expense'],
      ),
    ),
    page(
      AppRoutes.repayments(':tripId'),
      (state) => RepaymentsScreen(tripId: _tripId(state)),
    ),
    page('/trips/:tripId/settle', (state) {
      final query = state.uri.queryParameters;
      return SettleScreen(
        tripId: _tripId(state),
        from: query['from'] ?? '',
        to: query['to'] ?? '',
        amount: int.tryParse(query['amount'] ?? '') ?? 0,
      );
    }),
    page(AppRoutes.notifications, (_) => const NotificationsScreen()),
    page(AppRoutes.syncQueue, (_) => const SyncQueueScreen()),
    page(AppRoutes.privacy, (_) => const PrivacyScreen()),
    page(AppRoutes.changePassword, (_) => const ChangePasswordScreen()),
    page(AppRoutes.addExpense, (_) => const AddExpenseScreen()),
    page(
      AppRoutes.expense(':id'),
      (state) => ExpenseDetailsScreen(expenseId: _id(state)),
    ),
    page(
      AppRoutes.editExpense(':id'),
      (state) => EditExpenseScreen(expenseId: _id(state)),
    ),
    page(
      AppRoutes.expenseHistory(':id'),
      (state) => HistoryScreen(expenseId: _id(state)),
    ),
    page(
      AppRoutes.disputeExpense(':id'),
      (state) => DisputeScreen(expenseId: _id(state)),
    ),
  ];
}

class _PageMissing extends StatelessWidget {
  const _PageMissing();

  @override
  Widget build(BuildContext context) => AppScreen(
    header: const ScreenHeader(title: AppStrings.pageMissing),
    children: [
      StatePanel(
        icon: Icons.link_off,
        title: AppStrings.pageMissing,
        message: AppStrings.pageMissingMessage,
        actions: [
          AppButton(
            label: AppStrings.goHome,
            onPressed: () => context.go(AppRoutes.home),
          ),
        ],
      ),
    ],
  );
}
