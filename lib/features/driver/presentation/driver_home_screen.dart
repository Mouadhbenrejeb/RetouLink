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
import 'mission_widgets.dart';
import 'navigation_links.dart';
import 'stop_widgets.dart';

/// Espace Chauffeur « Ma tournée » (US16) : collectes attribuées, celle du
/// jour d'abord. Une mission nouvelle s'ouvre en « À confirmer » : le
/// chauffeur l'accepte (glisser) ou la refuse avec un motif. Ensuite :
/// trajet sur la carte nuit, itinéraire dans Google Maps, et à chaque
/// arrêt « Je suis arrivé » → « Collecté », ou « Problème » (US17).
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

  /// Réponse à la mission en cours d'envoi.
  bool _responding = false;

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
            ? 'Tournée bouclée. Bon retour au dépôt !'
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

  Future<void> _respond(Collection c, {required bool accept}) async {
    final driver = ref.read(authRepositoryProvider).currentUser;
    if (driver == null) return;
    String? reason;
    if (!accept) {
      reason = await showDialog<String>(
        context: context,
        builder: (_) => const RefuseMissionDialog(),
      );
      if (reason == null) return;
    }
    setState(() => _responding = true);
    try {
      await ref
          .read(collectionsRepositoryProvider)
          .respondToMission(c.id, driver, accept: accept, reason: reason);
      if (!mounted) return;
      showMessage(
        context,
        accept
            ? 'Mission acceptée. Bonne route !'
            : 'Mission refusée. La logistique est prévenue.',
      );
    } on TourException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Envoi impossible : $e');
    } finally {
      if (mounted) setState(() => _responding = false);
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
                  title: 'Rien de prévu pour toi',
                  message:
                      'Tes missions arrivent ici dès que la logistique '
                      'planifie une tournée. Tu pourras les accepter ou les refuser.',
                ),
              ),
            );
          }
          final current = tour.firstWhere(
            (c) => c.id == _selectedId,
            orElse: () => tour.first,
          );
          final others = tour.where((c) => c.id != current.id).toList();
          final pending = current.awaitsDriver;
          final waiting = others.where((c) => c.awaitsDriver).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              // Une nouvelle mission attend pendant qu'une autre tournée est
              // affichée : bandeau pour aller y répondre.
              if (waiting.isNotEmpty) ...[
                PendingMissionBanner(
                  key: const Key('pending_banner'),
                  count: waiting.length,
                  first: waiting.first,
                  onTap: () => setState(() => _selectedId = waiting.first.id),
                ),
                const SizedBox(height: 12),
              ],
              if (pending)
                MissionOffer(
                  collection: current,
                  busy: _responding,
                  onAccept: () => _respond(current, accept: true),
                  onRefuse: () => _respond(current, accept: false),
                )
              else
                _TourHeader(current, now: now),
              const SizedBox(height: 22),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: pending ? 'Les arrêts ' : 'Arrêts '),
                  TextSpan(
                    text: pending ? 'à confirmer' : 'dans l’ordre',
                    style: AppFonts.accent(18, color: AppColors.ink3),
                  ),
                ]),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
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
                  // Pas d'action tant que la mission n'est pas acceptée.
                  onAction: pending ? null : (a) => _act(current, s, a),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                // Estimation retenue à la planification (arrêts de 15 min
                // compris) ; l'encart de la carte donne le trajet routier réel.
                'Estimation du plan : ${formatDistance(current.distanceKm)} · '
                '${formatDuration(current.durationMin)} arrêts compris',
                style: const TextStyle(fontSize: 12, color: AppColors.ink3),
              ),
              if (others.isNotEmpty) ...[
                const SizedBox(height: 22),
                const Text(
                  'Autres collectes',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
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

/// Bloc nuit de la tournée acceptée : jour, chiffres, avancement, carte
/// (prochain arrêt en citron) et départ vers Google Maps.
class _TourHeader extends StatelessWidget {
  const _TourHeader(this.c, {required this.now});
  final Collection c;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = progressOf(c);
    final today = isToday(c, now);
    final next = nextStop(c);
    final focus = next == null ? null : c.stops.indexOf(next);
    final finished = c.status == CollectionStatus.done;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(30),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        today ? "Aujourd'hui" : 'Prochaine collecte',
                        key: const Key('tour_day'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatLongDate(c.date),
                        style: const TextStyle(
                          fontSize: 24,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c.zone} · ${c.vehiclePlate}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.onDarkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                CollectionStatusPill(c.status, response: c.driverResponse),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: MissionNumbers(c),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TourProgress(done: p.done, total: p.total, onDark: true),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: RouteMap(
              depot: c.depot,
              stops: [for (final s in c.stops) s.toPlanningStop()],
              dark: true,
              focus: focus,
              radius: 24,
              height: 280,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
            child: finished
                ? const TourDoneBanner()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (next != null)
                        NavigateButton(
                          key: const Key('navigate_next'),
                          title: 'Itinéraire · arrêt ${next.order}',
                          subtitle: next.storeName,
                          onPressed: () => openDirections(context, nextStopDirections(next)),
                        ),
                      const SizedBox(height: 4),
                      TextButton.icon(
                        key: const Key('navigate_tour'),
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () => openDirections(context, tourDirections(c)),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: const Text('Toute la tournée dans Google Maps'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Badge du statut d'une collecte (Planifiée, En cours, Terminée…). Une
/// collecte planifiée affiche aussi la réponse du chauffeur.
class CollectionStatusPill extends StatelessWidget {
  const CollectionStatusPill(this.status, {super.key, this.response = DriverResponse.accepted});
  final CollectionStatus status;
  final DriverResponse response;

  @override
  Widget build(BuildContext context) {
    final waiting = status == CollectionStatus.accepted && response != DriverResponse.accepted;
    if (waiting) {
      return Pill(
        response == DriverResponse.pending ? 'À confirmer' : 'Refusée',
        response == DriverResponse.pending
            ? (background: AppColors.accent, foreground: AppColors.ink)
            : (background: AppColors.dangerContainer, foreground: AppColors.danger),
      );
    }
    return Pill(status.label, switch (status) {
      CollectionStatus.inProgress => (
        background: AppColors.primaryContainer,
        foreground: AppColors.primaryDark,
      ),
      CollectionStatus.done => (
        background: AppColors.accentContainer,
        foreground: AppColors.ink,
      ),
      CollectionStatus.cancelled => (
        background: AppColors.dangerContainer,
        foreground: AppColors.danger,
      ),
      _ => (
        background: AppColors.primaryContainer,
        foreground: AppColors.primaryDark,
      ),
    });
  }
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
  Widget build(BuildContext context) => Container(
    key: Key('stop_${stop.order}'),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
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
                        fontSize: 12.5,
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
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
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
            const SizedBox(height: 14),
            Row(
              children: [
                for (final (i, a) in availableActions(stop.status).indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    flex: a == StopAction.problem ? 4 : 5,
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
                        StopAction.collect => AppButtonVariant.lime,
                        StopAction.problem => AppButtonVariant.secondary,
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
