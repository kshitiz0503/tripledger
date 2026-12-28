import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/intro/intro.dart';
import '../features/notifications/logic/notification_watcher.dart';
import '../features/sync/logic/sync_queue.dart';
import 'config.dart';
import 'router.dart';

class TripLedgerApp extends ConsumerStatefulWidget {
  const TripLedgerApp({this.intro = false, super.key});

  /// Plays the opening animation.
  final bool intro;

  @override
  ConsumerState<TripLedgerApp> createState() => _TripLedgerAppState();
}

class _TripLedgerAppState extends ConsumerState<TripLedgerApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final watcher = ref.read(notificationWatcherProvider)..start();
    // Coming back to the app is a good moment to try the offline queue, and to
    // see what the others did.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(syncQueueProvider.notifier).syncAll().ignore();
        watcher
          ..start()
          ..check().ignore();
      },
      onHide: watcher.stop,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: AppConfig.appName,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    routerConfig: ref.watch(routerProvider),
    builder: (context, child) => widget.intro ? Intro(child: child!) : child!,
  );
}
