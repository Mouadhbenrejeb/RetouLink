import '../../planning/domain/collection.dart';
import '../../returns/domain/return_request.dart';

/// Période analysée par le tableau de bord (US22), selon la date de
/// création des demandes.
enum StatsPeriod {
  days30('30 jours', 30),
  days90('90 jours', 90),
  all('Tout', null);

  const StatsPeriod(this.label, this.days);
  final String label;

  /// Nombre de jours couverts, `null` pour tout l'historique.
  final int? days;

  /// Début de la période (minuit), `null` pour « Tout ».
  DateTime? startFrom(DateTime now) =>
      days == null ? null : DateTime(now.year, now.month, now.day - days!);

  bool includes(DateTime date, DateTime now) {
    final start = startFrom(now);
    return start == null || !date.isBefore(start);
  }
}

/// Statuts qui comptent comme une demande validée.
const validatedStatuses = {
  ReturnStatus.approved,
  ReturnStatus.planned,
  ReturnStatus.collected,
};

/// Statuts d'une demande examinée par le fournisseur.
const decidedStatuses = {
  ...validatedStatuses,
  ReturnStatus.rejected,
  ReturnStatus.correction,
};

/// Une ligne d'un graphique en barres : libellé, valeur, part du total.
class StatBar<K> {
  const StatBar(this.key, this.label, this.value, this.total);
  final K key;
  final String label;
  final int value;
  final int total;

  /// Part du total, entre 0 et 1.
  double get share => total == 0 ? 0 : value / total;

  /// Pourcentage arrondi, « 42 % ».
  String get percent => formatPercent(share);
}

/// Volume d'un magasin sur la période.
class StoreVolume {
  const StoreVolume(
      {required this.storeId,
      required this.storeName,
      required this.requests,
      required this.parcels});
  final String storeId;
  final String storeName;
  final int requests;
  final int parcels;
}

/// Indicateurs des collectes de la période.
class CollectionStats {
  const CollectionStats({
    required this.count,
    required this.averageFillRate,
    required this.parcelsCollected,
    required this.problemStops,
  });

  final int count;

  /// Taux de remplissage moyen (colis / capacité du véhicule), `null`
  /// sans collecte.
  final double? averageFillRate;

  /// Colis des arrêts « Collecté ».
  final int parcelsCollected;

  /// Arrêts signalés « Problème » par le chauffeur.
  final int problemStops;
}

/// Tableau de bord des retours (US22), calculé à partir des demandes et
/// des collectes : identique en mode démo et Firebase.
class ReturnStats {
  const ReturnStats({
    required this.period,
    required this.requests,
    required this.parcels,
    required this.validationRate,
    required this.averageDecisionDelay,
    required this.byStatus,
    required this.byReason,
    required this.byStore,
    required this.collections,
  });

  final StatsPeriod period;

  /// Demandes reçues sur la période.
  final int requests;

  /// Colis retournés : colis des demandes non refusées.
  final int parcels;

  /// Demandes validées (validées, planifiées, collectées) sur les demandes
  /// examinées ; `null` si aucune n'a été examinée.
  final double? validationRate;

  /// Délai moyen entre la création et la première décision du fournisseur ;
  /// `null` si aucune décision.
  final Duration? averageDecisionDelay;

  /// Demandes par statut (tous les statuts, dans l'ordre du cycle de vie).
  final List<StatBar<ReturnStatus>> byStatus;

  /// Unités retournées par motif (tous les motifs).
  final List<StatBar<ReturnReason>> byReason;

  /// Magasins, du plus grand nombre de demandes au plus petit.
  final List<StoreVolume> byStore;

  final CollectionStats collections;

  bool get isEmpty => requests == 0 && collections.count == 0;

  int get totalUnits => byReason.isEmpty ? 0 : byReason.first.total;
}

/// Ordre d'affichage des statuts : le cycle de vie d'une demande.
const statusDisplayOrder = [
  ReturnStatus.pending,
  ReturnStatus.correction,
  ReturnStatus.approved,
  ReturnStatus.planned,
  ReturnStatus.collected,
  ReturnStatus.rejected,
];

/// Délai entre la création d'une demande et la première décision du
/// fournisseur (validée, refusée ou à corriger), `null` si pas encore
/// examinée.
Duration? decisionDelayOf(ReturnRequest r) {
  DateTime? submitted;
  for (final h in r.history) {
    if (h.status == ReturnStatus.pending) {
      submitted ??= h.at;
    } else if (decidedStatuses.contains(h.status)) {
      final from = submitted ?? r.createdAt;
      final delay = h.at.difference(from);
      return delay.isNegative ? Duration.zero : delay;
    }
  }
  return null;
}

/// Calcule le tableau de bord sur [period] à la date [now].
ReturnStats computeReturnStats(
  Iterable<ReturnRequest> allRequests,
  Iterable<Collection> allCollections, {
  required StatsPeriod period,
  required DateTime now,
}) {
  final requests =
      allRequests.where((r) => period.includes(r.createdAt, now)).toList();

  final statusCounts = {for (final s in ReturnStatus.values) s: 0};
  final reasonUnits = {for (final m in ReturnReason.values) m: 0};
  final stores = <String, StoreVolume>{};
  var parcels = 0;
  var decided = 0;
  var validated = 0;
  var delayTotal = Duration.zero;
  var delayCount = 0;

  for (final r in requests) {
    statusCounts[r.status] = statusCounts[r.status]! + 1;
    if (r.status != ReturnStatus.rejected) parcels += r.parcels;
    if (decidedStatuses.contains(r.status)) decided++;
    if (validatedStatuses.contains(r.status)) validated++;
    for (final i in r.items) {
      reasonUnits[i.reason] = reasonUnits[i.reason]! + i.quantity;
    }
    final s = stores[r.storeId];
    stores[r.storeId] = StoreVolume(
      storeId: r.storeId,
      storeName: r.storeName,
      requests: (s?.requests ?? 0) + 1,
      parcels: (s?.parcels ?? 0) + r.parcels,
    );
    final delay = decisionDelayOf(r);
    if (delay != null) {
      delayTotal += delay;
      delayCount++;
    }
  }

  final units = reasonUnits.values.fold(0, (a, b) => a + b);
  final byStore = stores.values.toList()
    ..sort((a, b) {
      final byCount = b.requests.compareTo(a.requests);
      if (byCount != 0) return byCount;
      final byParcels = b.parcels.compareTo(a.parcels);
      return byParcels != 0 ? byParcels : a.storeName.compareTo(b.storeName);
    });

  return ReturnStats(
    period: period,
    requests: requests.length,
    parcels: parcels,
    validationRate: decided == 0 ? null : validated / decided,
    averageDecisionDelay: delayCount == 0
        ? null
        : Duration(microseconds: delayTotal.inMicroseconds ~/ delayCount),
    byStatus: [
      for (final s in statusDisplayOrder)
        StatBar(s, s.label, statusCounts[s]!, requests.length),
    ],
    byReason: [
      for (final m in ReturnReason.values) StatBar(m, m.label, reasonUnits[m]!, units),
    ],
    byStore: byStore,
    collections: computeCollectionStats(allCollections, period: period, now: now),
  );
}

/// Indicateurs des collectes (hors annulées) dont le jour est dans la
/// période.
CollectionStats computeCollectionStats(Iterable<Collection> all,
    {required StatsPeriod period, required DateTime now}) {
  final list = all
      .where((c) =>
          c.status != CollectionStatus.cancelled && period.includes(c.date, now))
      .toList();
  final withCapacity = list.where((c) => c.vehicleCapacity > 0).toList();
  var collected = 0;
  var problems = 0;
  for (final c in list) {
    for (final s in c.stops) {
      if (s.status == StopStatus.collected) collected += s.parcels;
      if (s.status == StopStatus.problem) problems++;
    }
  }
  return CollectionStats(
    count: list.length,
    averageFillRate: withCapacity.isEmpty
        ? null
        : withCapacity.fold<double>(0, (a, c) => a + c.fillRate) / withCapacity.length,
    parcelsCollected: collected,
    problemStops: problems,
  );
}

/// « 42 % » (arrondi à l'unité).
String formatPercent(double share) => '${(share * 100).round()} %';

/// Délai lisible : « 45 min », « 6 h », « 1,5 j ».
String formatDelay(Duration d) {
  if (d.inMinutes < 60) return '${d.inMinutes} min';
  if (d.inHours < 24) return '${(d.inMinutes / 60).round()} h';
  final days = d.inMinutes / (60 * 24);
  final text = days.toStringAsFixed(1).replaceAll('.', ',');
  return '${text.endsWith(',0') ? text.substring(0, text.length - 2) : text} j';
}
