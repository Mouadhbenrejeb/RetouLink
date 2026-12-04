import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, outline, danger, success }

/// Bouton de la maquette : hauteur 48, rayon 12, libellé 15 semi-gras.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  ButtonStyle _style() => switch (variant) {
    AppButtonVariant.primary => FilledButton.styleFrom(),
    AppButtonVariant.secondary => FilledButton.styleFrom(
      backgroundColor: AppColors.primaryContainer,
      foregroundColor: AppColors.primary,
    ),
    AppButtonVariant.success => FilledButton.styleFrom(
      backgroundColor: AppColors.success,
      foregroundColor: Colors.white,
    ),
    AppButtonVariant.outline => OutlinedButton.styleFrom(),
    AppButtonVariant.danger => OutlinedButton.styleFrom(
      foregroundColor: AppColors.danger,
      side: const BorderSide(color: AppColors.danger, width: 1.5),
    ),
  };

  bool get _filled =>
      variant != AppButtonVariant.outline && variant != AppButtonVariant.danger;

  @override
  Widget build(BuildContext context) {
    final content = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: _filled ? Colors.white : AppColors.primary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );
    final action = loading ? null : onPressed;
    if (variant == AppButtonVariant.primary && onPressed != null) {
      // Bouton principal : dégradé indigo → violet avec halo coloré.
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.violet],
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            minimumSize: const Size(48, 52),
          ),
          onPressed: action,
          child: content,
        ),
      );
    }
    return _filled
        ? FilledButton(style: _style(), onPressed: action, child: content)
        : OutlinedButton(style: _style(), onPressed: action, child: content);
  }
}
