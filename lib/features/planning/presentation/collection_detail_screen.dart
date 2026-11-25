import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../driver/domain/tour.dart';
import '../../driver/presentation/stop_widgets.dart';
import '../domain/collection.dart';
import 'route_map.dart';

/// Collecte acceptée (US15) : trajet, chauffeur, véhicule et arrêts, avec
/// l'avancement du chauffeur en temps réel (US17).
class CollectionDetailScreen extends ConsumerWidget {
  const CollectionDetailScreen({super.key, required this.collectionId});
  final String collectionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(collectionProvider(collectionId));
    final c = value.value;
    return Scaffold(
      appBar: DetailAppBar(
        overline: c?.zone ?? 'Collecte',
        title: c == null ? 'Collecte' : formatLongDate(c.date),
        trailing: c == null ? null : CollectionBadge(c.status),
      ),
      body: AsyncBody(
        value: value,
        data: (c) => c == null
            ? const Center(child: Text('Collecte introuvable.'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  RouteMap(
                      depot: c.depot,
                      stops: [for (final s in c.stops) s.toPlanningStop()]),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InfoTile(
                            icon: Icons.badge_outlined,
                            label: 'Chauffeur',
                            value: c.driverName),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InfoTile(
                            icon: Icons.local_shipping_outlined,
                            label: 'Véhicule',
                            value: c.vehiclePlate),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                          child: StatTile(
                              label: 'Colis',
                              value: '${c.totalParcels} / ${c.vehicleCapacity}')),
                      const SizedBox(width: 8),
                      Expanded(
                          child: StatTile(
                              label: 'Distance', value: formatDistance(c.distanceKm))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: StatTile(
                              label: 'Durée', value: formatDuration(c.durationMin))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Acceptée par ${c.createdBy} le ${formatDateTime(c.createdAt)} · '
                      '${c.source.label}',
                      style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                  const SizedBox(height: 12),
                  Builder(builder: (_) {
                    final p = progressOf(c);
                    return TourProgress(done: p.done, total: p.total);
                  }),
                  const SizedBox(height: 20),
                  const Text('Arrêts',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  const SizedBox(height: 10),
                  Card(
                    child: Column(
                      children: [
                        for (final (i, s) in c.stops.indexed) ...[
                          if (i > 0) const Divider(indent: 16, endIndent: 16),
                          ListTile(
                            key: Key('collection_stop_${s.order}'),
                            leading: StopNumber(s),
                            title: Text(s.storeName,
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink)),
                            subtitle: Text(
                                [
                                  '${s.ref} · ${s.parcels} colis · prévu ${s.plannedTime}',
                                  ?stopTimeLine(s),
                                  if (s.comment != null) 'Problème : ${s.comment}',
                                ].join('\n'),
                                style:
                                    const TextStyle(fontSize: 12, color: AppColors.ink3)),
                            isThreeLine: stopTimeLine(s) != null,
                            trailing: StopBadge(s.status),
                            onTap: () => context.push('/fournisseur/demande/${s.requestId}'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (c.rationale.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    InfoBox('Justification : ${c.rationale}',
                        tone: InfoBoxTone.neutral, icon: Icons.lightbulb_outline),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Badge du statut d'une collecte.
class CollectionBadge extends StatelessWidget {
  const CollectionBadge(this.status, {super.key});
  final CollectionStatus status;

  @override
  Widget build(BuildContext context) => Pill(
      status.label,
      switch (status) {
        CollectionStatus.cancelled =>
          (background: AppColors.dangerContainer, foreground: AppColors.danger),
        CollectionStatus.done =>
          (background: const Color(0xFFDCFCE7), foreground: AppColors.success),
        CollectionStatus.inProgress =>
          (background: AppColors.infoContainer, foreground: AppColors.info),
        _ => (background: const Color(0xFFEDE9FE), foreground: const Color(0xFF6D28D9)),
      });
}
