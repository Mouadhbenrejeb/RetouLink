import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import 'common_widgets.dart';

/// Onglet de la barre de navigation. Sans [path], un message
/// [unavailableMessage] est affiché (fonction d'un sprint futur).
class NavItem {
  const NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.path,
    this.unavailableMessage = 'Disponible au prochain sprint',
  });

  /// Route ouverte par l'onglet.
  final String? path;

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String unavailableMessage;
}

/// Barre de navigation des espaces (Material 3, fond blanc, filet en haut).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.items, this.selectedIndex = 0});
  final List<NavItem> items;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (i) {
            if (i == selectedIndex) return;
            final path = items[i].path;
            if (path != null) {
              context.go(path);
            } else {
              showMessage(context, items[i].unavailableMessage);
            }
          },
          destinations: [
            for (final item in items)
              NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.selectedIcon),
                label: item.label,
                tooltip: item.label,
              ),
          ],
        ),
      );
}
