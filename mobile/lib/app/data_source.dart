import 'package:flutter_riverpod/misc.dart' show Override;

import 'package:path_provider/path_provider.dart';

import '../core/config/feature_flags.dart';
import '../core/network/api_client.dart';
import '../core/network/session_store.dart';
import '../features/auth/logic/session_controller.dart';
import '../features/sync/data/queue_store.dart';
import '../features/auth/data/api_auth_repository.dart';
import '../features/balances/data/api_balance_repository.dart';
import '../features/expenses/data/api_expense_repository.dart';
import '../features/map/data/api_map_repository.dart';
import '../features/members/data/api_member_repository.dart';
import '../features/notifications/data/api_notification_repository.dart';
import '../features/profile/data/api_profile_repository.dart';
import '../features/reports/data/api_report_repository.dart';
import '../features/trips/data/api_trip_repository.dart';
import '../dev/fake_store.dart';
import '../dev/seed.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/fake_auth_repository.dart';
import '../features/balances/data/balance_repository.dart';
import '../features/balances/data/fake_balance_repository.dart';
import '../features/expenses/data/expense_repository.dart';
import '../features/expenses/data/fake_expense_repository.dart';
import '../features/map/data/fake_map_repository.dart';
import '../features/map/data/map_repository.dart';
import '../features/members/data/fake_member_repository.dart';
import '../features/members/data/member_repository.dart';
import '../features/notifications/data/fake_notification_repository.dart';
import '../features/notifications/data/notification_repository.dart';
import '../features/profile/data/fake_profile_repository.dart';
import '../features/profile/data/profile_repository.dart';
import '../features/reports/data/fake_report_repository.dart';
import '../features/reports/data/report_repository.dart';
import '../features/trips/data/fake_trip_repository.dart';
import '../features/trips/data/trip_repository.dart';
import 'config.dart';

/// The only place that chooses between sample data and the real API.
/// Reads the saved session first, so the app opens signed in.
Future<List<Override>> dataSourceOverrides() async =>
    switch (AppConfig.dataSource) {
      DataSource.fake => fakeOverrides(appFakeStore),
      DataSource.api => await apiOverrides(
        baseUrl: AppConfig.apiUrl,
        sessions: SessionStore(const KeychainValue('session')),
        queue: FileQueueStore(getApplicationSupportDirectory),
      ),
    };

Future<List<Override>> apiOverrides({
  required String baseUrl,
  required SessionStore sessions,
  required QueueStore? queue,
}) async {
  final api = ApiClient(baseUrl: baseUrl, sessions: sessions);
  final expenses = ApiExpenseRepository(api, now: DateTime.now);
  return [
    initialSessionProvider.overrideWithValue(await sessions.restore()),
    featureFlagsProvider.overrideWithValue(const FeatureFlags.currentApi()),
    queueStoreProvider.overrideWithValue(queue),
    authRepositoryProvider.overrideWithValue(ApiAuthRepository(api)),
    profileRepositoryProvider.overrideWithValue(ApiProfileRepository(api)),
    tripRepositoryProvider.overrideWithValue(
      ApiTripRepository(api, now: DateTime.now),
    ),
    memberRepositoryProvider.overrideWithValue(ApiMemberRepository(api)),
    expenseRepositoryProvider.overrideWithValue(expenses),
    balanceRepositoryProvider.overrideWithValue(ApiBalanceRepository(api)),
    reportRepositoryProvider.overrideWithValue(ApiReportRepository(api)),
    mapRepositoryProvider.overrideWithValue(ApiMapRepository(expenses)),
    notificationRepositoryProvider.overrideWithValue(
      ApiNotificationRepository(api),
    ),
  ];
}

/// Sample data of the running app. The gallery and tests make their own.
final appFakeStore = FakeStore()..load(seedSampleData);

List<Override> fakeOverrides(FakeStore store) => [
  authRepositoryProvider.overrideWithValue(FakeAuthRepository(store)),
  profileRepositoryProvider.overrideWithValue(FakeProfileRepository(store)),
  tripRepositoryProvider.overrideWithValue(FakeTripRepository(store)),
  memberRepositoryProvider.overrideWithValue(FakeMemberRepository(store)),
  expenseRepositoryProvider.overrideWithValue(FakeExpenseRepository(store)),
  balanceRepositoryProvider.overrideWithValue(FakeBalanceRepository(store)),
  reportRepositoryProvider.overrideWithValue(FakeReportRepository(store)),
  mapRepositoryProvider.overrideWithValue(FakeMapRepository(store)),
  notificationRepositoryProvider.overrideWithValue(
    FakeNotificationRepository(store),
  ),
];
