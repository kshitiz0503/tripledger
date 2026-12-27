import 'dart:io';

import 'package:flutter/widgets.dart';

/// Photos come from the server (`https:`), from this phone (`file:`), or from
/// the bundled samples (`asset:`).
ImageProvider imageFromUrl(String url, {int? cacheWidth}) {
  final uri = Uri.parse(url);
  final ImageProvider image = switch (uri.scheme) {
    'asset' => AssetImage(uri.path),
    'file' => FileImage(File.fromUri(uri)),
    _ => NetworkImage(url),
  };
  return cacheWidth == null ? image : ResizeImage(image, width: cacheWidth);
}
