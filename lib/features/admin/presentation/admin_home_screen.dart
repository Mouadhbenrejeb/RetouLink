import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/domain/app_user.dart';

/// Barre de navigation de l'espace Administrateur.
class AdminBottomNav extends StatelessWidget {
  const AdminBottomNav({super.key, required this.selectedIndex});
  final int selectedIndex;

  @override
  Widget build(BuildContext context) => AppBottomNav(
        selectedIndex: selectedIndex,
        items: const [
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
      );
}

/// Espace Administrateur : liste des comptes et de leurs rôles.
class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  final _search = TextEditingController();

  /// `null` = tous les rôles.
  UserRole? _role;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _accepts(AppUser u) {
    final q = _search.text.trim().toLowerCase();
    final matchesText = q.isEmpty ||
        u.name.toLowerCase().contains(q) ||
        u.email.toLowerCase().contains(q);
    return matchesText && (_role == null || u.role == _role);
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(usersProvider);
    return Scaffold(
      appBar: const BigAppBar(
        overline: 'Administration',
        title: 'Utilisateurs',
        actions: [LogoutButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_user'),
        onPressed: () => context.push('/admin/nouveau'),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Nouveau compte'),
      ),
      bottomNavigationBar: const AdminBottomNav(selectedIndex: 0),
      body: AsyncBody(
        value: users,
        data: (list) {
          final visible = list.where(_accepts).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              TextField(
                key: const Key('user_search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 15, color: AppColors.ink),
                decoration: const InputDecoration(
                  hintText: 'Rechercher un nom ou un e-mail',
                  prefixIcon: Icon(Icons.search, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              FilterChips<UserRole?>(
                options: [
                  ChipOption(null, 'Tous · ${list.length}',
                      key: const Key('role_filter_all')),
                  for (final (role, label) in const [
                    (UserRole.store, 'Magasins'),
                    (UserRole.driver, 'Chauffeurs'),
                    (UserRole.supplier, 'Fournisseurs'),
                  ])
                    ChipOption(role, label, key: Key('role_filter_${role.name}')),
                ],
                selected: _role,
                onSelected: (r) => setState(() => _role = r),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                const EmptyState(
                  icon: Icons.person_search_outlined,
                  title: 'Aucun utilisateur',
                  message: 'Aucun compte ne correspond à la recherche.',
                ),
              for (final u in visible) ...[
                _UserRow(u),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow(this.u);
  final AppUser u;

  String get _initials => u.name
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('user_${u.email}'),
          onTap: () => context.push('/admin/utilisateur/${u.id}'),
          child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  color: AppColors.surfaceVariant, shape: BoxShape.circle),
              child: Text(_initials,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink2)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(u.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(u.active ? u.email : '${u.email} · désactivé',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            RoleBadge(u.role),
          ],
        ),
          ),
        ),
      );
}
