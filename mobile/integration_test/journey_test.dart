import 'package:flutter_test/flutter_test.dart';

import 'device.dart';
import 'journey.dart';

void main() {
  startDeviceTest();
  testWidgets('from login to settled', runJourney);
}
