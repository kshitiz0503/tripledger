import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: AppSize.avatarMd,
    height: AppSize.avatarMd,
    decoration: BoxDecoration(
      color: context.colors.action,
      borderRadius: AppRadius.control,
    ),
    child: Icon(
      Icons.receipt_long,
      size: AppSize.iconMd,
      color: context.colors.onAction,
    ),
  );
}
