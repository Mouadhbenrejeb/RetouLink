import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/app_user.dart';
import '../theme/app_theme.dart';

/// Onglet de la barre de navigation : chaque onglet ouvre une route.
class NavItem {
  const NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.path,
  });

  /// Route ouverte par l'onglet.
  final String path;

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Route du profil d'un rôle, ex. `/magasin/profil`.
String profilePath(UserRole role) => '${role.homePath}/profil';

NavItem _profileOf(UserRole role) => NavItem(
    icon: Icons.person_outline,
    selectedIcon: Icons.person,
    label: 'Profil',
    path: profilePath(role));

/// Onglets de chaque espace, définis en un seul endroit : l'accueil et les
/// autres écrans du rôle partagent la même barre.
List<NavItem> navItemsFor(UserRole role) => switch (role) {
      UserRole.store => [
          const NavItem(
              icon: Icons.inventory_2_outlined,
              selectedIcon: Icons.inventory_2,
              label: 'Retours',
              path: '/magasin'),
          const NavItem(
              icon: Icons.local_shipping_outlined,
              selectedIcon: Icons.local_shipping,
              label: 'Suivi',
              path: '/magasin/suivi'),
          _profileOf(role),
        ],
      UserRole.supplier => [
          const NavItem(
              icon: Icons.inbox_outlined,
              selectedIcon: Icons.inbox,
              label: 'Demandes',
              path: '/fournisseur'),
          const NavItem(
              icon: Icons.route_outlined,
              selectedIcon: Icons.route,
              label: 'Collectes',
              path: '/fournisseur/collectes'),
          const NavItem(
              icon: Icons.insights_outlined,
              selectedIcon: Icons.insights,
              label: 'Statistiques',
              path: '/fournisseur/statistiques'),
          _profileOf(role),
        ],
      UserRole.driver => [
          const NavItem(
              icon: Icons.map_outlined,
              selectedIcon: Icons.map,
              label: 'Tournée',
              path: '/chauffeur'),
          const NavItem(
              icon: Icons.calendar_month_outlined,
              selectedIcon: Icons.calendar_month,
              label: 'Planning',
              path: '/chauffeur/planning'),
          _profileOf(role),
        ],
      UserRole.admin => const [
          NavItem(
              icon: Icons.group_outlined,
              selectedIcon: Icons.group,
              label: 'Utilisateurs',
              path: '/admin'),
          NavItem(
              icon: Icons.local_shipping_outlined,
              selectedIcon: Icons.local_shipping,
              label: 'Flotte',
              path: '/admin/flotte'),
          NavItem(
              icon: Icons.storefront_outlined,
              selectedIcon: Icons.storefront,
              label: 'Magasins',
              path: '/admin/magasins'),
        ],
    };

/// Barre de navigation de l'espace d'un rôle.
class RoleBottomNav extends StatelessWidget {
  const RoleBottomNav({super.key, required this.role, required this.selectedIndex});
  final UserRole role;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) =>
      AppBottomNav(items: navItemsFor(role), selectedIndex: selectedIndex);
}

/// Barre de navigation des espaces : pilule noire flottante, onglet actif
/// en citron.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.items, this.selectedIndex = 0});
  final List<NavItem> items;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: NavigationBar(
                backgroundColor: AppColors.night,
                selectedIndex: selectedIndex,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (i) {
                  if (i != selectedIndex) context.go(items[i].path);
                },
                destinations: [
                  for (final item in items)
                    NavigationDestination(
                      key: Key('nav_${item.label}'),
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                      tooltip: item.label,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}
