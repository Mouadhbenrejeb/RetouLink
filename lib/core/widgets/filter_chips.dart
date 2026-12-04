import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Option d'un groupe de puces.
class ChipOption<T> {
  const ChipOption(this.value, this.label, {this.key});
  final T value;
  final String label;
  final Key? key;
}

/// Puces de filtre : sélection en noir (ink), sinon blanc bordé.
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<ChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        children: [for (final o in options) _chip(o)],
      );

  Widget _chip(ChipOption<T> o) {
    final isSelected = o.value == selected;
    return FilterChip(
      key: o.key,
      label: Text(o.label),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => onSelected(o.value),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      elevation: 0,
      selectedShadowColor: AppColors.primary,
      pressElevation: 0,
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: isSelected ? Colors.white : AppColors.ink,
      ),
      labelPadding: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: isSelected
          ? BorderSide.none
          : const BorderSide(color: AppColors.outline),
    );
  }
}

/// Puces de choix unique (formulaires) : sélection bleu clair, coche.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<ChipOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        children: [
          for (final o in options)
            FilterChip(
              key: o.key,
              label: Text(o.label),
              selected: o.value == selected,
              onSelected: (_) => onSelected(o.value),
              checkmarkColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              selectedColor: AppColors.primaryContainer,
              labelStyle: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: o.value == selected ? AppColors.primary : AppColors.ink,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              side: BorderSide(
                  color: o.value == selected
                      ? AppColors.primary
                      : AppColors.outline),
            ),
        ],
      );
}
