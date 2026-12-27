import 'package:material_ui/material_ui.dart';

/// Colour tokens from the TripLedger design system.
///
/// Read them with `context.colors`. Screens must not use raw colour values.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.action,
    required this.onAction,
    required this.onActionMuted,
    required this.secondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.surface,
    required this.card,
    required this.surfaceLow,
    required this.surfaceContainer,
    required this.surfaceHigh,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.positive,
    required this.negative,
    required this.shadow,
  });

  /// High-emphasis text, such as totals.
  final Color primary;

  /// Fill of main buttons and the balance panel (`primary-container`).
  final Color action;
  final Color onAction;
  final Color onActionMuted;

  /// Links, focus and active controls.
  final Color secondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;

  final Color surface;

  /// `surface-container-lowest`.
  final Color card;
  final Color surfaceLow;
  final Color surfaceContainer;
  final Color surfaceHigh;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;

  /// Text for money owed to a person, and money a person owes.
  final Color positive;
  final Color negative;
  final Color shadow;

  // Status colours are the same in both themes.
  static const confirmed = Color(0xFF15803D);
  static const confirmedContainer = Color(0xFFDCFCE7);
  static const onConfirmedContainer = Color(0xFF14532D);
  static const pending = Color(0xFFC2410C);
  static const pendingContainer = Color(0xFFFFEDD5);
  static const onPendingContainer = Color(0xFF7C2D12);
  static const disputed = Color(0xFFBA1A1A);
  static const disputedContainer = Color(0xFFFFDAD6);
  static const onDisputedContainer = Color(0xFF93000A);
  static const onStatus = Color(0xFFFFFFFF);

  static const light = AppColors(
    primary: Color(0xFF001229),
    action: Color(0xFF0F2744),
    onAction: Color(0xFFFFFFFF),
    onActionMuted: Color(0xFFD4E3FF),
    secondary: Color(0xFF0051D5),
    secondaryContainer: Color(0xFFDBE1FF),
    onSecondaryContainer: Color(0xFF00174B),
    surface: Color(0xFFF8F9FF),
    card: Color(0xFFFFFFFF),
    surfaceLow: Color(0xFFEFF4FF),
    surfaceContainer: Color(0xFFE5EEFF),
    surfaceHigh: Color(0xFFDCE9FF),
    onSurface: Color(0xFF0B1C30),
    onSurfaceVariant: Color(0xFF44474D),
    outline: Color(0xFF74777E),
    outlineVariant: Color(0xFFC4C6CE),
    positive: confirmed,
    negative: disputed,
    shadow: Color(0x0D0B1C30),
  );

  static const dark = AppColors(
    primary: Color(0xFFB2C8ED),
    action: Color(0xFF0F2744),
    onAction: Color(0xFFD4E3FF),
    onActionMuted: Color(0xFFB2C8ED),
    secondary: Color(0xFFB4C5FF),
    secondaryContainer: Color(0xFF0053DB),
    onSecondaryContainer: Color(0xFFEEF0FF),
    surface: Color(0xFF031427),
    card: Color(0xFF000F21),
    surfaceLow: Color(0xFF0B1C30),
    surfaceContainer: Color(0xFF102034),
    surfaceHigh: Color(0xFF1B2B3F),
    onSurface: Color(0xFFD3E4FE),
    onSurfaceVariant: Color(0xFFC4C6CE),
    outline: Color(0xFF8E9198),
    outlineVariant: Color(0xFF44474D),
    // The mid-tone status colours are too dim for text on a dark surface.
    positive: confirmedContainer,
    negative: disputedContainer,
    shadow: Color(0x00000000),
  );

  @override
  AppColors copyWith() => this;

  /// The two themes switch directly, so there is nothing to blend.
  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
