import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../admin/domain/user_admin.dart';
import '../../auth/domain/app_user.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../planning/domain/collection.dart';
import '../../planning/presentation/route_map.dart';
import '../domain/tour.dart';
import 'stop_widgets.dart';

/// Espace Chauffeur « Ma tournée » (US16) : collectes attribuées, celle du
/// jour d'abord, arrêts dans l'ordre avec l'heure prévue, trajet sur la
/// carte CARTO. À chaque arrêt : « Je suis arrivé » → « Collecté », ou
/// « Problème » avec un commentaire obligatoire (US17).
class DriverHomeScreen extends ConsumerStatefulWidget {
  const DriverHomeScreen({super.key, this.initialCollectionId});

  /// Collecte à afficher à l'ouverture (depuis le planning).
  final String? initialCollectionId;

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen> {
  /// Collecte affichée ; `null` : la première de la tournée.
  late String? _selectedId = widget.initialCollectionId;

  @override
  void didUpdateWidget(DriverHomeScreen old) {
    super.didUpdateWidget(old);
    if (widget.initialCollectionId != old.initialCollectionId) {
      _selectedId = widget.initialCollectionId;
    }
  }

  /// Arrêt en cours d'enregistrement (bouton en chargement).
  int? _busyOrder;

  Future<void> _act(
    Collection c,
    CollectionStop stop,
    StopAction action,
  ) async {
    final driver = ref.read(authRepositoryProvider).currentUser;
    if (driver == null) return;
    String? comment;
    if (action == StopAction.problem) {
      comment = await showDialog<String>(
        context: context,
        builder: (_) => _ProblemDialog(stop: stop),
      );
      if (comment == null) return;
    }
    setState(() => _busyOrder = stop.order);
    try {
      final update = await ref
          .read(collectionsRepositoryProvider)
          .updateStop(c.id, stop.order, action, driver, comment: comment);
      if (!mounted) return;
      showMessage(
        context,
        update.completed
            ? 'Tournée terminée. Merci !'
            : '${stop.storeName} : ${update.stop.status.label}.',
      );
    } on TourException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Enregistrement impossible : $e');
    } finally {
      if (mounted) setState(() => _busyOrder = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final collections = ref.watch(driverCollectionsProvider);
    final stores = {
      for (final s in ref.watch(storesProvider).value ?? const <Store>[])
        s.id: s,
    };
    return Scaffold(
      appBar: BigAppBar(
        overline: user == null ? 'Chauffeur' : 'Chauffeur · ${user.name}',
        title: 'Ma tournée',
        actions: const [NotificationBell(), LogoutButton()],
      ),
      bottomNavigationBar: const RoleBottomNav(
        role: UserRole.driver,
        selectedIndex: 0,
      ),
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
                  message:
                      'Vos collectes apparaîtront ici dès que le responsable '
                      'logistique aura validé une planification.',
                ),
              ),
            );
          }
          final current = tour.firstWhere(
            (c) => c.id == _selectedId,
            orElse: () => tour.first,
          );
          final others = tour.where((c) => c.id != current.id).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _TourHeader(current, now: now),
              const SizedBox(height: 12),
              RouteMap(
                depot: current.depot,
                stops: [for (final s in current.stops) s.toPlanningStop()],
              ),
              const SizedBox(height: 6),
              Text(
                // Estimation retenue à la planification (arrêts de 15 min
                // compris) ; l'encart de la carte donne le trajet routier réel.
                'Estimation du plan : ${formatDistance(current.distanceKm)} · '
                '${formatDuration(current.durationMin)} arrêts compris',
                style: const TextStyle(fontSize: 12, color: AppColors.ink3),
              ),
              const SizedBox(height: 20),
              const Text(
                'Arrêts',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              for (final s in current.stops) ...[
                StopCard(
                  collection: current,
                  stop: s,
                  store: stores[s.storeId],
                  busy: _busyOrder == s.order,
                  onAction: (a) => _act(current, s, a),
                ),
                const SizedBox(height: 10),
              ],
              if (others.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Autres collectes',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                for (final (motionIndex, c) in others.indexed) ...[
                  FadeSlideIn(
                    index: motionIndex,
                    child: _OtherCollectionTile(
                      c,
                      onTap: () => setState(() => _selectedId = c.id),
                    ),
                  ),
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
    // Carte héros de la tournée : dégradé de la marque, texte blanc.
    return Container(
      decoration: BoxDecoration(
        gradient: AppGradients.brand,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        today ? "Aujourd'hui" : 'Prochaine collecte',
                        key: const Key('tour_day'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: AppColors.accentContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatLongDate(c.date),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${c.zone} · ${c.vehiclePlate}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xCCFFFFFF),
                        ),
                      ),
                    ],
                  ),
                ),
                CollectionStatusPill(c.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatTile(label: 'Arrêts', value: '${p.total}', onDark: true),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    label: 'Colis',
                    value: '${c.totalParcels}',
                    onDark: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatTile(
                    label: 'Départ',
                    value: c.stops.isEmpty ? '—' : c.stops.first.plannedTime,
                    onDark: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TourProgress(done: p.done, total: p.total, onDark: true),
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
  Widget build(BuildContext context) => Pill(status.label, switch (status) {
    CollectionStatus.inProgress => (
      background: AppColors.infoContainer,
      foreground: AppColors.info,
    ),
    CollectionStatus.done => (
      background: const Color(0xFFDCFCE7),
      foreground: AppColors.success,
    ),
    CollectionStatus.cancelled => (
      background: AppColors.dangerContainer,
      foreground: AppColors.danger,
    ),
    _ => (
      background: const Color(0xFFEDE9FE),
      foreground: const Color(0xFF6D28D9),
    ),
  });
}

/// Carte d'un arrêt : ordre, magasin, adresse, colis, heure prévue, état
/// et actions du chauffeur (US17).
class StopCard extends StatelessWidget {
  const StopCard({
    super.key,
    required this.collection,
    required this.stop,
    this.store,
    this.onAction,
    this.busy = false,
  });
  final Collection collection;
  final CollectionStop stop;
  final Store? store;
  final ValueChanged<StopAction>? onAction;
  final bool busy;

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
                    Text(
                      stop.storeName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    if (store != null && store!.address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        store!.address,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.ink2,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      '${stop.ref} · ${stop.parcels} colis',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.ink3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    stop.plannedTime,
                    key: Key('stop_time_${stop.order}'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  StopBadge(stop.status, key: Key('stop_status_${stop.order}')),
                ],
              ),
            ],
          ),
          if (stopTimeLine(stop) case final line?) ...[
            const SizedBox(height: 8),
            Text(
              line,
              key: Key('stop_done_${stop.order}'),
              style: const TextStyle(fontSize: 12, color: AppColors.ink3),
            ),
          ],
          if (stop.comment != null) ...[
            const SizedBox(height: 10),
            InfoBox('Problème : ${stop.comment}', tone: InfoBoxTone.danger),
          ],
          if (onAction != null && availableActions(stop.status).isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (i, a) in availableActions(stop.status).indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    flex: a == StopAction.problem ? 2 : 3,
                    child: AppButton(
                      key: Key('stop_${a.name}_${stop.order}'),
                      label: a.label,
                      icon: switch (a) {
                        StopAction.arrive => Icons.place_outlined,
                        StopAction.collect => Icons.inventory_2_outlined,
                        StopAction.problem => Icons.report_problem_outlined,
                      },
                      variant: switch (a) {
                        StopAction.arrive => AppButtonVariant.primary,
                        StopAction.collect => AppButtonVariant.success,
                        StopAction.problem => AppButtonVariant.danger,
                      },
                      loading: busy && a != StopAction.problem,
                      onPressed: busy ? null : () => onAction!(a),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

/// Saisie du commentaire obligatoire d'un problème (US17).
class _ProblemDialog extends StatefulWidget {
  const _ProblemDialog({required this.stop});
  final CollectionStop stop;

  @override
  State<_ProblemDialog> createState() => _ProblemDialogState();
}

class _ProblemDialogState extends State<_ProblemDialog> {
  final _comment = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _comment.text.trim();
    if (text.isEmpty) {
      setState(
        () => _error =
            'Un commentaire est obligatoire pour signaler un problème.',
      );
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Problème · ${widget.stop.storeName}'),
    content: LabeledField(
      label: 'Commentaire (obligatoire)',
      controller: _comment,
      fieldKey: const Key('problem_comment'),
      hint: 'Magasin fermé, colis non prêts…',
      maxLines: 3,
      error: _error == null
          ? null
          : Text(
              _error!,
              key: const Key('problem_error'),
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
    ),
    actions: [
      TextButton(
        key: const Key('problem_cancel'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Annuler'),
      ),
      FilledButton(
        key: const Key('problem_confirm'),
        onPressed: _submit,
        child: const Text('Signaler'),
      ),
    ],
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
                  Text(
                    '${formatLongDate(c.date)} · ${c.zone}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${plural(c.stops.length, 'arrêt')} · ${c.totalParcels} colis',
                    style: const TextStyle(fontSize: 12, color: AppColors.ink3),
                  ),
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
