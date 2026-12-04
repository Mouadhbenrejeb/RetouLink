import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/domain/app_user.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../returns/domain/return_request.dart';
import '../domain/request_filter.dart';

/// Barre de navigation de l'espace Fournisseur / responsable logistique.
class SupplierBottomNav extends StatelessWidget {
  const SupplierBottomNav({super.key, required this.selectedIndex});
  final int selectedIndex;

  @override
  Widget build(BuildContext context) =>
      RoleBottomNav(role: UserRole.supplier, selectedIndex: selectedIndex);
}

/// Espace Fournisseur : demandes à examiner, en attente d'abord (US09),
/// filtrables par statut et par magasin, filtres combinables (US11).
class SupplierHomeScreen extends ConsumerStatefulWidget {
  const SupplierHomeScreen({super.key});

  @override
  ConsumerState<SupplierHomeScreen> createState() => _SupplierHomeScreenState();
}

class _SupplierHomeScreenState extends ConsumerState<SupplierHomeScreen> {
  RequestFilter _filter = const RequestFilter();

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(allRequestsProvider);
    return Scaffold(
      appBar: const BigAppBar(
        overline: 'Responsable logistique',
        title: 'Demandes',
        accent: 'à traiter.',
        photo: 'assets/images/supplier.jpg',
        actions: [NotificationBell(), LogoutButton()],
      ),
      bottomNavigationBar: const SupplierBottomNav(selectedIndex: 0),
      body: AsyncBody(
        value: requests,
        data: (list) {
          final stores = storeOptions(list);
          // Magasin choisi qui n'a plus de demande : retour à « Tous ».
          final filter = stores.any((s) => s.id == _filter.storeId)
              ? _filter
              : _filter.withStore(null);
          final visible = filter.apply(list);
          final defaultView =
              filter.status == StatusFilter.toReview && filter.storeId == null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              FilterChips<StatusFilter>(
                options: [
                  for (final f in StatusFilter.values)
                    ChipOption(
                      f,
                      f == StatusFilter.toReview
                          ? '${f.label} · ${filter.countFor(f, list)}'
                          : f.label,
                      key: Key('supplier_filter_${f.name}'),
                    ),
                ],
                selected: filter.status,
                onSelected: (f) =>
                    setState(() => _filter = filter.withStatus(f)),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                key: const Key('supplier_store_filter'),
                initialValue: filter.storeId,
                isExpanded: true,
                borderRadius: BorderRadius.circular(12),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.storefront_outlined, size: 20),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Tous les magasins'),
                  ),
                  for (final s in stores)
                    DropdownMenuItem<String?>(
                      key: Key('store_option_${s.id}'),
                      value: s.id,
                      child: Text(s.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) =>
                    setState(() => _filter = filter.withStore(id)),
              ),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  resultCountLabel(visible.length),
                  key: const Key('result_count'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (visible.isEmpty)
                EmptyState(
                  icon: Icons.inbox_outlined,
                  title: defaultView
                      ? 'Aucune demande à examiner'
                      : 'Aucune demande',
                  message: defaultView
                      ? 'Les nouvelles demandes des magasins apparaîtront ici.'
                      : 'Aucune demande ne correspond à ces filtres.',
                ),
              for (final (motionIndex, r) in visible.indexed) ...[
                FadeSlideIn(index: motionIndex, child: _RequestTile(r)),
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
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${r.ref} · ${formatRelativeDate(r.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.ink3,
                        ),
                      ),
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
                    child: Text(
                      requestSummary(r),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.ink2,
                      ),
                    ),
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
