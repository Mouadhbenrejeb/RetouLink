import 'return_request.dart';

/// Étapes du suivi d'une demande côté magasin.
enum TrackingStep {
  created('Créée'),
  reviewed('Examinée'),
  planned('Planifiée'),
  collected('Collectée');

  const TrackingStep(this.label);
  final String label;
}

/// Statuts d'une demande encore en cours de traitement.
const inProgressStatuses = {
  ReturnStatus.pending,
  ReturnStatus.correction,
  ReturnStatus.approved,
  ReturnStatus.planned,
};

/// Étape atteinte par une demande : en attente → « Créée », examinée
/// (validée, à corriger ou refusée) → « Examinée », etc.
TrackingStep trackingStepOf(ReturnStatus s) => switch (s) {
      ReturnStatus.pending => TrackingStep.created,
      ReturnStatus.approved ||
      ReturnStatus.correction ||
      ReturnStatus.rejected =>
        TrackingStep.reviewed,
      ReturnStatus.planned => TrackingStep.planned,
      ReturnStatus.collected => TrackingStep.collected,
    };

/// Date du dernier changement de statut (ou de création).
DateTime lastUpdateOf(ReturnRequest r) =>
    r.history.isEmpty ? r.createdAt : r.history.last.at;

/// Demandes en cours, la plus récemment mise à jour d'abord.
List<ReturnRequest> inProgressRequests(Iterable<ReturnRequest> requests) => requests
    .where((r) => inProgressStatuses.contains(r.status))
    .toList()
  ..sort((a, b) => lastUpdateOf(b).compareTo(lastUpdateOf(a)));

/// Demandes collectées depuis moins de [days] jours, la plus récente d'abord.
List<ReturnRequest> recentlyCollected(Iterable<ReturnRequest> requests,
    {required DateTime now, int days = 14}) {
  final limit = DateTime(now.year, now.month, now.day - days);
  return requests
      .where((r) =>
          r.status == ReturnStatus.collected && !lastUpdateOf(r).isBefore(limit))
      .toList()
    ..sort((a, b) => lastUpdateOf(b).compareTo(lastUpdateOf(a)));
}

/// Informations de collecte d'une demande planifiée (« Collecte du … ·
/// chauffeur · véhicule »), tirées de l'historique.
String? plannedCollectionInfo(ReturnRequest r) {
  for (final h in r.history.reversed) {
    if (h.status == ReturnStatus.planned) return h.note;
  }
  return null;
}
