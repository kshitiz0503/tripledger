import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/data_source.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  runApp(
    ProviderScope(
      // Errors are shown at once, with a button to try again.
      retry: (_, _) => null,
      overrides: await dataSourceOverrides(),
      child: const TripLedgerApp(intro: true),
    ),
  );
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final font in ['AfacadFlux', 'InstrumentSans', 'SplineSansMono']) {
    final text = await rootBundle.loadString('assets/fonts/$font-OFL.txt');
    yield LicenseEntryWithLineBreaks([font], text);
  }
}
