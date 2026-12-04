import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, outline, danger, success, lime }

/// Bouton pilule : encre (principal), citron (action forte), contour…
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
      backgroundColor: AppColors.surfaceVariant,
      foregroundColor: AppColors.ink,
    ),
    AppButtonVariant.success || AppButtonVariant.lime => FilledButton.styleFrom(
      backgroundColor: AppColors.lime,
      foregroundColor: AppColors.ink,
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
              color: switch (variant) {
                AppButtonVariant.primary => Colors.white,
                _ => AppColors.ink,
              },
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
    return _filled
        ? FilledButton(style: _style(), onPressed: action, child: content)
        : OutlinedButton(style: _style(), onPressed: action, child: content);
  }
}
