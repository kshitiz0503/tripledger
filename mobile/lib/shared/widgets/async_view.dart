import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_tokens.dart';
import 'error_state.dart';
import 'loading_state.dart';
import 'offline_notice.dart';

/// Shows loading, error with retry, or content. While data reloads, the
/// content already on screen stays.
///
/// With no connection it shows a note over the content or, before there is any,
/// over the loading shapes. It then loads by itself.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.loadingLabel,
    required this.errorTitle,
    required this.onRetry,
    required this.builder,
    this.skeleton = SkeletonShape.rows,
    super.key,
  });

  final AsyncValue<T> value;
  final String loadingLabel;
  final String errorTitle;
  final VoidCallback onRetry;
  final List<Widget> Function(T data) builder;
  final SkeletonShape skeleton;

  @override
  Widget build(BuildContext context) {
    final error = value.error;
    final offline = error is AppException && error.code == ErrorCode.offline;
    if (error != null && !offline && !value.isLoading) {
      return ErrorState(
        title: errorTitle,
        message: AppException.messageOf(error),
        onRetry: onRetry,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        if (offline) OfflineNotice(onRetry: onRetry),
        // The keys keep what is typed when the note comes and goes.
        if (value.hasValue)
          Column(
            key: const ValueKey('content'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.lg,
            children: builder(value.requireValue),
          )
        else
          LoadingState(
            key: const ValueKey('loading'),
            label: loadingLabel,
            shape: skeleton,
          ),
      ],
    );
  }
}
