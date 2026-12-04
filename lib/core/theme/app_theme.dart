import 'package:flutter/material.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/returns/domain/return_request.dart';

/// Couleurs de RetouLink 2.0 : indigo profond, violet et accent cyan.
abstract final class AppColors {
  static const primary = Color(0xFF4F46E5);
  static const primaryDark = Color(0xFF312E81);
  static const primaryContainer = Color(0xFFEEF0FF);
  static const accent = Color(0xFF06B6D4);
  static const accentContainer = Color(0xFFCFFAFE);
  static const violet = Color(0xFF7C3AED);
  static const night = Color(0xFF1E1B4B);
  static const background = Color(0xFFF4F6FC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceVariant = Color(0xFFEEF1F8);
  static const ink = Color(0xFF0B1026);
  static const ink2 = Color(0xFF454C66);
  static const ink3 = Color(0xFF656C85);
  static const outline = Color(0xFFCDD3E1);
  static const divider = Color(0xFFE4E8F2);

  static const success = Color(0xFF15803D);
  static const danger = Color(0xFFB91C1C);
  static const dangerContainer = Color(0xFFFEE2E2);
  static const info = Color(0xFF3730A3);
  static const infoContainer = Color(0xFFE0E7FF);
}

/// Dégradés de la marque (en-têtes, logo, écran d'accueil).
abstract final class AppGradients {
  /// Nuit → indigo → violet : en-têtes et écran de connexion.
  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.night, Color(0xFF4338CA), AppColors.violet],
    stops: [0, 0.55, 1],
  );

  /// Indigo → cyan : logo et éléments mis en avant.
  static const accent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.accent],
  );
}

/// Ombre douce des cartes (remplace la bordure grise).
const softShadow = [
  BoxShadow(color: Color(0x14312E81), blurRadius: 18, offset: Offset(0, 6)),
  BoxShadow(color: Color(0x0A0B1026), blurRadius: 3, offset: Offset(0, 1)),
];

typedef BadgeColors = ({Color background, Color foreground});

/// Couleurs de badge (fond, texte) — contraste ≥ 4,5:1.
BadgeColors statusColors(ReturnStatus s) => switch (s) {
  ReturnStatus.pending => (
    background: const Color(0xFFFEF3C7),
    foreground: const Color(0xFFB45309),
  ),
  ReturnStatus.correction => (
    background: const Color(0xFFDBEAFE),
    foreground: const Color(0xFF1E40AF),
  ),
  ReturnStatus.approved => (
    background: const Color(0xFFDCFCE7),
    foreground: const Color(0xFF15803D),
  ),
  ReturnStatus.rejected => (
    background: const Color(0xFFFEE2E2),
    foreground: const Color(0xFFB91C1C),
  ),
  ReturnStatus.planned => (
    background: const Color(0xFFEDE9FE),
    foreground: const Color(0xFF6D28D9),
  ),
  ReturnStatus.collected => (
    background: const Color(0xFFE2E8F0),
    foreground: const Color(0xFF334155),
  ),
};

BadgeColors roleColors(UserRole r) => switch (r) {
  UserRole.store => (
    background: const Color(0xFFDBEAFE),
    foreground: const Color(0xFF1E40AF),
  ),
  UserRole.supplier => (
    background: const Color(0xFFEDE9FE),
    foreground: const Color(0xFF6D28D9),
  ),
  UserRole.driver => (
    background: const Color(0xFFFFEDD5),
    foreground: const Color(0xFFC2410C),
  ),
  UserRole.admin => (
    background: const Color(0xFFE2E8F0),
    foreground: const Color(0xFF334155),
  ),
};

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.primaryDark,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.ink2,
    outline: AppColors.outline,
    outlineVariant: AppColors.divider,
    error: AppColors.danger,
  );
  final radius12 = BorderRadius.circular(14);
  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
    borderRadius: radius12,
    borderSide: BorderSide(color: color, width: width),
  );
  const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
  final buttonShape = RoundedRectangleBorder(borderRadius: radius12);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    dividerColor: AppColors.divider,
    dividerTheme: const DividerThemeData(color: AppColors.divider, space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 3,
      shadowColor: const Color(0x40312E81),
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFEDEFF7)),
      ),
    ),
    // Transitions de page : fondu + glissement léger (Android, iOS, web).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      constraints: const BoxConstraints(minHeight: 52),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: const TextStyle(fontSize: 15, color: AppColors.ink3),
      prefixIconColor: AppColors.ink3,
      suffixIconColor: AppColors.ink3,
      border: field(AppColors.outline, 1),
      enabledBorder: field(AppColors.outline, 1),
      focusedBorder: field(AppColors.primary, 2),
      errorBorder: field(AppColors.danger, 2),
      focusedErrorBorder: field(AppColors.danger, 2),
      errorStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.danger,
      ),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        textStyle: label,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: AppColors.outline, width: 1.5),
        shape: buttonShape,
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 6,
      highlightElevation: 10,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      extendedSizeConstraints: const BoxConstraints.tightFor(height: 56),
      extendedTextStyle: label,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 74,
      indicatorColor: AppColors.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              )
            : const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.ink2,
              ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.ink2,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.night,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
