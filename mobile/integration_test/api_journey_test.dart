import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/app/config.dart';
import 'package:tripledger/app/data_source.dart';
import 'package:tripledger/core/network/session_store.dart';
import 'package:tripledger/core/services/photo_service.dart';
import 'package:tripledger/dev/fake_services.dart';
import 'package:tripledger/features/expenses/data/models/attachment.dart';
import 'package:tripledger/features/expenses/data/models/expense.dart';

import 'device.dart';
import 'journey.dart';

/// The journey against a real, seeded backend, with the phone's real secure
/// storage. It writes data, so use a test database:
/// `--dart-define=API_URL=http://127.0.0.1:5055/api/v1`
void main() {
  startDeviceTest();
  testWidgets('real backend: from login to settled', (tester) async {
    const saved = KeychainValue('journey-test');
    await saved.write(null);
    final overrides = await apiOverrides(
      baseUrl: AppConfig.apiUrl,
      sessions: SessionStore(saved),
      queue: null,
    );
    final photo = await rootBundle.load('assets/sample/dinner.jpg');
    final file = File('${Directory.systemTemp.path}/journey.jpg')
      ..writeAsBytesSync(photo.buffer.asUint8List());
    await runJourneyWith(
      tester,
      overrides,
      FakePhotoService(
        PhotoTaken(
          LocalPhoto(
            path: file.path,
            source: PhotoSource.camera,
            size: photo.lengthInBytes,
          ),
        ),
      ),
    );
    // Signed in once, so the next start opens signed in.
    final restored = await SessionStore(saved).restore();
    expect(restored?.user.name, 'Kshitiz');
    await saved.write(null);
  });
}
