import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/planning.dart';
import '../domain/zone_groups.dart';
import 'route_map.dart';

/// Proposition de planification d'une zone (US13) : date, chauffeur,
/// véhicule, ordre des arrêts, distance, durée et taux de remplissage.
class ProposalScreen extends ConsumerStatefulWidget {
  const ProposalScreen({super.key, required this.zone});
  final String zone;

  @override
  ConsumerState<ProposalScreen> createState() => _ProposalScreenState();
}

class _ProposalScreenState extends ConsumerState<ProposalScreen> {
  PlanningProposal? _proposal;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_generate);
  }

  /// Rassemble les données de la zone pour le planificateur.
  Future<PlanningInput> _loadInput() async {
    final requests = await ref.read(allRequestsProvider.future);
    final stores = await ref.read(storesProvider.future);
    final depot = await ref.read(depotProvider.future);
    final vehicles = await ref.read(vehiclesProvider.future);
    final drivers = await ref.read(driversProvider.future);
    final byId = {for (final s in stores) s.id: s};
    final group = groupByZone(requests, byId)
        .where((g) => g.zone == widget.zone)
        .firstOrNull;
    return PlanningInput(
      zone: widget.zone,
      depot: depot,
      stops: [
        for (final r in group?.requests ?? const [])
          if (byId[r.storeId] case final s?)
            PlanningStop(
              requestId: r.id,
              ref: r.ref,
              storeId: s.id,
              storeName: s.name,
              lat: s.lat,
              lng: s.lng,
              parcels: r.parcels,
            ),
      ],
      vehicles: vehicles,
      drivers: drivers,
      now: DateTime.now(),
    );
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final input = await _loadInput();
      final proposal = await ref.read(planningServiceProvider).propose(input);
      if (mounted) setState(() => _proposal = proposal);
    } on PlanningException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Planification impossible : $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Garde les données à jour pendant que l'écran est ouvert.
    ref.watch(vehiclesProvider);
    ref.watch(driversProvider);
    ref.watch(depotProvider);
    final isAi = ref.watch(appModeProvider) == AppMode.firebase;
    final p = _proposal;
    return Scaffold(
      appBar: DetailAppBar(overline: 'Proposition de collecte', title: widget.zone),
      body: _loading
          ? _Loading(isAi: isAi)
          : _error != null
              ? Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EmptyState(
                          icon: Icons.route_outlined,
                          title: 'Pas de proposition',
                          message: _error!,
                        ),
                      ],
                    ),
                  ),
                )
              : ProposalView(p!, header: ProposalMap(p)),
      bottomNavigationBar: _loading
          ? null
          : ActionBar(
              children: [
                AppButton(
                  key: const Key('regenerate'),
                  label: 'Recalculer la proposition',
                  icon: Icons.refresh,
                  variant: AppButtonVariant.outline,
                  onPressed: _generate,
                ),
              ],
            ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.isAi});
  final bool isAi;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              isAi
                  ? 'Gemini prépare la proposition de collecte…'
                  : 'Calcul de la proposition de collecte…',
              style: const TextStyle(fontSize: 14, color: AppColors.ink2),
            ),
          ],
        ),
      );
}

/// Carte CARTO du trajet proposé (US14) et sa légende.
class ProposalMap extends StatelessWidget {
  const ProposalMap(this.p, {super.key});
  final PlanningProposal p;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RouteMap(depot: p.depot, stops: p.stops),
          RouteSummary(p),
        ],
      );
}

/// Contenu d'une proposition (réutilisé après modification, US15).
class ProposalView extends StatelessWidget {
  const ProposalView(this.p, {super.key, this.header});
  final PlanningProposal p;

  /// Widget affiché tout en haut (ex. carte du trajet, US14).
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final fill = p.fillRate;
    final sourceColors = p.source == PlanningSource.ai
        ? (background: const Color(0xFFEDE9FE), foreground: const Color(0xFF6D28D9))
        : (background: AppColors.surfaceVariant, foreground: AppColors.ink2);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        ?header,
        if (header != null) const SizedBox(height: 12),
        Row(
          children: [
            Pill(p.source.label, sourceColors, key: const Key('proposal_source')),
            const Spacer(),
            Text(plural(p.stops.length, 'arrêt'),
                style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
          ],
        ),
        if (p.warning != null) ...[
          const SizedBox(height: 10),
          InfoBox(p.warning!,
              key: const Key('proposal_warning'), icon: Icons.warning_amber_outlined),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: InfoTile(
                  key: const Key('proposal_date'),
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: formatLongDate(p.date)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InfoTile(
                  icon: Icons.schedule,
                  label: 'Départ du dépôt',
                  value: formatClock(tourStartMinutes)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: InfoTile(
                  key: const Key('proposal_driver'),
                  icon: Icons.badge_outlined,
                  label: 'Chauffeur',
                  value: p.driver.name),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InfoTile(
                  key: const Key('proposal_vehicle'),
                  icon: Icons.local_shipping_outlined,
                  label: 'Véhicule',
                  value: p.vehicle.plate),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Remplissage estimé',
                          style: TextStyle(fontSize: 13, color: AppColors.ink3)),
                    ),
                    Text(
                      '${p.totalParcels} / ${p.vehicle.capacityParcels} colis · '
                      '${(fill * 100).round()} %',
                      key: const Key('proposal_fill'),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: fill.clamp(0, 1).toDouble(),
                    minHeight: 8,
                    backgroundColor: AppColors.surfaceVariant,
                    color: fill > 1 ? AppColors.danger : AppColors.success,
                  ),
                ),
                if (p.vehicle.label.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(p.vehicle.label,
                      style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: StatTile(
                  key: const Key('proposal_distance'),
                  label: 'Distance (vol d\'oiseau)',
                  value: formatDistance(p.distanceKm)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                  key: const Key('proposal_duration'),
                  label: 'Durée estimée',
                  value: formatDuration(p.durationMin)),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('Ordre des arrêts',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const SizedBox(height: 10),
        StopList(p),
        if (p.deferred.isNotEmpty) ...[
          const SizedBox(height: 12),
          InfoBox(
            'Capacité insuffisante : ${p.deferred.map((s) => s.ref).join(', ')} '
            'reste${p.deferred.length > 1 ? 'nt' : ''} à planifier.',
            key: const Key('proposal_deferred'),
            tone: InfoBoxTone.danger,
            icon: Icons.inventory_2_outlined,
          ),
        ],
        if (p.rationale.isNotEmpty) ...[
          const SizedBox(height: 12),
          InfoBox('Justification : ${p.rationale}',
              tone: InfoBoxTone.neutral, icon: Icons.lightbulb_outline),
        ],
      ],
    );
  }
}

/// Arrêts numérotés avec l'heure d'arrivée prévue.
class StopList extends StatelessWidget {
  const StopList(this.p, {super.key, this.onMoveUp, this.onMoveDown});
  final PlanningProposal p;

  /// Si fournis, des flèches permettent de changer l'ordre (US15).
  final void Function(int index)? onMoveUp;
  final void Function(int index)? onMoveDown;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(
          children: [
            _row(
              leading: const Icon(Icons.warehouse_outlined, size: 18, color: Colors.white),
              title: p.depot.name,
              subtitle: 'Départ',
              time: formatClock(tourStartMinutes),
            ),
            for (final (i, s) in p.stops.indexed) ...[
              const Divider(indent: 16, endIndent: 16),
              _row(
                key: Key('stop_$i'),
                leading: Text('${i + 1}',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                title: s.storeName,
                subtitle: '${s.ref} · ${s.parcels} colis',
                time: formatClock(p.plannedMinutes[i]),
                trailing: onMoveUp == null
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: Key('stop_up_$i'),
                            tooltip: 'Monter',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_upward, size: 18),
                            onPressed: i == 0 ? null : () => onMoveUp!(i),
                          ),
                          IconButton(
                            key: Key('stop_down_$i'),
                            tooltip: 'Descendre',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_downward, size: 18),
                            onPressed:
                                i == p.stops.length - 1 ? null : () => onMoveDown!(i),
                          ),
                        ],
                      ),
              ),
            ],
          ],
        ),
      );

  Widget _row({
    Key? key,
    required Widget leading,
    required String title,
    required String subtitle,
    required String time,
    Widget? trailing,
  }) =>
      Padding(
        key: key,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration:
                  const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: leading,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                ],
              ),
            ),
            Text(time,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink2)),
            ?trailing,
          ],
        ),
      );
}
