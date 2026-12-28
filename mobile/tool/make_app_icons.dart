import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tripledger/shared/widgets/app_logo.dart';

/// Draws the iOS and Android app icons from the logo in the app. Run it after
/// changing the logo:
///
/// `flutter test tool/make_app_icons.dart`
void main() {
  Future<void> save(
    String path,
    int size,
    void Function(Canvas canvas, Size size) draw, {
    bool clear = false,
  }) async {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder), Size.square(size.toDouble()));
    final picture = await recorder.endRecording().toImage(size, size);
    final data = await picture.toByteData();
    final full = img.Image.fromBytes(
      width: size,
      height: size,
      bytes: data!.buffer,
      numChannels: 4,
    );
    // Apple refuses app icons that have transparency.
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(
        img.encodePng(clear ? full : full.convert(numChannels: 3)),
      );
  }

  testWidgets('app icons', (tester) async {
    await tester.runAsync(() async {
      const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final contents =
          jsonDecode(File('$ios/Contents.json').readAsStringSync()) as Map;
      for (final image in (contents['images'] as List).cast<Map>()) {
        final points = double.parse('${image['size']}'.split('x').first);
        final scale = int.parse('${image['scale']}'.replaceAll('x', ''));
        await save(
          '$ios/${image['filename']}',
          (points * scale).round(),
          const LogoPainter().paint,
        );
      }

      const android = 'android/app/src/main/res/mipmap';
      for (final (name, scale) in [
        ('mdpi', 1.0),
        ('hdpi', 1.5),
        ('xhdpi', 2.0),
        ('xxhdpi', 3.0),
        ('xxxhdpi', 4.0),
      ]) {
        await save(
          '$android-$name/ic_launcher.png',
          (48 * scale).round(),
          const LogoPainter().paint,
        );
        // Android cuts these to its own shape, so the mark stays in the middle.
        final layer = (108 * scale).round();
        await save(
          '$android-$name/ic_launcher_background.png',
          layer,
          const LogoPainter(mark: false, route: false).paint,
        );
        await save('$android-$name/ic_launcher_foreground.png', layer, (
          canvas,
          size,
        ) {
          const inner = 0.66;
          canvas.translate(
            size.width * (1 - inner) / 2,
            size.height * (1 - inner) / 2,
          );
          const LogoPainter(tile: false).paint(canvas, size * inner);
        }, clear: true);
      }
    });
  });
}
