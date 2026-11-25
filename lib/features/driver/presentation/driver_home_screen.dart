import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../admin/domain/user_admin.dart';
import '../../planning/domain/collection.dart';
import '../../planning/presentation/route_map.dart';
import '../domain/tour.dart';
import 'stop_widgets.dart';

/// Espace Chauffeur « Ma tournée » (US16) : collectes attribuées, celle du
/// jour d'abord, arrêts dans l'ordre avec l'heure prévue, trajet sur la
/// carte CARTO.
class DriverHomeScreen extends ConsumerStatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen> {
  /// Collecte affichée ; `null` : la première de la tournée.
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final collections = ref.watch(driverCollectionsProvider);
    final stores = {
      for (final s in ref.watch(storesProvider).value ?? const <Store>[]) s.id: s,
    };
    return Scaffold(
      appBar: BigAppBar(
        overline: user == null ? 'Chauffeur' : 'Chauffeur · ${user.name}',
        title: 'Ma tournée',
        actions: const [LogoutButton()],
      ),
      bottomNavigationBar: const AppBottomNav(items: [
        NavItem(icon: Icons.map_outlined, selectedIcon: Icons.map, label: 'Tournée'),
        NavItem(
            icon: Icons.calendar_month_outlined,
            selectedIcon: Icons.calendar_month,
            label: 'Planning'),
        NavItem(icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Profil'),
      ]),
      body: AsyncBody(
        value: collections,
        data: (all) {
          final now = DateTime.now();
          final tour = driverTour(all, user?.id ?? '', now: now);
          if (tour.isEmpty) {
            return const Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  key: Key('driver_empty'),
                  icon: Icons.map_outlined,
                  title: 'Aucune collecte attribuée',
                  message: 'Vos collectes apparaîtront ici dès que le responsable '
                      'logistique aura validé une planification.',
                ),
              ),
            );
          }
          final current =
              tour.firstWhere((c) => c.id == _selectedId, orElse: () => tour.first);
          final others = tour.where((c) => c.id != current.id).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _TourHeader(current, now: now),
              const SizedBox(height: 12),
              RouteMap(
                  depot: current.depot,
                  stops: [for (final s in current.stops) s.toPlanningStop()]),
              const SizedBox(height: 6),
              Text(
                  'Dépôt → ${plural(current.stops.length, 'magasin')} → dépôt · '
                  '${formatDistance(current.distanceKm)} · '
                  '${formatDuration(current.durationMin)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
              const SizedBox(height: 20),
              const Text('Arrêts',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
              const SizedBox(height: 10),
              for (final s in current.stops) ...[
                StopCard(collection: current, stop: s, store: stores[s.storeId]),
                const SizedBox(height: 10),
              ],
              if (others.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text('Autres collectes',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                const SizedBox(height: 10),
                for (final c in others) ...[
                  _OtherCollectionTile(c,
                      onTap: () => setState(() => _selectedId = c.id)),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TourHeader extends StatelessWidget {
  const _TourHeader(this.c, {required this.now});
  final Collection c;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = progressOf(c);
    final today = isToday(c, now);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(today ? "Aujourd'hui" : 'Prochaine collecte',
                          key: const Key('tour_day'),
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary)),
                      const SizedBox(height: 2),
                      Text(formatLongDate(c.date),
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink)),
                      const SizedBox(height: 2),
                      Text('${c.zone} · ${c.vehiclePlate}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
                    ],
                  ),
                ),
                CollectionStatusPill(c.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: StatTile(label: 'Arrêts', value: '${p.total}')),
                const SizedBox(width: 8),
                Expanded(child: StatTile(label: 'Colis', value: '${c.totalParcels}')),
                const SizedBox(width: 8),
                Expanded(
                    child: StatTile(
                        label: 'Départ',
                        value: c.stops.isEmpty ? '—' : c.stops.first.plannedTime)),
              ],
            ),
            const SizedBox(height: 12),
            TourProgress(done: p.done, total: p.total),
          ],
        ),
      ),
    );
  }
}

/// Badge du statut d'une collecte (Planifiée, En cours, Terminée…).
class CollectionStatusPill extends StatelessWidget {
  const CollectionStatusPill(this.status, {super.key});
  final CollectionStatus status;

  @override
  Widget build(BuildContext context) => Pill(
      status.label,
      switch (status) {
        CollectionStatus.inProgress =>
          (background: AppColors.infoContainer, foreground: AppColors.info),
        CollectionStatus.done =>
          (background: const Color(0xFFDCFCE7), foreground: AppColors.success),
        CollectionStatus.cancelled =>
          (background: AppColors.dangerContainer, foreground: AppColors.danger),
        _ => (background: const Color(0xFFEDE9FE), foreground: const Color(0xFF6D28D9)),
      });
}

/// Carte d'un arrêt : ordre, magasin, adresse, colis, heure prévue, état.
class StopCard extends StatelessWidget {
  const StopCard({super.key, required this.collection, required this.stop, this.store});
  final Collection collection;
  final CollectionStop stop;
  final Store? store;

  @override
  Widget build(BuildContext context) => Card(
        key: Key('stop_${stop.order}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StopNumber(stop),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(stop.storeName,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink)),
                        if (store != null && store!.address.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(store!.address,
                              style: const TextStyle(fontSize: 13, color: AppColors.ink2)),
                        ],
                        const SizedBox(height: 2),
                        Text('${stop.ref} · ${stop.parcels} colis',
                            style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(stop.plannedTime,
                          key: Key('stop_time_${stop.order}'),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink)),
                      const SizedBox(height: 6),
                      StopBadge(stop.status, key: Key('stop_status_${stop.order}')),
                    ],
                  ),
                ],
              ),
              if (stop.comment != null) ...[
                const SizedBox(height: 10),
                InfoBox('Problème : ${stop.comment}', tone: InfoBoxTone.danger),
              ],
            ],
          ),
        ),
      );
}

class _OtherCollectionTile extends StatelessWidget {
  const _OtherCollectionTile(this.c, {required this.onTap});
  final Collection c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('driver_collection_${c.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${formatLongDate(c.date)} · ${c.zone}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink)),
                      const SizedBox(height: 2),
                      Text('${plural(c.stops.length, 'arrêt')} · ${c.totalParcels} colis',
                          style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.ink3),
              ],
            ),
          ),
        ),
      );
}
