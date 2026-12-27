import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_text.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/screen_header.dart';

/// A gallery page with controls for the theme and text size.
class GalleryPreview extends StatefulWidget {
  const GalleryPreview({required this.title, required this.builder, super.key});

  final String title;
  final List<Widget> Function(BuildContext context) builder;

  @override
  State<GalleryPreview> createState() => _GalleryPreviewState();
}

class _GalleryPreviewState extends State<GalleryPreview> {
  bool? _dark;
  bool _largeText = false;

  @override
  Widget build(BuildContext context) {
    final dark = _dark ?? Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    return Theme(
      data: dark ? AppTheme.dark : AppTheme.light,
      child: MediaQuery(
        data: _largeText
            ? media.copyWith(textScaler: const TextScaler.linear(2))
            : media,
        child: Builder(
          builder: (context) => AppScreen(
            header: ScreenHeader(
              title: widget.title,
              leading: const HeaderBackButton(),
              actions: [
                AppIconButton(
                  icon: dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  label: dark ? 'Use light theme' : 'Use dark theme',
                  onPressed: () => setState(() => _dark = !dark),
                ),
                AppIconButton(
                  icon: _largeText ? Icons.text_decrease : Icons.text_increase,
                  label: _largeText ? 'Use normal text' : 'Use 200% text',
                  onPressed: () => setState(() => _largeText = !_largeText),
                ),
              ],
            ),
            children: widget.builder(context),
          ),
        ),
      ),
    );
  }
}

class GallerySection extends StatelessWidget {
  const GallerySection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.sm,
    children: [
      Semantics(header: true, child: Text(title, style: AppText.titleMd)),
      ...children,
    ],
  );
}
