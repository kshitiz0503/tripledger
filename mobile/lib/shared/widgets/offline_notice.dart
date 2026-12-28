import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'info_banner.dart';
import 'state_panel.dart';

/// Says there is no connection, and keeps trying while it is on screen.
class OfflineNotice extends StatefulWidget {
  const OfflineNotice({required this.onRetry, super.key});

  final VoidCallback onRetry;

  static const title = 'No internet connection';
  static const message = 'This will load by itself when you are back online.';
  static const interval = Duration(seconds: 5);

  @override
  State<OfflineNotice> createState() => _OfflineNoticeState();
}

class _OfflineNoticeState extends State<OfflineNotice> {
  late final Timer _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(OfflineNotice.interval, (_) {
      if (_visible) widget.onRetry();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Off for a tab that is not showing.
    _visible = TickerMode.valuesOf(context).enabled;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: const InfoBanner(
      OfflineNotice.message,
      title: OfflineNotice.title,
      icon: Icons.wifi_off,
      tone: PanelTone.warning,
    ),
  );
}
