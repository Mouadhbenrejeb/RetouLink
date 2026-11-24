import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../returns/domain/return_request.dart';

enum _SupplierFilter { toReview, approved, all }

/// Barre de navigation de l'espace Fournisseur / responsable logistique.
class SupplierBottomNav extends StatelessWidget {
  const SupplierBottomNav({super.key, required this.selectedIndex});
  final int selectedIndex;

  @override
  Widget build(BuildContext context) => AppBottomNav(
        selectedIndex: selectedIndex,
        items: const [
          NavItem(
              icon: Icons.inbox_outlined,
              selectedIcon: Icons.inbox,
              label: 'Demandes',
              path: '/fournisseur'),
          NavItem(
              icon: Icons.route_outlined,
              selectedIcon: Icons.route,
              label: 'Collectes',
              path: '/fournisseur/collectes'),
          NavItem(
              icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Profil'),
        ],
      );
}

/// Espace Fournisseur : demandes à examiner, en attente d'abord (US09).
class SupplierHomeScreen extends ConsumerStatefulWidget {
  const SupplierHomeScreen({super.key});

  @override
  ConsumerState<SupplierHomeScreen> createState() => _SupplierHomeScreenState();
}

class _SupplierHomeScreenState extends ConsumerState<SupplierHomeScreen> {
  _SupplierFilter _filter = _SupplierFilter.toReview;

  bool _accepts(ReturnRequest r) => switch (_filter) {
        _SupplierFilter.toReview => r.status == ReturnStatus.pending,
        _SupplierFilter.approved => r.status == ReturnStatus.approved,
        _SupplierFilter.all => true,
      };

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(allRequestsProvider);
    return Scaffold(
      appBar: const BigAppBar(
        overline: 'Responsable logistique',
        title: 'Demandes',
        actions: [
          SoonIconButton(
              icon: Icons.search,
              tooltip: 'Rechercher',
              message: 'Recherche et filtres : Sprint 3'),
          LogoutButton(),
        ],
      ),
      bottomNavigationBar: const SupplierBottomNav(selectedIndex: 0),
      body: AsyncBody(
        value: requests,
        data: (list) {
          final pending = list.where((r) => r.status == ReturnStatus.pending).length;
          final visible = list.where(_accepts).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              FilterChips<_SupplierFilter>(
                options: [
                  ChipOption(_SupplierFilter.toReview, 'À examiner · $pending',
                      key: const Key('supplier_filter_toReview')),
                  const ChipOption(_SupplierFilter.approved, 'Validées',
                      key: Key('supplier_filter_approved')),
                  const ChipOption(_SupplierFilter.all, 'Toutes',
                      key: Key('supplier_filter_all')),
                ],
                selected: _filter,
                onSelected: (f) => setState(() => _filter = f),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                EmptyState(
                  icon: Icons.inbox_outlined,
                  title: _filter == _SupplierFilter.toReview
                      ? 'Aucune demande à examiner'
                      : 'Aucune demande',
                  message: 'Les nouvelles demandes des magasins apparaîtront ici.',
                ),
              for (final r in visible) ...[
                _RequestTile(r),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile(this.r);
  final ReturnRequest r;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('request_${r.ref}'),
          onTap: () => context.push('/fournisseur/demande/${r.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.storefront_outlined,
                          size: 20, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.storeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink)),
                          const SizedBox(height: 2),
                          Text('${r.ref} · ${formatRelativeDate(r.createdAt)}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.ink3)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.ink3),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(requestSummary(r),
                            style: const TextStyle(
                                fontSize: 14, color: AppColors.ink2)),
                      ),
                      StatusBadge(r.status),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
