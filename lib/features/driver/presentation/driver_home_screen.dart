import 'package:flutter/material.dart';

import '../../../core/widgets/common_widgets.dart';

/// Espace Chauffeur — les collectes arrivent au Sprint 3 (US16, US17).
class DriverHomeScreen extends StatelessWidget {
  const DriverHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        appBar: BigAppBar(
          overline: 'Chauffeur',
          title: 'Ma tournée',
          actions: [LogoutButton()],
        ),
        bottomNavigationBar: AppBottomNav(items: [
          NavItem(icon: Icons.map_outlined, selectedIcon: Icons.map, label: 'Tournée'),
          NavItem(
              icon: Icons.calendar_month_outlined,
              selectedIcon: Icons.calendar_month,
              label: 'Planning'),
          NavItem(
              icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Profil'),
        ]),
        body: Center(
          child: SingleChildScrollView(
            child: EmptyState(
              icon: Icons.map_outlined,
              title: 'Aucune collecte planifiée',
              message:
                  'Vos collectes apparaîtront ici dès que le responsable logistique '
                  'aura validé une planification (Sprint 3).',
            ),
          ),
        ),
      );
}
