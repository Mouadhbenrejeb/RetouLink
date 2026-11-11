import 'package:flutter/material.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/returns/domain/return_request.dart';

/// Couleurs de la maquette RetouLink.
abstract final class AppColors {
  static const accent = Color(0xFF1D4ED8);
  static const background = Color(0xFFF6F7F9);
  static const ink = Color(0xFF0F172A);
  static const muted = Color(0xFF475569);
  static const border = Color(0xFFE2E8F0);
  static const fieldBorder = Color(0xFFCBD5E1);
  static const success = Color(0xFF166534);
  static const danger = Color(0xFFB91C1C);
  static const noteBackground = Color(0xFFEFF6FF);
  static const noteText = Color(0xFF1E3A8A);
}

/// Couleurs de badge (fond, texte) — contraste ≥ 4,5:1.
({Color background, Color foreground}) statusColors(ReturnStatus s) =>
    switch (s) {
      ReturnStatus.pending =>
        (background: const Color(0xFFFEF3C7), foreground: const Color(0xFF92400E)),
      ReturnStatus.correction =>
        (background: const Color(0xFFDBEAFE), foreground: const Color(0xFF1E40AF)),
      ReturnStatus.approved =>
        (background: const Color(0xFFDCFCE7), foreground: const Color(0xFF166534)),
      ReturnStatus.rejected =>
        (background: const Color(0xFFFEE2E2), foreground: const Color(0xFF991B1B)),
      ReturnStatus.planned =>
        (background: const Color(0xFFEDE9FE), foreground: const Color(0xFF5B21B6)),
      ReturnStatus.collected =>
        (background: const Color(0xFFE2E8F0), foreground: const Color(0xFF334155)),
    };

({Color background, Color foreground}) roleColors(UserRole r) => switch (r) {
      UserRole.store =>
        (background: const Color(0xFFDBEAFE), foreground: const Color(0xFF1E40AF)),
      UserRole.supplier =>
        (background: const Color(0xFFEDE9FE), foreground: const Color(0xFF5B21B6)),
      UserRole.driver =>
        (background: const Color(0xFFFFEDD5), foreground: const Color(0xFF9A3412)),
      UserRole.admin =>
        (background: const Color(0xFFE2E8F0), foreground: const Color(0xFF334155)),
    };

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    primary: AppColors.accent,
    surface: Colors.white,
    onSurface: AppColors.ink,
  );
  final radius12 = BorderRadius.circular(12);
  final radius14 = BorderRadius.circular(14);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: radius12),
      enabledBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: const BorderSide(color: AppColors.fieldBorder)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: radius14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: radius14),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
    ),
  );
}
