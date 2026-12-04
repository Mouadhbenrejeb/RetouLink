import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../driver/domain/tour.dart';
import '../../driver/presentation/driver_home_screen.dart' show CollectionStatusPill;
import '../../driver/presentation/stop_widgets.dart';
import '../domain/planning.dart' show dayOf;
import '../domain/resources.dart';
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
        trailing: c == null ? null : CollectionBadge(c.status, response: c.driverResponse),
      ),
      body: AsyncBody(
        value: value,
        data: (c) => c == null
            ? const Center(child: Text('Collecte introuvable.'))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (c.status == CollectionStatus.accepted &&
                      c.driverResponse != DriverResponse.accepted) ...[
                    _DriverResponseBox(c),
                    const SizedBox(height: 12),
                  ],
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

/// Badge du statut d'une collecte, avec la réponse du chauffeur tant
/// qu'elle n'est pas « acceptée » (même rendu que côté chauffeur).
class CollectionBadge extends StatelessWidget {
  const CollectionBadge(this.status, {super.key, this.response = DriverResponse.accepted});
  final CollectionStatus status;
  final DriverResponse response;

  @override
  Widget build(BuildContext context) => CollectionStatusPill(status, response: response);
}

/// Réponse du chauffeur : en attente, ou refus avec son motif et le
/// bouton de réattribution.
class _DriverResponseBox extends ConsumerStatefulWidget {
  const _DriverResponseBox(this.c);
  final Collection c;

  @override
  ConsumerState<_DriverResponseBox> createState() => _DriverResponseBoxState();
}

class _DriverResponseBoxState extends ConsumerState<_DriverResponseBox> {
  bool _busy = false;

  Future<void> _reassign() async {
    final c = widget.c;
    final all = ref.read(collectionsProvider).value ?? const <Collection>[];
    final busy = busyFrom(all.where((o) => o.id != c.id)).drivers[dayOf(c.date)] ?? const {};
    final drivers = [
      for (final d in ref.read(driversProvider).value ?? const <DriverProfile>[])
        if (d.available && d.id != c.driverId && !busy.contains(d.id)) d,
    ];
    final picked = await showModalBottomSheet<DriverProfile>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: drivers.isEmpty
            ? const Padding(
                padding: EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Text('Aucun autre chauffeur libre ce jour-là.',
                    key: Key('reassign_none')),
              )
            : ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
                    child: Text('Confier la mission à…',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  for (final d in drivers)
                    ListTile(
                      key: Key('reassign_${d.id}'),
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.accent,
                        child: Icon(Icons.person_outline, color: AppColors.ink),
                      ),
                      title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: d.phone.isEmpty ? null : Text(d.phone),
                      onTap: () => Navigator.of(ctx).pop(d),
                    ),
                ],
              ),
      ),
    );
    if (picked == null || !mounted) return;
    final by = ref.read(authRepositoryProvider).currentUser;
    if (by == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(collectionsRepositoryProvider).reassignDriver(c.id, picked, by);
      if (mounted) showMessage(context, 'Mission confiée à ${picked.name}. Il doit la confirmer.');
    } on TourException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Réattribution impossible : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    if (c.driverResponse == DriverResponse.pending) {
      return InfoBox(
        '${c.driverName} n’a pas encore confirmé la mission.',
        key: const Key('driver_pending'),
        tone: InfoBoxTone.info,
        icon: Icons.hourglass_top_rounded,
      );
    }
    return InfoBox(
      '${c.driverName} a refusé la mission'
      '${c.driverRespondedAt == null ? '' : ' le ${formatDateTime(c.driverRespondedAt!)}'}.',
      key: const Key('driver_refused'),
      tone: InfoBoxTone.danger,
      icon: Icons.do_not_disturb_on_outlined,
      children: [
        if ((c.refuseReason ?? '').isNotEmpty) Text('« ${c.refuseReason} »'),
        const SizedBox(height: 10),
        AppButton(
          key: const Key('reassign'),
          label: 'Confier à un autre chauffeur',
          icon: Icons.swap_horiz,
          loading: _busy,
          onPressed: _busy ? null : _reassign,
        ),
      ],
    );
  }
}
