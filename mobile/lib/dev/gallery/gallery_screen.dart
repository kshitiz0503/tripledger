import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../shared/widgets/app_row.dart';
import '../../shared/widgets/screen_header.dart';
import '../../shared/widgets/section_header.dart';
import 'gallery_scenarios.dart';

/// Lists every screen and state. Debug builds only.
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) => AppScreen(
    header: const ScreenHeader(
      title: 'Gallery',
      subtitle: 'Debug builds only. "Off" marks features with no backend.',
      leading: HeaderBackButton(),
    ),
    children: [
      RowGroup(
        children: [
          AppRow.link(
            icon: Icons.widgets_outlined,
            title: 'Shared widgets',
            onTap: () => context.push('${AppRoutes.gallery}/shared-widgets'),
          ),
          AppRow.link(
            icon: Icons.storage_outlined,
            title: 'Sample data',
            subtitle: 'Offline mode, errors and sample accounts',
            onTap: () => context.push('${AppRoutes.gallery}/sample-data'),
          ),
        ],
      ),
      for (final (g, group) in scenarioGroups.indexed) ...[
        SectionHeader(group.title),
        RowGroup(
          children: [
            for (final (i, scenario) in group.scenarios.indexed)
              AppRow.link(
                icon: Icons.phone_iphone,
                title: scenario.name,
                onTap: () => context.push('${AppRoutes.gallery}/$g/$i'),
              ),
          ],
        ),
      ],
    ],
  );
}
