import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'gallery_scenarios.dart';
import 'scenario_app.dart';

/// A scenario under a thin bar with theme and text size buttons.
class ScenarioPage extends StatefulWidget {
  const ScenarioPage(this.scenario, {super.key});

  final Scenario scenario;

  @override
  State<ScenarioPage> createState() => _ScenarioPageState();
}

class _ScenarioPageState extends State<ScenarioPage> {
  bool? _dark;
  bool _largeText = false;

  @override
  Widget build(BuildContext context) {
    final dark = _dark ?? Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    return Theme(
      data: dark ? AppTheme.dark : AppTheme.light,
      child: Builder(
        builder: (context) => Material(
          color: context.colors.surfaceHigh,
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close preview',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text(widget.scenario.name, style: AppText.labelMd),
                    ),
                    IconButton(
                      tooltip: 'Change theme',
                      icon: const Icon(Icons.contrast),
                      onPressed: () => setState(() => _dark = !dark),
                    ),
                    IconButton(
                      tooltip: 'Change text size',
                      icon: const Icon(Icons.format_size),
                      onPressed: () => setState(() => _largeText = !_largeText),
                    ),
                    const SizedBox(width: AppSpace.sm),
                  ],
                ),
              ),
              Expanded(
                child: MediaQuery(
                  data: media
                      .removePadding(removeTop: true)
                      .copyWith(
                        textScaler: _largeText
                            ? const TextScaler.linear(2)
                            : null,
                      ),
                  child: ScenarioApp(widget.scenario),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
