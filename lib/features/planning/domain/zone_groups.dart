import '../../admin/domain/user_admin.dart';
import '../../returns/domain/return_request.dart';

/// Libellé des demandes dont le magasin n'a pas encore de zone.
const unknownZone = 'Zone non renseignée';

/// Demandes validées d'une même zone géographique, à planifier ensemble (US12).
class ZoneGroup {
  const ZoneGroup({required this.zone, required this.requests});

  final String zone;

  /// Demandes validées non planifiées, la plus ancienne d'abord.
  final List<ReturnRequest> requests;

  int get totalParcels => requests.fold(0, (sum, r) => sum + r.parcels);

  int get storeCount => requests.map((r) => r.storeId).toSet().length;
}

/// Regroupe par zone les demandes « Validée » (donc pas encore planifiées).
/// Les groupes les plus chargés (en colis) viennent en premier.
List<ZoneGroup> groupByZone(
    Iterable<ReturnRequest> requests, Map<String, Store> storesById) {
  final byZone = <String, List<ReturnRequest>>{};
  for (final r in requests) {
    if (!r.status.canBePlanned) continue;
    final zone = storesById[r.storeId]?.zone.trim() ?? '';
    byZone.putIfAbsent(zone.isEmpty ? unknownZone : zone, () => []).add(r);
  }
  final groups = [
    for (final MapEntry(key: zone, value: list) in byZone.entries)
      ZoneGroup(
          zone: zone,
          requests: list..sort((a, b) => a.createdAt.compareTo(b.createdAt))),
  ];
  groups.sort((a, b) {
    final byParcels = b.totalParcels.compareTo(a.totalParcels);
    return byParcels != 0 ? byParcels : a.zone.compareTo(b.zone);
  });
  return groups;
}
