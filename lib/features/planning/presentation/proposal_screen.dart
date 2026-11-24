import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/collection.dart';
import '../domain/planning.dart';
import '../domain/resources.dart';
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
  PlanningInput? _input;
  PlanningProposal? _proposal;
  String? _error;
  bool _loading = true;
  bool _editing = false;
  bool _saving = false;
  List<String> _saveErrors = const [];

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
    final collections = await ref.read(collectionsProvider.future);
    final byId = {for (final s in stores) s.id: s};
    final group = groupByZone(requests, byId)
        .where((g) => g.zone == widget.zone)
        .firstOrNull;
    final busy = busyFrom(collections);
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
      busyDriverIds: busy.drivers,
      busyVehicleIds: busy.vehicles,
    );
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
      _editing = false;
      _saveErrors = const [];
    });
    try {
      final input = await _loadInput();
      final proposal = await ref.read(planningServiceProvider).propose(input);
      if (mounted) {
        setState(() {
          _input = input;
          _proposal = proposal;
        });
      }
    } on PlanningException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Planification impossible : $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Règles de la proposition + disponibilité du chauffeur et du véhicule.
  List<String> _errorsOf(PlanningProposal p) {
    final input = _input;
    return [
      ...p.validate(),
      if (input != null && !input.driverFree(p.driver.id, p.date))
        '${p.driver.name} a déjà une collecte ce jour-là.',
      if (input != null && !input.vehicleFree(p.vehicle.id, p.date))
        'Le véhicule ${p.vehicle.plate} est déjà pris ce jour-là.',
    ];
  }

  /// Modification par la logistique (US15) : la proposition devient manuelle.
  void _modify(PlanningProposal Function(PlanningProposal p) change) => setState(() {
        _proposal = change(_proposal!).copyWith(source: PlanningSource.manual);
        _saveErrors = const [];
      });

  void _move(int from, int to) => _modify((p) {
        final stops = [...p.stops];
        stops.insert(to, stops.removeAt(from));
        return p.copyWith(stops: stops);
      });

  Future<void> _pickDate(PlanningProposal p) async {
    final first = nextWorkingDay(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: p.date.isBefore(first) ? first : p.date,
      firstDate: first,
      lastDate: first.add(const Duration(days: 60)),
      selectableDayPredicate: isWorkingDay,
      helpText: 'Date de collecte',
    );
    if (picked != null) _modify((p) => p.copyWith(date: picked));
  }

  Future<void> _accept(PlanningProposal p) async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;
    final errors = _errorsOf(p);
    if (errors.isNotEmpty) {
      setState(() => _saveErrors = errors);
      return;
    }
    setState(() => _saving = true);
    try {
      final c = await ref.read(collectionsRepositoryProvider).acceptProposal(p, user);
      if (!mounted) return;
      showMessage(
          context,
          'Collecte du ${formatLongDate(c.date)} planifiée : '
          '${plural(c.stops.length, 'demande')} « Planifiée ».');
      context.pop();
    } on PlanningException catch (e) {
      setState(() => _saveErrors = [e.message]);
    } catch (e) {
      setState(() => _saveErrors = ['Enregistrement impossible : $e']);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refuse() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Refuser la proposition ?'),
        content: const Text(
            'Aucune collecte ne sera créée : les demandes restent dans la liste à planifier.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler')),
          TextButton(
              key: const Key('confirm_refuse'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Refuser')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    showMessage(context, 'Proposition refusée : les demandes restent à planifier.');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    // Garde les données à jour pendant que l'écran est ouvert.
    ref.watch(vehiclesProvider);
    ref.watch(driversProvider);
    ref.watch(depotProvider);
    ref.watch(collectionsProvider);
    final isAi = ref.watch(appModeProvider) == AppMode.firebase;
    final p = _proposal;
    final errors = p == null ? const <String>[] : [..._saveErrors, ..._errorsOf(p)];
    final shown = errors.toSet().toList();
    return Scaffold(
      appBar: DetailAppBar(overline: 'Proposition de collecte', title: widget.zone),
      body: _loading
          ? _Loading(isAi: isAi)
          : _error != null || p == null
              ? Center(
                  child: SingleChildScrollView(
                    child: EmptyState(
                      icon: Icons.route_outlined,
                      title: 'Pas de proposition',
                      message: _error ?? 'Aucune proposition.',
                    ),
                  ),
                )
              : ProposalView(
                  p,
                  header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProposalMap(p),
                      if (shown.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ErrorList(shown, key: const Key('proposal_errors')),
                      ],
                      if (_editing && _input != null) ...[
                        const SizedBox(height: 12),
                        _EditPanel(
                          proposal: p,
                          input: _input!,
                          onPickDate: () => _pickDate(p),
                          onDriver: (d) => _modify((p) => p.copyWith(driver: d)),
                          onVehicle: (v) => _modify((p) => p.copyWith(vehicle: v)),
                        ),
                      ],
                    ],
                  ),
                  onMoveUp: _editing ? (i) => _move(i, i - 1) : null,
                  onMoveDown: _editing ? (i) => _move(i, i + 1) : null,
                ),
      bottomNavigationBar: _loading
          ? null
          : p == null
              ? ActionBar(
                  children: [
                    AppButton(
                      key: const Key('regenerate'),
                      label: 'Recalculer la proposition',
                      icon: Icons.refresh,
                      variant: AppButtonVariant.outline,
                      onPressed: _generate,
                    ),
                  ],
                )
              : ActionBar(
                  children: [
                    AppButton(
                      key: const Key('accept_proposal'),
                      label: _editing ? 'Accepter la proposition modifiée' : 'Accepter',
                      icon: Icons.check,
                      variant: AppButtonVariant.success,
                      loading: _saving,
                      onPressed: shown.isEmpty && !_saving ? () => _accept(p) : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            key: const Key('modify_proposal'),
                            label: _editing ? 'Terminer' : 'Modifier',
                            icon: _editing ? Icons.done : Icons.edit_outlined,
                            variant: AppButtonVariant.outline,
                            onPressed: _saving
                                ? null
                                : () => setState(() => _editing = !_editing),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton(
                            key: const Key('refuse_proposal'),
                            label: 'Refuser',
                            variant: AppButtonVariant.danger,
                            onPressed: _saving ? null : _refuse,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
    );
  }
}

/// Modification de la date, du chauffeur et du véhicule (US15) ; l'ordre
/// des arrêts se change avec les flèches de la liste.
class _EditPanel extends StatelessWidget {
  const _EditPanel({
    required this.proposal,
    required this.input,
    required this.onPickDate,
    required this.onDriver,
    required this.onVehicle,
  });

  final PlanningProposal proposal;
  final PlanningInput input;
  final VoidCallback onPickDate;
  final ValueChanged<DriverProfile> onDriver;
  final ValueChanged<Vehicle> onVehicle;

  @override
  Widget build(BuildContext context) {
    final drivers = input.usableDrivers;
    final vehicles = input.usableVehicles;
    return Card(
      key: const Key('edit_panel'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Modifier la proposition',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('Changez la date, le chauffeur, le véhicule ou l\'ordre des arrêts '
                '(flèches) : distance, horaires et remplissage sont recalculés.',
                style: TextStyle(fontSize: 12, color: AppColors.ink3)),
            const SizedBox(height: 12),
            Labeled(
              label: 'Date de collecte',
              child: OutlinedButton.icon(
                key: const Key('edit_date'),
                onPressed: onPickDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(formatLongDate(proposal.date)),
              ),
            ),
            const SizedBox(height: 12),
            Labeled(
              label: 'Chauffeur',
              child: DropdownButtonFormField<String>(
                key: const Key('edit_driver'),
                initialValue: proposal.driver.id,
                isExpanded: true,
                borderRadius: BorderRadius.circular(12),
                decoration:
                    const InputDecoration(prefixIcon: Icon(Icons.badge_outlined, size: 20)),
                items: [
                  for (final d in drivers)
                    DropdownMenuItem(
                        value: d.id,
                        child: Text(d.name, style: const TextStyle(fontSize: 15))),
                ],
                onChanged: (id) => onDriver(drivers.firstWhere((d) => d.id == id)),
              ),
            ),
            const SizedBox(height: 12),
            Labeled(
              label: 'Véhicule',
              child: DropdownButtonFormField<String>(
                key: const Key('edit_vehicle'),
                initialValue: proposal.vehicle.id,
                isExpanded: true,
                borderRadius: BorderRadius.circular(12),
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.local_shipping_outlined, size: 20)),
                items: [
                  for (final v in vehicles)
                    DropdownMenuItem(
                        value: v.id,
                        child: Text('${v.plate} · ${v.capacityParcels} colis',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15))),
                ],
                onChanged: (id) => onVehicle(vehicles.firstWhere((v) => v.id == id)),
              ),
            ),
          ],
        ),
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
  const ProposalView(this.p, {super.key, this.header, this.onMoveUp, this.onMoveDown});
  final PlanningProposal p;

  /// Réordonner les arrêts (mode modification, US15).
  final void Function(int index)? onMoveUp;
  final void Function(int index)? onMoveDown;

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
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Pill(p.source.label, sourceColors, key: const Key('proposal_source')),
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
        StopList(p, onMoveUp: onMoveUp, onMoveDown: onMoveDown),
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
