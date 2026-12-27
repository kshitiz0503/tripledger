import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../timeline_strings.dart';

/// Searches a moment after the typing stops, not on every letter.
class SearchField extends StatefulWidget {
  const SearchField({required this.onChanged, super.key});

  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  static const _pause = Duration(milliseconds: 300);
  final _text = TextEditingController();
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String text) {
    setState(() {});
    _timer?.cancel();
    _timer = Timer(_pause, () => widget.onChanged(text.trim()));
  }

  void _clear() {
    _text.clear();
    _timer?.cancel();
    setState(() {});
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: TimelineStrings.search,
    child: TextField(
      controller: _text,
      onChanged: _typed,
      textInputAction: TextInputAction.search,
      style: AppText.bodyMd,
      decoration: InputDecoration(
        hintText: TimelineStrings.searchHint,
        constraints: const BoxConstraints(minHeight: AppSize.touch),
        prefixIcon: const Icon(Icons.search, size: AppSize.iconMd),
        suffixIcon: _text.text.isEmpty
            ? null
            : IconButton(
                tooltip: TimelineStrings.clearSearch,
                icon: const Icon(Icons.close, size: AppSize.iconMd),
                onPressed: _clear,
              ),
      ),
    ),
  );
}
