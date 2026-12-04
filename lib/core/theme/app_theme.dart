import 'package:flutter/material.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/returns/domain/return_request.dart';

/// Couleurs de RetouLink 3 : encre, papier crème, citron et violet.
abstract final class AppColors {
  static const primary = Color(0xFF6C3BFF);
  static const primaryDark = Color(0xFF3A1F9E);
  static const primaryContainer = Color(0xFFEDE8FF);
  static const lime = Color(0xFFD4FF3F);
  static const accent = lime;
  static const accentContainer = Color(0xFFF1FFC4);
  static const violet = Color(0xFF6C3BFF);
  static const night = Color(0xFF141218);
  static const background = Color(0xFFF4F0E8);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceVariant = Color(0xFFECE6DA);
  static const ink = Color(0xFF141218);
  static const ink2 = Color(0xFF4A463F);
  static const ink3 = Color(0xFF7A756B);
  static const outline = Color(0xFFD9D2C4);
  static const divider = Color(0xFFE7E0D2);

  /// Gris des textes secondaires sur fond sombre.
  static const onDarkMuted = Color(0xFF9C98AE);

  static const success = Color(0xFF15803D);
  static const danger = Color(0xFFC81E3A);
  static const dangerContainer = Color(0xFFFFE4E8);
  static const info = Color(0xFF3A1F9E);
  static const infoContainer = Color(0xFFEDE8FF);
}

/// Polices : Bricolage Grotesque (texte) et Instrument Serif italique
/// (quelques mots mis en avant dans les grands titres).
abstract final class AppFonts {
  static const sans = 'Bricolage';
  static const serif = 'InstrumentSerif';

  /// Mot mis en avant : italique à empattements, un peu plus grand.
  static TextStyle accent(double size, {Color color = AppColors.ink}) => TextStyle(
    fontFamily: serif,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w400,
    fontSize: size * 1.12,
    letterSpacing: 0,
    height: 1.05,
    color: color,
  );
}

/// Fonds sombres de la marque (en-têtes, écran d'accueil).
abstract final class AppGradients {
  /// Encre → prune : en-têtes et écran de connexion.
  static const brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.night, Color(0xFF231C33), Color(0xFF2E2147)],
    stops: [0, 0.6, 1],
  );

  /// Citron : logo et éléments mis en avant.
  static const accent = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.lime, Color(0xFFB8F02A)],
  );

  /// Voile sombre posé sur les photos d'en-tête (lisibilité du texte).
  static const photoScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xD0141218), Color(0x40141218), Color(0xE6141218)],
    stops: [0, 0.45, 1],
  );
}

/// Ombre douce des cartes.
const softShadow = [
  BoxShadow(color: Color(0x0F141218), blurRadius: 16, offset: Offset(0, 6)),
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
    secondary: AppColors.ink,
    onSecondary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.ink2,
    outline: AppColors.outline,
    outlineVariant: AppColors.divider,
    error: AppColors.danger,
  );
  final radius = BorderRadius.circular(18);
  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
    borderRadius: radius,
    borderSide: BorderSide(color: color, width: width),
  );
  const label = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );
  const pill = StadiumBorder();
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: AppFonts.sans);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    dividerColor: AppColors.divider,
    textTheme: base.textTheme.apply(
      fontFamily: AppFonts.sans,
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.sans,
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: AppColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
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
      constraints: const BoxConstraints(minHeight: 54),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: const TextStyle(fontSize: 15, color: AppColors.ink3),
      prefixIconColor: AppColors.ink3,
      suffixIconColor: AppColors.ink3,
      border: field(Colors.transparent, 1),
      enabledBorder: field(Colors.transparent, 1),
      focusedBorder: field(AppColors.ink, 1.6),
      errorBorder: field(AppColors.danger, 1.6),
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
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.surfaceVariant,
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        shape: pill,
        textStyle: label,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        side: const BorderSide(color: AppColors.ink, width: 1.4),
        shape: pill,
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(48, 48),
        shape: pill,
        textStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.lime,
      foregroundColor: AppColors.ink,
      elevation: 0,
      highlightElevation: 2,
      shape: const StadiumBorder(),
      extendedSizeConstraints: const BoxConstraints.tightFor(height: 58),
      extendedTextStyle: label,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.night,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: AppColors.lime,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: AppFonts.sans,
          fontSize: 11.5,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? Colors.white : AppColors.onDarkMuted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected) ? AppColors.ink : AppColors.onDarkMuted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.night,
      contentTextStyle: const TextStyle(
        fontFamily: AppFonts.sans,
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceVariant,
      selectedColor: AppColors.ink,
      side: BorderSide.none,
      labelStyle: const TextStyle(fontFamily: AppFonts.sans, fontWeight: FontWeight.w600),
      shape: const StadiumBorder(),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.ink),
  );
}
