import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_tokens.dart';
import 'error_state.dart';
import 'loading_state.dart';

/// Shows loading, error with retry, or content. While data reloads, the
/// content already on screen stays.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.loadingLabel,
    required this.errorTitle,
    required this.onRetry,
    required this.builder,
    super.key,
  });

  final AsyncValue<T> value;
  final String loadingLabel;
  final String errorTitle;
  final VoidCallback onRetry;
  final List<Widget> Function(T data) builder;

  @override
  Widget build(BuildContext context) => switch (value) {
    AsyncValue(hasError: true, :final error!, isLoading: false) => ErrorState(
      title: errorTitle,
      message: AppException.messageOf(error),
      onRetry: onRetry,
    ),
    AsyncValue(hasValue: true, :final value) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: builder(value as T),
    ),
    _ => LoadingState(label: loadingLabel),
  };
}
