import 'package:flutter/material.dart';

/// Colours the design needs that [ColorScheme] has no slot for.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;

  const StatusColors({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
  });

  static const light = StatusColors(
    success: Color(0xFF1F6E4A),
    successContainer: Color(0xFFD6F0E1),
    onSuccessContainer: Color(0xFF0B3D26),
  );

  // The design's #1F6E4A only reaches 3:1 on the dark background.
  static const dark = StatusColors(
    success: Color(0xFF7FD6A4),
    successContainer: Color(0xFF0B3D26),
    onSuccessContainer: Color(0xFFD6F0E1),
  );

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>()!;

  @override
  StatusColors copyWith({
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
  }) {
    return StatusColors(
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
    );
  }

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer:
          Color.lerp(onSuccessContainer, other.onSuccessContainer, t)!,
    );
  }
}

/// Light and dark themes from the "Sleep-Safe Transit" design.
abstract final class AppTheme {
  static const headingFont = 'Plus Jakarta Sans';
  static const bodyFont = 'Instrument Sans';

  static final ThemeData lightTheme = _build(
    _lightScheme,
    StatusColors.light,
    cardColor: _lightScheme.surfaceContainerLowest,
  );

  static final ThemeData darkTheme = _build(
    _darkScheme,
    StatusColors.dark,
    cardColor: _darkScheme.surfaceContainerLow,
  );

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFFA62515),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFC83E2B),
    onPrimaryContainer: Color(0xFFFFF0EE),
    secondary: Color(0xFF845400),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFDAE39),
    onSecondaryContainer: Color(0xFF6C4400),
    tertiary: Color(0xFF005D81),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFF0077A4),
    onTertiaryContainer: Color(0xFFE9F5FF),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFFCF9F4),
    onSurface: Color(0xFF1C1C19),
    onSurfaceVariant: Color(0xFF59413D),
    surfaceDim: Color(0xFFDCDAD5),
    surfaceBright: Color(0xFFFCF9F4),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF6F3EE),
    surfaceContainer: Color(0xFFF0EDE9),
    surfaceContainerHigh: Color(0xFFEBE8E3),
    surfaceContainerHighest: Color(0xFFE5E2DD),
    outline: Color(0xFF8D706B),
    outlineVariant: Color(0xFFE1BFB9),
    inverseSurface: Color(0xFF31302D),
    onInverseSurface: Color(0xFFF3F0EB),
    inversePrimary: Color(0xFFFFB4A7),
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFFB4A7),
    onPrimary: Color(0xFF670400),
    primaryContainer: Color(0xFFC83E2B),
    onPrimaryContainer: Color(0xFFFFF0EE),
    secondary: Color(0xFFFFB959),
    onSecondary: Color(0xFF462B00),
    secondaryContainer: Color(0xFFC88200),
    onSecondaryContainer: Color(0xFF3D2400),
    tertiary: Color(0xFF80CFFF),
    onTertiary: Color(0xFF00344B),
    tertiaryContainer: Color(0xFF0077A4),
    onTertiaryContainer: Color(0xFFE9F5FF),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF131411),
    onSurface: Color(0xFFE5E2DD),
    onSurfaceVariant: Color(0xFFE1BFB9),
    surfaceDim: Color(0xFF131411),
    surfaceBright: Color(0xFF393936),
    surfaceContainerLowest: Color(0xFF0E0E0C),
    surfaceContainerLow: Color(0xFF1C1C19),
    surfaceContainer: Color(0xFF20201D),
    surfaceContainerHigh: Color(0xFF2A2A27),
    surfaceContainerHighest: Color(0xFF353532),
    outline: Color(0xFFA98A84),
    outlineVariant: Color(0xFF59413D),
    inverseSurface: Color(0xFFE5E2DD),
    onInverseSurface: Color(0xFF31302D),
    inversePrimary: Color(0xFFB02D1C),
  );

  static TextStyle _style(
    String family,
    double size,
    double lineHeight,
    FontWeight weight, [
    double letterSpacing = 0,
  ]) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      // Stop counts and minutes must not jitter as they change.
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Nothing is smaller than 14, including the design's 12px labels.
  static final _textTheme = TextTheme(
    displayLarge: _style(headingFont, 56, 60, FontWeight.w800, -1.2),
    displayMedium: _style(headingFont, 40, 46, FontWeight.w800, -0.8),
    displaySmall: _style(headingFont, 32, 38, FontWeight.w800, -0.5),
    headlineLarge: _style(headingFont, 28, 34, FontWeight.w700, -0.3),
    headlineMedium: _style(headingFont, 22, 28, FontWeight.w700, -0.2),
    headlineSmall: _style(headingFont, 18, 24, FontWeight.w700),
    titleLarge: _style(headingFont, 17, 22, FontWeight.w600),
    titleMedium: _style(bodyFont, 16, 22, FontWeight.w600),
    titleSmall: _style(bodyFont, 15, 20, FontWeight.w600),
    bodyLarge: _style(bodyFont, 16, 24, FontWeight.w400),
    bodyMedium: _style(bodyFont, 14, 20, FontWeight.w400),
    bodySmall: _style(bodyFont, 14, 20, FontWeight.w400),
    labelLarge: _style(bodyFont, 14, 18, FontWeight.w600, 0.1),
    labelMedium: _style(bodyFont, 14, 18, FontWeight.w600, 0.1),
    labelSmall: _style(bodyFont, 14, 18, FontWeight.w500, 0.1),
  );

  static ThemeData _build(
    ColorScheme scheme,
    StatusColors status, {
    required Color cardColor,
  }) {
    // A rounded rectangle rather than a stadium, so a label that wraps to
    // several lines at large text sizes stays inside the shape.
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 12);

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: bodyFont,
      textTheme: _textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      extensions: [status],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cardColor,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: _textTheme.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: buttonPadding,
          shape: buttonShape,
          side: BorderSide(color: scheme.outline),
          textStyle: _textTheme.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: buttonShape,
          textStyle: _textTheme.titleMedium,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: _textTheme.headlineMedium!.copyWith(
          color: scheme.onSurface,
        ),
        contentTextStyle: _textTheme.bodyLarge!.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }
}
