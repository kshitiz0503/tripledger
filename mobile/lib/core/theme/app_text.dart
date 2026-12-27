import 'package:flutter/painting.dart';

/// Type tokens. Colour comes from the surrounding theme.
abstract final class AppText {
  static const displayFamily = 'AfacadFlux';
  static const bodyFamily = 'InstrumentSans';
  static const monoFamily = 'SplineSansMono';

  /// Instrument Sans and Spline Sans Mono have no rupee sign. Afacad Flux does,
  /// so the sign looks the same on iOS and Android.
  static const fallback = [displayFamily];
  static const _tabular = [FontFeature.tabularFigures()];

  static const display = TextStyle(
    fontFamily: displayFamily,
    fontSize: 30,
    height: 36 / 30,
    letterSpacing: -0.4,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );
  static const headlineLg = TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    height: 30 / 24,
    letterSpacing: -0.25,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );
  static const headlineMd = TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: -0.15,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );
  static const titleLg = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 18,
    height: 24 / 18,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w600,
  );
  static const titleMd = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
  );
  static const bodyLg = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w400,
  );
  static const bodyMd = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
  );
  static const bodySm = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.1,
    fontWeight: FontWeight.w400,
  );
  static const labelLg = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.1,
    fontWeight: FontWeight.w600,
  );
  static const labelMd = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w600,
  );
  static const labelSm = TextStyle(
    fontFamily: bodyFamily,
    fontFamilyFallback: fallback,
    fontSize: 12,
    height: 14 / 12,
    letterSpacing: 0.25,
    fontWeight: FontWeight.w600,
  );
  static const monoMd = TextStyle(
    fontFamily: monoFamily,
    fontFamilyFallback: fallback,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );
  static const monoSm = TextStyle(
    fontFamily: monoFamily,
    fontFamilyFallback: fallback,
    fontSize: 12,
    height: 14 / 12,
    fontWeight: FontWeight.w500,
    fontFeatures: _tabular,
  );
}
