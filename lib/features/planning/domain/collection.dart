import '../../auth/domain/app_user.dart';
import '../../driver/domain/tour.dart';
import '../../returns/domain/return_request.dart';
import 'ai_planning.dart';
import 'planning.dart';
import 'resources.dart';

/// Statuts d'une collecte (conception UML, §2).
enum CollectionStatus {
  proposed('Proposée'),
  accepted('Planifiée'),
  inProgress('En cours'),
  done('Terminée'),
  cancelled('Annulée');

  const CollectionStatus(this.label);
  final String label;

  static CollectionStatus fromName(String? name) => CollectionStatus.values
      .firstWhere((s) => s.name == name, orElse: () => CollectionStatus.accepted);
}

/// État d'un arrêt de la tournée (US16, US17).
enum StopStatus {
  toDo('À faire'),
  arrived('Arrivé'),
  collected('Collecté'),
  problem('Problème');

  const StopStatus(this.label);
  final String label;

  /// Arrêt terminé : plus aucune action possible.
  bool get isFinal => this == StopStatus.collected || this == StopStatus.problem;

  static StopStatus fromName(String? name) => StopStatus.values
      .firstWhere((s) => s.name == name, orElse: () => StopStatus.toDo);
}

/// Réponse du chauffeur à une mission attribuée : il l'accepte avant de
/// partir, ou la refuse (avec un motif) et la logistique la réattribue.
enum DriverResponse {
  pending('À confirmer'),
  accepted('Acceptée'),
  refused('Refusée');

  const DriverResponse(this.label);
  final String label;

  /// Les collectes créées avant cette fonction n'ont pas de réponse : elles
  /// sont considérées comme acceptées.
  static DriverResponse fromName(String? name) => DriverResponse.values
      .firstWhere((s) => s.name == name, orElse: () => DriverResponse.accepted);
}

DateTime? _parseDate(Object? v) => v is String ? DateTime.tryParse(v) : null;

/// Arrêt d'une collecte, dans l'ordre de passage.
class CollectionStop {
  const CollectionStop({
    required this.order,
    required this.requestId,
    required this.ref,
    required this.storeId,
    required this.storeName,
    required this.lat,
    required this.lng,
    required this.parcels,
    required this.plannedTime,
    this.requestedBy,
    this.status = StopStatus.toDo,
    this.arrivedAt,
    this.doneAt,
    this.comment,
  });

  /// uid du compte magasin auteur de la demande (destinataire des
  /// notifications de collecte, US18).
  final String? requestedBy;

  final StopStatus status;

  /// Heure de « Je suis arrivé ».
  final DateTime? arrivedAt;

  /// Heure de « Collecté » ou « Problème ».
  final DateTime? doneAt;

  /// Commentaire du chauffeur (obligatoire en cas de problème).
  final String? comment;

  CollectionStop copyWith({
    StopStatus? status,
    DateTime? arrivedAt,
    DateTime? doneAt,
    String? comment,
  }) =>
      CollectionStop(
        order: order,
        requestId: requestId,
        ref: ref,
        storeId: storeId,
        storeName: storeName,
        lat: lat,
        lng: lng,
        parcels: parcels,
        plannedTime: plannedTime,
        requestedBy: requestedBy,
        status: status ?? this.status,
        arrivedAt: arrivedAt ?? this.arrivedAt,
        doneAt: doneAt ?? this.doneAt,
        comment: comment ?? this.comment,
      );

  final int order;
  final String requestId;
  final String ref;
  final String storeId;
  final String storeName;
  final double lat;
  final double lng;
  final int parcels;

  /// Heure d'arrivée prévue, « 08:30 ».
  final String plannedTime;

  PlanningStop toPlanningStop() => PlanningStop(
      requestId: requestId,
      ref: ref,
      storeId: storeId,
      storeName: storeName,
      lat: lat,
      lng: lng,
      parcels: parcels);

  Map<String, dynamic> toMap() => {
        'order': order,
        'requestId': requestId,
        'ref': ref,
        'storeId': storeId,
        'storeName': storeName,
        'lat': lat,
        'lng': lng,
        'parcels': parcels,
        'plannedTime': plannedTime,
        'requestedBy': requestedBy,
        'status': status.name,
        'arrivedAt': arrivedAt?.toIso8601String(),
        'doneAt': doneAt?.toIso8601String(),
        'comment': comment,
      };

  factory CollectionStop.fromMap(Map<String, dynamic> m) => CollectionStop(
        order: (m['order'] as num?)?.toInt() ?? 0,
        requestId: m['requestId'] as String? ?? '',
        ref: m['ref'] as String? ?? '',
        storeId: m['storeId'] as String? ?? '',
        storeName: m['storeName'] as String? ?? '',
        lat: (m['lat'] as num?)?.toDouble() ?? 0,
        lng: (m['lng'] as num?)?.toDouble() ?? 0,
        parcels: (m['parcels'] as num?)?.toInt() ?? 0,
        plannedTime: m['plannedTime'] as String? ?? '',
        requestedBy: m['requestedBy'] as String?,
        status: StopStatus.fromName(m['status'] as String?),
        arrivedAt: _parseDate(m['arrivedAt']),
        doneAt: _parseDate(m['doneAt']),
        comment: m['comment'] as String?,
      );
}

/// Collecte acceptée par la logistique (`collections/{id}`, US15).
class Collection {
  const Collection({
    required this.id,
    required this.zone,
    required this.date,
    required this.driverId,
    required this.driverName,
    required this.vehicleId,
    required this.vehiclePlate,
    required this.vehicleCapacity,
    required this.status,
    required this.stops,
    required this.distanceKm,
    required this.durationMin,
    required this.source,
    required this.depot,
    this.rationale = '',
    required this.createdBy,
    required this.createdAt,
    this.createdByUid,
    this.completedAt,
    this.driverResponse = DriverResponse.accepted,
    this.driverRespondedAt,
    this.refuseReason,
  });

  final String id;
  final String zone;

  /// Réponse du chauffeur (mission à confirmer, acceptée ou refusée).
  final DriverResponse driverResponse;
  final DateTime? driverRespondedAt;

  /// Motif donné par le chauffeur s'il refuse.
  final String? refuseReason;

  /// Mission attribuée que le chauffeur doit encore accepter ou refuser.
  bool get awaitsDriver =>
      status == CollectionStatus.accepted && driverResponse == DriverResponse.pending;

  /// Jour de la collecte (sans l'heure).
  final DateTime date;
  final String driverId;
  final String driverName;
  final String vehicleId;
  final String vehiclePlate;
  final int vehicleCapacity;
  final CollectionStatus status;
  final List<CollectionStop> stops;
  final double distanceKm;
  final int durationMin;
  final PlanningSource source;
  final Depot depot;
  final String rationale;

  /// Nom de la personne qui a accepté la proposition.
  final String createdBy;
  final DateTime createdAt;

  /// uid du responsable logistique (destinataire des notifications, US18).
  final String? createdByUid;

  /// Fin de la tournée : tous les arrêts collectés ou en problème (US17).
  final DateTime? completedAt;

  Collection copyWith({
    List<CollectionStop>? stops,
    CollectionStatus? status,
    DateTime? completedAt,
    DriverResponse? driverResponse,
    DateTime? driverRespondedAt,
    String? refuseReason,
    String? driverId,
    String? driverName,
    bool clearResponse = false,
  }) =>
      Collection(
        id: id,
        zone: zone,
        date: date,
        driverId: driverId ?? this.driverId,
        driverName: driverName ?? this.driverName,
        vehicleId: vehicleId,
        vehiclePlate: vehiclePlate,
        vehicleCapacity: vehicleCapacity,
        status: status ?? this.status,
        stops: stops ?? this.stops,
        distanceKm: distanceKm,
        durationMin: durationMin,
        source: source,
        depot: depot,
        rationale: rationale,
        createdBy: createdBy,
        createdAt: createdAt,
        createdByUid: createdByUid,
        completedAt: completedAt ?? this.completedAt,
        driverResponse: driverResponse ?? this.driverResponse,
        driverRespondedAt:
            clearResponse ? driverRespondedAt : driverRespondedAt ?? this.driverRespondedAt,
        refuseReason: clearResponse ? refuseReason : refuseReason ?? this.refuseReason,
      );

  int get totalParcels => stops.fold(0, (s, r) => s + r.parcels);

  double get fillRate => vehicleCapacity == 0 ? 0 : totalParcels / vehicleCapacity;

  /// Clé du jour, « 2026-11-27 » (requêtes Firestore et disponibilités).
  String get day => formatIsoDate(date);

  /// Collecte créée à partir d'une proposition acceptée. [authors] donne,
  /// pour chaque demande, l'uid du compte magasin qui l'a créée.
  factory Collection.fromProposal(PlanningProposal p,
          {required String id,
          required String by,
          required DateTime at,
          String? byUid,
          Map<String, String> authors = const {}}) =>
      Collection(
        id: id,
        zone: p.zone,
        date: p.date,
        driverId: p.driver.id,
        driverName: p.driver.name,
        vehicleId: p.vehicle.id,
        vehiclePlate: p.vehicle.plate,
        vehicleCapacity: p.vehicle.capacityParcels,
        status: CollectionStatus.accepted,
        stops: [
          for (final (i, s) in p.stops.indexed)
            CollectionStop(
              order: i + 1,
              requestId: s.requestId,
              ref: s.ref,
              storeId: s.storeId,
              storeName: s.storeName,
              lat: s.lat,
              lng: s.lng,
              parcels: s.parcels,
              plannedTime: formatClock(p.plannedMinutes[i]),
              requestedBy: authors[s.requestId],
            ),
        ],
        distanceKm: p.distanceKm,
        durationMin: p.durationMin,
        source: p.source,
        depot: p.depot,
        rationale: p.rationale,
        createdBy: by,
        createdAt: at,
        createdByUid: byUid,
        driverResponse: DriverResponse.pending,
      );

  /// Champs enregistrés (les dates sont converties par le dépôt).
  Map<String, dynamic> toMap() => {
        'zone': zone,
        'day': day,
        'driverId': driverId,
        'driverName': driverName,
        'vehicleId': vehicleId,
        'vehiclePlate': vehiclePlate,
        'vehicleCapacity': vehicleCapacity,
        'status': status.name,
        'stops': [for (final s in stops) s.toMap()],
        'requestIds': [for (final s in stops) s.requestId],
        'totalParcels': totalParcels,
        'distanceKm': double.parse(distanceKm.toStringAsFixed(2)),
        'durationMin': durationMin,
        'fillRate': double.parse(fillRate.toStringAsFixed(3)),
        'source': source.name,
        'rationale': rationale,
        'depot': depot.toMap(),
        'createdBy': createdBy,
        if (createdByUid != null) 'createdByUid': createdByUid,
        if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
        'driverResponse': driverResponse.name,
        if (driverRespondedAt != null)
          'driverRespondedAt': driverRespondedAt!.toIso8601String(),
        if (refuseReason != null) 'refuseReason': refuseReason,
      };

  factory Collection.fromMap(String id, Map<String, dynamic> m,
          {required DateTime createdAt}) =>
      Collection(
        id: id,
        zone: m['zone'] as String? ?? '',
        date: DateTime.tryParse(m['day'] as String? ?? '') ?? createdAt,
        driverId: m['driverId'] as String? ?? '',
        driverName: m['driverName'] as String? ?? '',
        vehicleId: m['vehicleId'] as String? ?? '',
        vehiclePlate: m['vehiclePlate'] as String? ?? '',
        vehicleCapacity: (m['vehicleCapacity'] as num?)?.toInt() ?? 0,
        status: CollectionStatus.fromName(m['status'] as String?),
        stops: [
          for (final s in (m['stops'] as List? ?? const []))
            CollectionStop.fromMap(Map<String, dynamic>.from(s as Map)),
        ]..sort((a, b) => a.order.compareTo(b.order)),
        distanceKm: (m['distanceKm'] as num?)?.toDouble() ?? 0,
        durationMin: (m['durationMin'] as num?)?.toInt() ?? 0,
        source: PlanningSource.fromName(m['source'] as String?),
        depot: m['depot'] is Map
            ? Depot.fromMap(Map<String, dynamic>.from(m['depot'] as Map))
            : defaultDepot,
        rationale: m['rationale'] as String? ?? '',
        createdBy: m['createdBy'] as String? ?? '',
        createdAt: createdAt,
        createdByUid: m['createdByUid'] as String?,
        completedAt: _parseDate(m['completedAt']),
        driverResponse: DriverResponse.fromName(m['driverResponse'] as String?),
        driverRespondedAt: _parseDate(m['driverRespondedAt']),
        refuseReason: m['refuseReason'] as String?,
      );
}

/// Entrée d'historique d'une demande ajoutée à une collecte : « Validée »
/// → « Planifiée » (US15). Lève [PlanningException] si la demande n'est
/// plus validée (déjà planifiée, annulée…).
StatusChange decidePlanning(ReturnRequest request, Collection collection,
    {required String by, DateTime? at}) {
  if (!request.status.canBePlanned) {
    throw PlanningException(
        'La demande ${request.ref} est « ${request.status.label} » : '
        'seules les demandes validées peuvent être planifiées.');
  }
  return StatusChange(
    status: ReturnStatus.planned,
    by: by,
    at: at ?? DateTime.now(),
    note: 'Collecte du ${frenchDate(collection.date)} · ${collection.driverName} · '
        '${collection.vehiclePlate}',
  );
}

/// Vérifie qu'une proposition peut être acceptée par [user].
void checkCanAccept(PlanningProposal p, AppUser user, {DateTime? now}) {
  if (user.role != UserRole.supplier) {
    throw const PlanningException('Seul le responsable logistique peut planifier.');
  }
  final errors = p.validate(now: now);
  if (errors.isNotEmpty) throw PlanningException(errors.join('\n'));
}

/// Jours de collecte déjà pris par des collectes acceptées.
({Map<DateTime, Set<String>> drivers, Map<DateTime, Set<String>> vehicles}) busyFrom(
    Iterable<Collection> collections) {
  final drivers = <DateTime, Set<String>>{};
  final vehicles = <DateTime, Set<String>>{};
  for (final c in collections) {
    if (c.status != CollectionStatus.accepted && c.status != CollectionStatus.inProgress) {
      continue;
    }
    final d = dayOf(c.date);
    // Mission refusée : le chauffeur est libre, le véhicule reste réservé
    // jusqu'à la réattribution.
    if (c.driverResponse != DriverResponse.refused) {
      drivers.putIfAbsent(d, () => {}).add(c.driverId);
    }
    vehicles.putIfAbsent(d, () => {}).add(c.vehicleId);
  }
  return (drivers: drivers, vehicles: vehicles);
}

const _days = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const _months = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

/// « jeudi 27 novembre 2026 »
String frenchDate(DateTime d) =>
    '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}';

/// Dépôt des collectes acceptées (US15).
abstract class CollectionsRepository {
  /// Collectes, de la plus proche à la plus lointaine.
  Stream<List<Collection>> watchCollections();

  Stream<Collection?> watchCollection(String id);

  /// Collectes attribuées au chauffeur [driverId] (US16), en temps réel.
  Stream<List<Collection>> watchDriverCollections(String driverId);

  /// Mise à jour d'un arrêt par le chauffeur (US17) : « Je suis arrivé »,
  /// « Collecté » (la demande passe « Collectée ») ou « Problème »
  /// (commentaire obligatoire). La collecte passe « Terminée » quand tous
  /// ses arrêts sont collectés ou en problème.
  Future<StopUpdate> updateStop(
      String collectionId, int order, StopAction action, AppUser driver,
      {String? comment});

  /// Réponse du chauffeur à sa mission : acceptée, ou refusée avec un
  /// motif. La logistique est prévenue dans les deux cas.
  Future<Collection> respondToMission(String collectionId, AppUser driver,
      {required bool accept, String? reason});

  /// Réattribue une mission refusée à un autre chauffeur (responsable
  /// logistique) : la mission repasse « À confirmer » pour lui.
  Future<Collection> reassignDriver(String collectionId, DriverProfile driver, AppUser by);

  /// Accepte la proposition : crée la collecte et passe ses demandes à
  /// « Planifiée » (avec une entrée d'historique), en une seule opération.
  Future<Collection> acceptProposal(PlanningProposal proposal, AppUser by);
}
