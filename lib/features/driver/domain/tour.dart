import '../../planning/domain/collection.dart';

/// Collectes à afficher dans « Ma tournée » (US16) : celles du chauffeur,
/// planifiées ou en cours, aujourd'hui d'abord, puis les prochaines dans
/// l'ordre chronologique, puis celles en retard (la plus récente d'abord).
List<Collection> driverTour(Iterable<Collection> collections, String driverId,
    {required DateTime now}) {
  final today = DateTime(now.year, now.month, now.day);
  int rank(Collection c) {
    final d = DateTime(c.date.year, c.date.month, c.date.day);
    if (d == today) return 0;
    return d.isAfter(today) ? 1 : 2;
  }

  final list = collections
      .where((c) =>
          c.driverId == driverId &&
          (c.status == CollectionStatus.accepted ||
              c.status == CollectionStatus.inProgress))
      .toList();
  list.sort((a, b) {
    final ra = rank(a), rb = rank(b);
    if (ra != rb) return ra - rb;
    return ra == 2 ? b.date.compareTo(a.date) : a.date.compareTo(b.date);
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
