import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_source.dart';
import '../../app/router.dart';
import '../../core/config/feature_flags.dart';
import '../../core/data/clock.dart';
import '../../core/services/location_service.dart';
import '../../core/services/photo_service.dart';
import '../../core/theme/app_theme.dart';
import '../../features/auth/data/models/user.dart';
import '../../features/auth/logic/session_controller.dart';
import '../../features/map/logic/map_providers.dart';
import '../../features/sync/logic/sync_queue.dart';
import '../../features/trips/logic/trip_providers.dart';
import '../fake_store.dart';
import 'gallery_scenarios.dart';

/// The real app, opened at one screen with its own private data.
///
/// The gallery shows it under a small bar, and widget tests use it too.
class ScenarioApp extends StatefulWidget {
  const ScenarioApp(
    this.scenario, {
    this.now,
    this.delay,
    this.mapTiles = true,
    super.key,
  });

  final Scenario scenario;
  final DateTime Function()? now;
  final Duration? delay;

  /// Tests have no network, so they turn map pictures off.
  final bool mapTiles;

  @override
  State<ScenarioApp> createState() => _ScenarioAppState();
}

class _ScenarioAppState extends State<ScenarioApp> {
  late final ProviderContainer _container = _createContainer();

  ProviderContainer _createContainer() {
    final scenario = widget.scenario;
    final store = FakeStore(now: widget.now);
    if (widget.delay != null) store.delay = widget.delay!;
    scenario.setUp(store);
    store
      ..mode = scenario.mode
      ..currentUserId = scenario.signedInAs;
    final user = store.accounts[scenario.signedInAs]?.user;
    return ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        ...fakeOverrides(store),
        if (widget.now != null) clockProvider.overrideWithValue(widget.now!),
        featureFlagsProvider.overrideWithValue(scenario.flags),
        mapTilesProvider.overrideWithValue(widget.mapTiles),
        initialTripProvider.overrideWithValue(scenario.openTrip),
        initialQueueProvider.overrideWithValue(scenario.queue),
        photoServiceProvider.overrideWithValue(scenario.photos),
        locationServiceProvider.overrideWithValue(scenario.location),
        initialLocationProvider.overrideWithValue(scenario.route),
        initialSessionProvider.overrideWithValue(
          user == null
              ? null
              : AuthSession(user: user, accessToken: '', refreshToken: ''),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).brightness == Brightness.dark
        ? AppTheme.dark
        : AppTheme.light;
    // Keeps the gallery's text size setting.
    Widget sized(BuildContext _, Widget? child) =>
        MediaQuery(data: MediaQuery.of(context), child: child!);
    final page = widget.scenario.page;
    return UncontrolledProviderScope(
      container: _container,
      child: page != null
          ? MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              builder: sized,
              home: page(),
            )
          : MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: theme,
              builder: sized,
              routerConfig: _container.read(routerProvider),
            ),
    );
  }
}
