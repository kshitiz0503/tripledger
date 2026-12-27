import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import 'gallery_scenarios.dart';
import 'gallery_screen.dart';
import 'sample_data_page.dart';
import 'scenario_page.dart';
import 'shared_widgets_page.dart';

List<RouteBase> galleryRoutes(GlobalKey<NavigatorState> rootKey) => [
  GoRoute(
    path: AppRoutes.gallery,
    parentNavigatorKey: rootKey,
    builder: (_, _) => const GalleryScreen(),
    routes: [
      GoRoute(
        path: 'shared-widgets',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const SharedWidgetsPage(),
      ),
      GoRoute(
        path: 'sample-data',
        parentNavigatorKey: rootKey,
        builder: (_, _) => const SampleDataPage(),
      ),
      GoRoute(
        path: ':group/:index',
        parentNavigatorKey: rootKey,
        builder: (_, state) {
          final group = int.parse(state.pathParameters['group']!);
          final index = int.parse(state.pathParameters['index']!);
          return ScenarioPage(scenarioGroups[group].scenarios[index]);
        },
      ),
    ],
  ),
];
