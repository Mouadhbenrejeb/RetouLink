import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/return_request.dart';

enum _StoreFilter {
  all('Toutes', null),
  ongoing('En cours', {
    ReturnStatus.pending,
    ReturnStatus.correction,
    ReturnStatus.approved,
    ReturnStatus.planned,
  }),
  done('Terminées', {ReturnStatus.rejected, ReturnStatus.collected});

  const _StoreFilter(this.label, this.statuses);
  final String label;
  final Set<ReturnStatus>? statuses;

  bool accepts(ReturnRequest r) => statuses?.contains(r.status) ?? true;
}

/// Espace Magasin : mes demandes et leur statut, en temps réel (US06).
class StoreHomeScreen extends ConsumerStatefulWidget {
  const StoreHomeScreen({super.key});

  @override
  ConsumerState<StoreHomeScreen> createState() => _StoreHomeScreenState();
}

class _StoreHomeScreenState extends ConsumerState<StoreHomeScreen> {
  _StoreFilter _filter = _StoreFilter.all;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final requests = ref.watch(storeRequestsProvider);
    return Scaffold(
      appBar: BigAppBar(
        overline: user?.name ?? '',
        title: 'Mes retours',
        actions: const [
          SoonIconButton(
              icon: Icons.notifications_none,
              tooltip: 'Notifications',
              message: 'Disponible au prochain sprint'),
          LogoutButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_request'),
        onPressed: () => context.push('/magasin/nouvelle'),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle demande'),
      ),
      bottomNavigationBar: const AppBottomNav(items: [
        NavItem(
            icon: Icons.inventory_2_outlined,
            selectedIcon: Icons.inventory_2,
            label: 'Retours'),
        NavItem(
            icon: Icons.local_shipping_outlined,
            selectedIcon: Icons.local_shipping,
            label: 'Suivi'),
        NavItem(
            icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Profil'),
      ]),
      body: AsyncBody(
        value: requests,
        data: (list) {
          final visible = list.where(_filter.accepts).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            children: [
              _Counters(list),
              const SizedBox(height: 12),
              FilterChips<_StoreFilter>(
                options: [
                  for (final f in _StoreFilter.values)
                    ChipOption(f, f.label, key: Key('store_filter_${f.name}')),
                ],
                selected: _filter,
                onSelected: (f) => setState(() => _filter = f),
              ),
              const SizedBox(height: 12),
              if (visible.isEmpty)
                EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: list.isEmpty ? 'Aucune demande' : 'Aucune demande ici',
                  message: list.isEmpty
                      ? "Vous n'avez encore aucune demande de retour."
                      : 'Aucune demande ne correspond à ce filtre.',
                ),
              for (final r in visible) ...[
                _RequestCard(r),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Counters extends StatelessWidget {
  const _Counters(this.list);
  final List<ReturnRequest> list;

  @override
  Widget build(BuildContext context) {
    const tiles = [
      ('En attente', ReturnStatus.pending),
      ('À corriger', ReturnStatus.correction),
      ('Planifiées', ReturnStatus.planned),
    ];
    return Row(
      children: [
        for (final (i, (label, status)) in tiles.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: StatCard(
              count: list.where((r) => r.status == status).length,
              label: label,
              color: statusColors(status).foreground,
            ),
          ),
        ],
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard(this.r);
  final ReturnRequest r;

  @override
  Widget build(BuildContext context) {
    final note = r.supplierNote;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('store_request_${r.ref}'),
        onTap: () => context.push('/magasin/demande/${r.id}'),
        child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(r.ref,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink)),
                    ),
                    StatusBadge(r.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(requestSummary(r),
                    style: const TextStyle(fontSize: 14, color: AppColors.ink2)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        size: 14, color: AppColors.ink3),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text('Créée le ${formatShortDate(r.createdAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
                    ),
                  ],
                ),
                if (note != null && r.status == ReturnStatus.correction) ...[
                  const SizedBox(height: 10),
                  InfoBox('Fournisseur : $note'),
                ] else if (note != null && r.status == ReturnStatus.rejected) ...[
                  const SizedBox(height: 10),
                  InfoBox('Fournisseur : $note', tone: InfoBoxTone.danger),
                ],
              ],
            ),
          ),
      ),
    );
  }
}
