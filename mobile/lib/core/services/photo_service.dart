import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../features/expenses/data/models/attachment.dart';
import '../../features/expenses/data/models/expense.dart';

sealed class PhotoResult {
  const PhotoResult();
}

class PhotoTaken extends PhotoResult {
  const PhotoTaken(this.photo);
  final LocalPhoto photo;
}

class PhotoCancelled extends PhotoResult {
  const PhotoCancelled();
}

/// The user refused access to the camera or the gallery.
class PhotoRefused extends PhotoResult {
  const PhotoRefused();
}

class PhotoFailed extends PhotoResult {
  const PhotoFailed();
}

abstract interface class PhotoService {
  Future<PhotoResult> pick(PhotoSource source);
}

/// Uses the phone's own camera and gallery screens.
class PlatformPhotoService implements PhotoService {
  PlatformPhotoService(this._now);

  final DateTime Function() _now;
  final _picker = ImagePicker();

  /// The server also keeps photos at most 2,000 px wide.
  static const _maxEdge = 2000.0;
  static const _quality = 85;

  @override
  Future<PhotoResult> pick(PhotoSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: _maxEdge,
        maxHeight: _maxEdge,
        imageQuality: _quality,
        requestFullMetadata: false,
      );
      if (file == null) return const PhotoCancelled();
      final path = await _asJpeg(file.path);
      if (path == null) return const PhotoFailed();
      return PhotoTaken(
        LocalPhoto(
          path: path,
          source: source,
          size: await File(path).length(),
          capturedAt: source == PhotoSource.camera ? _now() : null,
        ),
      );
    } on PlatformException catch (error) {
      return error.code.contains('denied') || error.code.contains('restricted')
          ? const PhotoRefused()
          : const PhotoFailed();
    } on FileSystemException {
      return const PhotoFailed();
    }
  }

  /// The picker already shrinks the photo, and usually saves a JPEG. Pictures
  /// with transparency, such as screenshots, stay PNG and are converted here.
  static Future<String?> _asJpeg(String path) async {
    final bytes = await File(path).readAsBytes();
    if (bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) return path;
    final jpeg = await compute(_encodeJpeg, bytes);
    if (jpeg == null) return null;
    final folder = await Directory.systemTemp.createTemp('proof');
    final file = File('${folder.path}/photo.jpg');
    await file.writeAsBytes(jpeg);
    return file.path;
  }

  static Uint8List? _encodeJpeg(Uint8List bytes) {
    final image = img.decodeImage(bytes);
    if (image == null) return null;
    // Transparent areas become white instead of black.
    final page = img.Image(width: image.width, height: image.height)
      ..clear(img.ColorRgb8(255, 255, 255));
    return img.encodeJpg(img.compositeImage(page, image), quality: _quality);
  }
}

final photoServiceProvider = Provider<PhotoService>(
  (ref) => PlatformPhotoService(DateTime.now),
);
