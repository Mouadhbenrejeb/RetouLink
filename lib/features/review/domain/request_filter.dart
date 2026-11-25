import '../../returns/domain/return_request.dart';

/// Filtre par statut de la liste du fournisseur (US11).
enum StatusFilter {
  toReview('À examiner', {ReturnStatus.pending}),
  approved('Validées', {ReturnStatus.approved}),
  correction('À corriger', {ReturnStatus.correction}),
  planned('Planifiées', {ReturnStatus.planned}),
  collected('Collectées', {ReturnStatus.collected}),
  rejected('Refusées', {ReturnStatus.rejected}),
  all('Toutes', null);

  const StatusFilter(this.label, this.statuses);
  final String label;

  /// `null` : tous les statuts.
  final Set<ReturnStatus>? statuses;

  bool accepts(ReturnStatus s) => statuses?.contains(s) ?? true;
}

/// Magasin proposé dans le filtre : identifiant et nom affiché.
typedef StoreOption = ({String id, String name});

/// Filtres combinables du fournisseur : statut ET magasin (US11).
class RequestFilter {
  const RequestFilter({this.status = StatusFilter.toReview, this.storeId});

  final StatusFilter status;

  /// `null` : tous les magasins.
  final String? storeId;

  RequestFilter withStatus(StatusFilter s) => RequestFilter(status: s, storeId: storeId);

  RequestFilter withStore(String? id) => RequestFilter(status: status, storeId: id);

  bool _store(ReturnRequest r) => storeId == null || r.storeId == storeId;

  bool accepts(ReturnRequest r) => status.accepts(r.status) && _store(r);

  /// Demandes qui satisfont les deux critères, dans l'ordre reçu.
  List<ReturnRequest> apply(Iterable<ReturnRequest> requests) =>
      requests.where(accepts).toList();

  /// Nombre de demandes du statut [s] pour le magasin choisi.
  int countFor(StatusFilter s, Iterable<ReturnRequest> requests) =>
      requests.where((r) => s.accepts(r.status) && _store(r)).length;
}

/// Magasins présents dans les demandes, triés par nom (sans doublon).
List<StoreOption> storeOptions(Iterable<ReturnRequest> requests) {
  final byId = <String, String>{};
  for (final r in requests) {
    byId.putIfAbsent(r.storeId, () => r.storeName);
  }
  return [for (final e in byId.entries) (id: e.key, name: e.value)]
    ..sort((a, b) => a.name.compareTo(b.name));
}

/// « Aucune demande », « 1 demande », « 5 demandes ».
String resultCountLabel(int n) => switch (n) {
      0 => 'Aucune demande',
      1 => '1 demande',
      _ => '$n demandes',
    };
