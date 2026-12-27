import 'package:flutter/widgets.dart';
import 'package:integration_test/integration_test.dart';

/// Prepares a test that runs on a phone.
void startDeviceTest() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  // iOS can turn accessibility on in the middle of a test, and the test tool
  // reports that as an error of its own.
  WidgetsBinding.instance.platformDispatcher.onSemanticsEnabledChanged = null;
}
