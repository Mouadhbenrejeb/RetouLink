import '../../auth/domain/app_user.dart';
import '../../planning/domain/collection.dart';
import '../../returns/domain/return_request.dart';

/// Action du chauffeur sur un arrêt (US17).
enum StopAction {
  arrive('Je suis arrivé'),
  collect('Collecté'),
  problem('Problème');

  const StopAction(this.label);
  final String label;
}

class TourException implements Exception {
  const TourException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Collectes à afficher dans « Ma tournée » (US16) : celles du chauffeur,
/// planifiées ou en cours, aujourd'hui d'abord, puis les prochaines dans
/// l'ordre chronologique, puis celles en retard (la plus récente d'abord).
/// Une tournée terminée aujourd'hui reste visible, après celles à faire.
List<Collection> driverTour(Iterable<Collection> collections, String driverId,
    {required DateTime now}) {
  final today = DateTime(now.year, now.month, now.day);
  bool active(Collection c) =>
      c.status == CollectionStatus.accepted || c.status == CollectionStatus.inProgress;
  int rank(Collection c) {
    final d = DateTime(c.date.year, c.date.month, c.date.day);
    if (d == today) return active(c) ? 0 : 1;
    return d.isAfter(today) ? 2 : 3;
  }

  final list = collections
      .where((c) =>
          c.driverId == driverId &&
          (active(c) || (c.status == CollectionStatus.done && isToday(c, now))))
      .toList();
  list.sort((a, b) {
    final ra = rank(a), rb = rank(b);
    if (ra != rb) return ra - rb;
    return ra == 3 ? b.date.compareTo(a.date) : a.date.compareTo(b.date);
  });
  return list;
}

/// La collecte a lieu le jour de [now].
bool isToday(Collection c, DateTime now) =>
    c.date.year == now.year && c.date.month == now.month && c.date.day == now.day;

/// Avancement d'une collecte : arrêts terminés (collectés ou en problème).
({int done, int total, int problems}) progressOf(Collection c) => (
      done: c.stops.where((s) => s.status.isFinal).length,
      total: c.stops.length,
      problems: c.stops.where((s) => s.status == StopStatus.problem).length,
    );

/// Actions proposées pour un arrêt dans l'état [s].
List<StopAction> availableActions(StopStatus s) => switch (s) {
      StopStatus.toDo => const [StopAction.arrive, StopAction.problem],
      StopStatus.arrived => const [StopAction.collect, StopAction.problem],
      StopStatus.collected || StopStatus.problem => const [],
    };

/// Résultat d'une mise à jour d'arrêt : la collecte modifiée, l'arrêt
/// concerné et, si les colis sont collectés, l'entrée d'historique de la
/// demande (« Planifiée » → « Collectée »).
class StopUpdate {
  const StopUpdate({required this.collection, required this.stop, this.requestChange});
  final Collection collection;
  final CollectionStop stop;
  final StatusChange? requestChange;

  /// La collecte vient de passer « Terminée ».
  bool get completed => collection.status == CollectionStatus.done;
}

/// Règles de mise à jour d'un arrêt par le chauffeur (US17).
///
/// - seul le chauffeur de la collecte peut la mettre à jour ;
/// - la collecte doit être planifiée ou en cours ;
/// - « Je suis arrivé » → « Collecté », ou « Problème » (commentaire
///   obligatoire) ; un arrêt collecté ou en problème est définitif ;
/// - la première action passe la collecte « En cours » ; quand tous les
///   arrêts sont collectés ou en problème, elle passe « Terminée ».
StopUpdate decideStopUpdate(
  Collection c,
  int order,
  StopAction action, {
  required AppUser driver,
  String? comment,
  DateTime? at,
}) {
  if (driver.role != UserRole.driver || driver.id != c.driverId) {
    throw const TourException('Seul le chauffeur de la collecte peut la mettre à jour.');
  }
  if (c.status != CollectionStatus.accepted && c.status != CollectionStatus.inProgress) {
    throw TourException('La collecte est « ${c.status.label} » : '
        'elle ne peut plus être modifiée.');
  }
  final index = c.stops.indexWhere((s) => s.order == order);
  if (index < 0) throw TourException('Arrêt introuvable : $order');
  final current = c.stops[index];
  if (!availableActions(current.status).contains(action)) {
    throw TourException('Arrêt « ${current.storeName} » déjà '
        '« ${current.status.label} » : action « ${action.label} » impossible.');
  }
  final note = comment?.trim() ?? '';
  if (action == StopAction.problem && note.isEmpty) {
    throw const TourException('Un commentaire est obligatoire pour signaler un problème.');
  }
  final now = at ?? DateTime.now();
  final stop = switch (action) {
    StopAction.arrive => current.copyWith(status: StopStatus.arrived, arrivedAt: now),
    StopAction.collect => current.copyWith(status: StopStatus.collected, doneAt: now),
    StopAction.problem =>
      current.copyWith(status: StopStatus.problem, doneAt: now, comment: note),
  };
  final stops = [...c.stops]..[index] = stop;
  final finished = stops.every((s) => s.status.isFinal);
  final collection = c.copyWith(
    stops: stops,
    status: finished ? CollectionStatus.done : CollectionStatus.inProgress,
    completedAt: finished ? now : null,
  );
  return StopUpdate(
    collection: collection,
    stop: stop,
    requestChange: action == StopAction.collect
        ? StatusChange(
            status: ReturnStatus.collected,
            by: driver.name,
            at: now,
            note: '${stop.parcels} colis collectés · ${c.vehiclePlate}')
        : null,
  );
}

/// Planning du chauffeur : collectes à venir (planifiées ou en cours, dans
/// l'ordre chronologique ; une collecte en retard non terminée reste à
/// faire), puis celles terminées ou annulées des 7 derniers jours, la plus
/// récente d'abord.
({List<Collection> upcoming, List<Collection> recent}) driverPlanning(
    Iterable<Collection> collections, String driverId,
    {required DateTime now, int recentDays = 7}) {
  final limit = DateTime(now.year, now.month, now.day - recentDays);
  final mine = collections.where((c) => c.driverId == driverId);
  final upcoming = mine
      .where((c) =>
          c.status == CollectionStatus.accepted ||
          c.status == CollectionStatus.inProgress)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  final recent = mine
      .where((c) =>
          (c.status == CollectionStatus.done ||
              c.status == CollectionStatus.cancelled) &&
          !c.date.isBefore(limit))
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
  return (upcoming: upcoming, recent: recent);
}
