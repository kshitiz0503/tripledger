import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripledger/features/trips/logic/trip_cover.dart';

void main() {
  TripCover cover(String destination, [String name = 'Trip']) =>
      TripCover.of(destination: destination, name: name);

  test('the photo suits the destination', () {
    expect(cover('Spiti Valley'), TripCover.spiti);
    expect(cover('Manali, Himachal Pradesh'), TripCover.mountains);
    expect(cover('Spiti, Himachal Pradesh'), TripCover.spiti);
    expect(cover('GOA'), TripCover.beach);
    expect(cover('Munnar'), TripCover.hills);
    expect(cover('Jaipur'), TripCover.fort);
    expect(cover('Office', 'Leh ride'), TripCover.lake);
    expect(cover('Somewhere'), TripCover.journey);
    // Whole words only.
    expect(cover('Goalpara'), TripCover.journey);
  });

  test('every photo is in the app', () {
    for (final cover in TripCover.values) {
      expect(File(cover.asset).existsSync(), isTrue, reason: cover.asset);
    }
  });
}
