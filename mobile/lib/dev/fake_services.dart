import '../core/services/location_service.dart';
import '../core/services/photo_service.dart';
import '../features/expenses/data/models/attachment.dart';
import '../features/expenses/data/models/expense.dart';

/// Camera and location stand-ins for the gallery and tests.
class FakePhotoService implements PhotoService {
  const FakePhotoService([
    this.result = const PhotoTaken(
      LocalPhoto(
        path: 'asset:assets/sample/dinner.jpg',
        source: PhotoSource.camera,
        size: 48000,
      ),
    ),
  ]);

  final PhotoResult result;

  @override
  Future<PhotoResult> pick(PhotoSource source) async => result;
}

class FakeLocationService implements LocationService {
  const FakeLocationService({
    this.start = LocationAccess.askable,
    this.answer = LocationAccess.granted,
    this.fix = const LocationFix(
      latitude: 32.2530,
      longitude: 77.1780,
      accuracyM: 12,
    ),
  });

  final LocationAccess start;
  final LocationAccess answer;
  final LocationFix? fix;

  @override
  Future<LocationAccess> access() async => start;

  @override
  Future<LocationAccess> request() async => answer;

  @override
  Future<LocationFix?> current() async => fix;

  @override
  Future<void> openSettings() async {}
}
