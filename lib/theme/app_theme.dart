import 'package:material_ui/material_ui.dart';

/// Palette de l'application : papier, encre végétale et orange signal.
abstract final class AppColors {
  static const Color ink = Color(0xFF18261F);
  static const Color inkSoft = Color(0xFF2C3A34);
  static const Color pine = Color(0xFF173F35);
  static const Color pineDark = Color(0xFF0E2A23);
  static const Color moss = Color(0xFF2E6B57);
  static const Color mint = Color(0xFFDDEDE3);
  static const Color paper = Color(0xFFF7F3EA);
  static const Color cream = Color(0xFFFEFCF7);
  static const Color sand = Color(0xFFECE6D9);
  static const Color line = Color(0xFFDED7C8);
  static const Color muted = Color(0xFF6A766F);
  static const Color orange = Color(0xFFE95D2A);
  static const Color orangeDark = Color(0xFFC9491B);
  static const Color orangeSoft = Color(0xFFFCE6DB);
  static const Color blue = Color(0xFF1F6FEB);
  static const Color blueSoft = Color(0xFFE3EEFF);
  static const Color green = Color(0xFF237A57);
  static const Color greenSoft = Color(0xFFE2F2E9);
  static const Color danger = Color(0xFFB83A2E);
  static const Color dangerSoft = Color(0xFFF9E3DF);
}

TextStyle _text({
  required String family,
  required double size,
  FontWeight weight = FontWeight.w400,
  double? height,
  double? spacing,
  Color color = AppColors.ink,
}) {
  return TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    color: color,
  );
}

/// Style de texte pour les coordonnées et les chiffres.
const TextStyle monoStyle = TextStyle(
  fontFamily: 'DMMono',
  fontWeight: FontWeight.w400,
  color: AppColors.ink,
  fontFeatures: [FontFeature.tabularFigures()],
);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.pine,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.orange,
    onPrimary: Colors.white,
    secondary: AppColors.moss,
    onSecondary: Colors.white,
    surface: AppColors.paper,
    onSurface: AppColors.ink,
    error: AppColors.danger,
    onError: Colors.white,
    outline: AppColors.line,
  );

  final textTheme = TextTheme(
    displayLarge: _text(
      family: 'BarlowCondensed',
      size: 46,
      weight: FontWeight.w700,
      height: 0.95,
    ),
    displayMedium: _text(
      family: 'BarlowCondensed',
      size: 38,
      weight: FontWeight.w700,
      height: 0.98,
    ),
    headlineLarge: _text(
      family: 'BarlowCondensed',
      size: 32,
      weight: FontWeight.w700,
      height: 1,
    ),
    headlineMedium: _text(
      family: 'BarlowCondensed',
      size: 27,
      weight: FontWeight.w700,
      height: 1.02,
    ),
    headlineSmall: _text(
      family: 'BarlowCondensed',
      size: 23,
      weight: FontWeight.w600,
      height: 1.05,
    ),
    titleLarge: _text(
      family: 'Barlow',
      size: 20,
      weight: FontWeight.w700,
      spacing: -0.2,
    ),
    titleMedium: _text(
      family: 'Barlow',
      size: 16,
      weight: FontWeight.w600,
    ),
    titleSmall: _text(
      family: 'Barlow',
      size: 14,
      weight: FontWeight.w600,
    ),
    bodyLarge: _text(family: 'Barlow', size: 16, height: 1.35),
    bodyMedium: _text(family: 'Barlow', size: 14, height: 1.4),
    bodySmall: _text(
      family: 'Barlow',
      size: 12.5,
      height: 1.35,
      color: AppColors.muted,
    ),
    labelLarge: _text(family: 'Barlow', size: 15, weight: FontWeight.w600),
    labelMedium: _text(family: 'Barlow', size: 13, weight: FontWeight.w600),
    labelSmall: _text(
      family: 'Barlow',
      size: 11,
      weight: FontWeight.w600,
      spacing: 0.9,
      color: AppColors.muted,
    ),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.paper,
    fontFamily: 'Barlow',
    textTheme: textTheme,
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.line,
        disabledForegroundColor: AppColors.muted,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        elevation: 0,
        textStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: const BorderSide(color: AppColors.line),
        backgroundColor: AppColors.cream,
        textStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.pine,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.cream,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(
        fontFamily: 'Barlow',
        fontSize: 15,
        color: AppColors.muted,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.orange, width: 1.6),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.orange,
      inactiveTrackColor: AppColors.line,
      thumbColor: AppColors.orange,
      overlayColor: AppColors.orange.withValues(alpha: 0.12),
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
      tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 2),
      activeTickMarkColor: AppColors.cream,
      inactiveTickMarkColor: AppColors.line,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.orange,
      linearTrackColor: AppColors.sand,
      circularTrackColor: AppColors.sand,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: const TextStyle(
        fontFamily: 'Barlow',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.cream,
        height: 1.3,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
  );
}
