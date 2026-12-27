import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';
import 'app_tokens.dart';

abstract final class AppTheme {
  static final light = _build(AppColors.light, Brightness.light);
  static final dark = _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.action,
          brightness: brightness,
        ).copyWith(
          primary: c.secondary,
          onPrimary: c.surface,
          surface: c.surface,
          onSurface: c.onSurface,
          onSurfaceVariant: c.onSurfaceVariant,
          outline: c.outline,
          outlineVariant: c.outlineVariant,
          error: c.negative,
        );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: AppRadius.control,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.surface,
      fontFamily: AppText.bodyFamily,
      fontFamilyFallback: AppText.fallback,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [c],
      textTheme: const TextTheme(
        displaySmall: AppText.display,
        headlineMedium: AppText.headlineLg,
        headlineSmall: AppText.headlineMd,
        titleLarge: AppText.titleLg,
        titleMedium: AppText.titleMd,
        bodyLarge: AppText.bodyLg,
        bodyMedium: AppText.bodyMd,
        bodySmall: AppText.bodySm,
        labelLarge: AppText.labelLg,
        labelMedium: AppText.labelMd,
        labelSmall: AppText.labelSm,
      ).apply(bodyColor: c.onSurface, displayColor: c.onSurface),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        hintStyle: AppText.bodyMd.copyWith(color: c.onSurfaceVariant),
        errorStyle: AppText.bodySm.copyWith(color: c.negative),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
        border: border(c.outlineVariant),
        enabledBorder: border(c.outlineVariant),
        disabledBorder: border(c.outlineVariant),
        focusedBorder: border(c.secondary, 2),
        errorBorder: border(c.negative),
        focusedErrorBorder: border(c.negative, 2),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),
      dividerTheme: DividerThemeData(
        color: c.outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
