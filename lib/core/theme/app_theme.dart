import 'package:flutter/material.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/returns/domain/return_request.dart';

/// Couleurs de la maquette RetouLink.
abstract final class AppColors {
  static const primary = Color(0xFF1D4ED8);
  static const primaryDark = Color(0xFF1E3A8A);
  static const primaryContainer = Color(0xFFE8EEFF);
  static const background = Color(0xFFF5F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceVariant = Color(0xFFEEF1F5);
  static const ink = Color(0xFF0F172A);
  static const ink2 = Color(0xFF475569);
  static const ink3 = Color(0xFF64748B);
  static const outline = Color(0xFFCBD5E1);
  static const divider = Color(0xFFE2E8F0);

  static const success = Color(0xFF15803D);
  static const danger = Color(0xFFB91C1C);
  static const dangerContainer = Color(0xFFFEE2E2);
  static const info = Color(0xFF1E40AF);
  static const infoContainer = Color(0xFFDBEAFE);
}

typedef BadgeColors = ({Color background, Color foreground});

/// Couleurs de badge (fond, texte) — contraste ≥ 4,5:1.
BadgeColors statusColors(ReturnStatus s) => switch (s) {
      ReturnStatus.pending =>
        (background: const Color(0xFFFEF3C7), foreground: const Color(0xFFB45309)),
      ReturnStatus.correction =>
        (background: const Color(0xFFDBEAFE), foreground: const Color(0xFF1E40AF)),
      ReturnStatus.approved =>
        (background: const Color(0xFFDCFCE7), foreground: const Color(0xFF15803D)),
      ReturnStatus.rejected =>
        (background: const Color(0xFFFEE2E2), foreground: const Color(0xFFB91C1C)),
      ReturnStatus.planned =>
        (background: const Color(0xFFEDE9FE), foreground: const Color(0xFF6D28D9)),
      ReturnStatus.collected =>
        (background: const Color(0xFFE2E8F0), foreground: const Color(0xFF334155)),
    };

BadgeColors roleColors(UserRole r) => switch (r) {
      UserRole.store =>
        (background: const Color(0xFFDBEAFE), foreground: const Color(0xFF1E40AF)),
      UserRole.supplier =>
        (background: const Color(0xFFEDE9FE), foreground: const Color(0xFF6D28D9)),
      UserRole.driver =>
        (background: const Color(0xFFFFEDD5), foreground: const Color(0xFFC2410C)),
      UserRole.admin =>
        (background: const Color(0xFFE2E8F0), foreground: const Color(0xFF334155)),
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
  final radius12 = BorderRadius.circular(12);
  OutlineInputBorder field(Color color, double width) => OutlineInputBorder(
      borderRadius: radius12, borderSide: BorderSide(color: color, width: width));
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
          fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.divider),
      ),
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
          fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.danger),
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
      elevation: 2,
      highlightElevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      extendedSizeConstraints:
          const BoxConstraints.tightFor(height: 56),
      extendedTextStyle: label,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: AppColors.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary)
              : const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink2)),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.ink2)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ),
  );
}
