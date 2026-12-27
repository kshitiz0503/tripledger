import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

abstract interface class ShareService {
  Future<void> shareText(String text);
  Future<void> shareFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  });
}

/// Uses the phone's own share sheet.
class PlatformShareService implements ShareService {
  const PlatformShareService();

  /// iPads open the share sheet as a bubble and need to know where.
  static Rect get _origin {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final size = view.physicalSize / view.devicePixelRatio;
    return Rect.fromLTWH(0, 0, size.width, size.height / 2);
  }

  @override
  Future<void> shareText(String text) => SharePlus.instance.share(
    ShareParams(text: text, sharePositionOrigin: _origin),
  );

  @override
  Future<void> shareFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) => SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType)],
      fileNameOverrides: [name],
      sharePositionOrigin: _origin,
    ),
  );
}

final shareServiceProvider = Provider<ShareService>(
  (ref) => const PlatformShareService(),
);
