/// Statuts d'une demande de retour (cahier des charges §4).
enum ReturnStatus {
  pending('En attente'),
  approved('Validée'),
  rejected('Refusée'),
  correction('À corriger'),
  planned('Planifiée'),
  collected('Collectée');

  const ReturnStatus(this.label);
  final String label;

  /// Seule une demande en attente peut être examinée par le fournisseur.
  bool get canBeReviewed => this == ReturnStatus.pending;

  /// Seule une demande « À corriger » peut être modifiée par le magasin (US07).
  bool get canBeEdited => this == ReturnStatus.correction;

  /// Seule une demande validée (et pas encore planifiée) peut être planifiée.
  bool get canBePlanned => this == ReturnStatus.approved;

  /// Seule une demande planifiée peut être collectée par le chauffeur (US17).
  bool get canBeCollected => this == ReturnStatus.planned;

  static ReturnStatus fromName(String? name) => ReturnStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => throw FormatException('Statut inconnu : $name'),
      );
}

/// Motifs de retour proposés au magasin.
enum ReturnReason {
  shortDate('Date courte'),
  damaged('Produit endommagé'),
  deliveryError('Erreur de livraison'),
  unsold('Invendu');

  const ReturnReason(this.label);
  final String label;

  static ReturnReason fromName(String? name) => ReturnReason.values.firstWhere(
        (r) => r.name == name,
        orElse: () => throw FormatException('Motif inconnu : $name'),
      );
}

class ReturnItem {
  const ReturnItem({
    required this.productName,
    this.productRef = '',
    required this.quantity,
    required this.reason,
  });

  final String productName;
  final String productRef;
  final int quantity;
  final ReturnReason reason;

  Map<String, dynamic> toMap() => {
        'productName': productName,
        'productRef': productRef,
        'quantity': quantity,
        'reason': reason.name,
      };

  factory ReturnItem.fromMap(Map<String, dynamic> map) => ReturnItem(
        productName: map['productName'] as String? ?? '',
        productRef: map['productRef'] as String? ?? '',
        quantity: (map['quantity'] as num?)?.toInt() ?? 0,
        reason: ReturnReason.fromName(map['reason'] as String?),
      );
}

/// Une entrée de l'historique d'une demande.
class StatusChange {
  const StatusChange({
    required this.status,
    required this.by,
    required this.at,
    this.note,
  });

  final ReturnStatus status;

  /// Nom de la personne qui a fait le changement.
  final String by;
  final DateTime at;
  final String? note;
}

class ReturnRequest {
  const ReturnRequest({
    required this.id,
    required this.ref,
    required this.storeId,
    required this.storeName,
    required this.createdBy,
    required this.createdAt,
    required this.status,
    required this.items,
    required this.parcels,
    this.comment,
    this.supplierNote,
    this.history = const [],
    this.collectionId,
  });

  final String id;

  /// Référence lisible, ex. `RET-0148`.
  final String ref;
  final String storeId;
  final String storeName;

  /// uid de l'auteur.
  final String createdBy;
  final DateTime createdAt;
  final ReturnStatus status;
  final List<ReturnItem> items;

  /// Nombre de colis estimé (donnée utile à la planification IA).
  final int parcels;
  final String? comment;
  final String? supplierNote;
  final List<StatusChange> history;

  /// Collecte dans laquelle la demande est planifiée (US15).
  final String? collectionId;

  int get totalUnits => items.fold(0, (sum, i) => sum + i.quantity);

  /// Applique un changement de statut (historique + remarque fournisseur).
  ReturnRequest applying(StatusChange change) => ReturnRequest(
        id: id,
        ref: ref,
        storeId: storeId,
        storeName: storeName,
        createdBy: createdBy,
        createdAt: createdAt,
        status: change.status,
        items: items,
        parcels: parcels,
        comment: comment,
        supplierNote: change.note ?? supplierNote,
        history: [...history, change],
        collectionId: collectionId,
      );

  /// Demande ajoutée à une collecte acceptée : « Planifiée » (US15).
  /// La remarque du fournisseur n'est pas remplacée.
  ReturnRequest planned(StatusChange change, String collectionId) => ReturnRequest(
        id: id,
        ref: ref,
        storeId: storeId,
        storeName: storeName,
        createdBy: createdBy,
        createdAt: createdAt,
        status: change.status,
        items: items,
        parcels: parcels,
        comment: comment,
        supplierNote: supplierNote,
        history: [...history, change],
        collectionId: collectionId,
      );

  /// Colis collectés par le chauffeur : « Collectée » (US17).
  /// La remarque du fournisseur n'est pas remplacée.
  ReturnRequest collected(StatusChange change) => planned(change, collectionId ?? '');

  /// Contenu corrigé par le magasin et renvoyé au fournisseur (US07).
  ReturnRequest resubmitting({
    required List<ReturnItem> items,
    required int parcels,
    String? comment,
    required StatusChange change,
  }) =>
      ReturnRequest(
        id: id,
        ref: ref,
        storeId: storeId,
        storeName: storeName,
        createdBy: createdBy,
        createdAt: createdAt,
        status: change.status,
        items: items,
        parcels: parcels,
        comment: comment,
        supplierNote: supplierNote,
        history: [...history, change],
        collectionId: collectionId,
      );
}

/// Formate une référence : 148 → `RET-0148`.
String formatReturnRef(int number) =>
    'RET-${number.toString().padLeft(4, '0')}';

/// Tri du magasin : la plus récente d'abord.
List<ReturnRequest> sortNewestFirst(Iterable<ReturnRequest> requests) =>
    requests.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

/// Tri du fournisseur : demandes en attente d'abord, puis la plus récente.
List<ReturnRequest> sortForReview(Iterable<ReturnRequest> requests) =>
    requests.toList()
      ..sort((a, b) {
        final pa = a.status == ReturnStatus.pending ? 0 : 1;
        final pb = b.status == ReturnStatus.pending ? 0 : 1;
        if (pa != pb) return pa - pb;
        return b.createdAt.compareTo(a.createdAt);
      });
