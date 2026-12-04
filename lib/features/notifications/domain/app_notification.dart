import '../../auth/domain/app_user.dart';
import '../../driver/domain/tour.dart';
import '../../planning/domain/collection.dart';
import '../../returns/domain/return_request.dart';

/// Notification d'un utilisateur (`notifications/{id}`, US18).
class AppNotification {
  const AppNotification({
    this.id = '',
    required this.userId,
    required this.title,
    required this.body,
    this.requestId,
    this.collectionId,
    required this.createdAt,
    this.read = false,
    required this.createdBy,
  });

  final String id;

  /// Destinataire : seul cet utilisateur lit la notification.
  final String userId;
  final String title;
  final String body;
  final String? requestId;
  final String? collectionId;
  final DateTime createdAt;
  final bool read;

  /// uid de l'auteur du changement de statut.
  final String createdBy;

  AppNotification copyWith({String? id, bool? read}) => AppNotification(
        id: id ?? this.id,
        userId: userId,
        title: title,
        body: body,
        requestId: requestId,
        collectionId: collectionId,
        createdAt: createdAt,
        read: read ?? this.read,
        createdBy: createdBy,
      );

  /// Champs enregistrés (la date est ajoutée par le dépôt).
  Map<String, dynamic> toMap() => {
        'userId': userId,
        'title': title,
        'body': body,
        if (requestId != null) 'requestId': requestId,
        if (collectionId != null) 'collectionId': collectionId,
        'read': read,
        'createdBy': createdBy,
      };

  factory AppNotification.fromMap(String id, Map<String, dynamic> m,
          {required DateTime createdAt}) =>
      AppNotification(
        id: id,
        userId: m['userId'] as String? ?? '',
        title: m['title'] as String? ?? '',
        body: m['body'] as String? ?? '',
        requestId: m['requestId'] as String?,
        collectionId: m['collectionId'] as String?,
        createdAt: createdAt,
        read: m['read'] as bool? ?? false,
        createdBy: m['createdBy'] as String? ?? '',
      );
}

/// Centre de notifications (US18), en temps réel.
abstract class NotificationsRepository {
  /// Notifications de [userId], la plus récente d'abord.
  Stream<List<AppNotification>> watchForUser(String userId);

  Future<void> markRead(String notificationId);

  Future<void> markAllRead(String userId);

  /// Enregistre les notifications (une par destinataire). Une Cloud
  /// Function envoie ensuite le push FCM correspondant.
  Future<void> send(List<AppNotification> notifications);
}

/// Nombre de notifications non lues (pastille de la cloche).
int unreadCount(Iterable<AppNotification> list) => list.where((n) => !n.read).length;

/// Plus récente d'abord.
List<AppNotification> sortNewestNotifications(Iterable<AppNotification> list) =>
    list.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

/// Libellé du badge : « 9+ » au-delà de 9.
String unreadBadgeLabel(int n) => n > 9 ? '9+' : '$n';

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Ne garde que les notifications destinées à quelqu'un d'autre que
/// l'auteur, sans destinataire vide ni doublon.
List<AppNotification> _clean(Iterable<AppNotification> list) {
  final seen = <String>{};
  return [
    for (final n in list)
      if (n.userId.isNotEmpty && n.userId != n.createdBy && seen.add('${n.userId}|${n.title}'))
        n,
  ];
}

/// Décision du fournisseur → magasin auteur de la demande (US10, US18).
List<AppNotification> notificationsForReview(
    ReturnRequest request, StatusChange change, AppUser by) {
  final body = switch (change.status) {
    ReturnStatus.approved => 'Votre demande a été validée par ${by.name}.',
    ReturnStatus.correction => 'Correction demandée : ${change.note ?? ''}',
    ReturnStatus.rejected => 'Demande refusée : ${change.note ?? ''}',
    _ => 'Nouveau statut : ${change.status.label}.',
  };
  return _clean([
    AppNotification(
      userId: request.createdBy,
      title: '${request.ref} : ${change.status.label}',
      body: body,
      requestId: request.id,
      createdAt: change.at,
      createdBy: by.id,
    ),
  ]);
}

/// Proposition acceptée → chauffeur attribué et magasins concernés (US15, US18).
List<AppNotification> notificationsForCollectionAccepted(Collection c, AppUser by,
    {DateTime? at}) {
  final now = at ?? DateTime.now();
  return _clean([
    AppNotification(
      userId: c.driverId,
      title: 'Nouvelle mission à confirmer',
      body: '${frenchDate(c.date)} · ${c.stops.length} arrêt${c.stops.length > 1 ? 's' : ''}'
          ' · ${c.totalParcels} colis · ${c.vehiclePlate}',
      collectionId: c.id,
      createdAt: now,
      createdBy: by.id,
    ),
    for (final s in c.stops)
      AppNotification(
        userId: s.requestedBy ?? '',
        title: '${s.ref} : ${ReturnStatus.planned.label}',
        body: 'Collecte prévue le ${frenchDate(c.date)} vers ${s.plannedTime}.',
        requestId: s.requestId,
        collectionId: c.id,
        createdAt: now,
        createdBy: by.id,
      ),
  ]);
}

/// Mission réattribuée → nouveau chauffeur.
List<AppNotification> notificationsForReassign(Collection c, AppUser by, {DateTime? at}) =>
    _clean([
      AppNotification(
        userId: c.driverId,
        title: 'Nouvelle mission à confirmer',
        body: '${frenchDate(c.date)} · ${c.zone} · ${c.stops.length} arrêt'
            '${c.stops.length > 1 ? 's' : ''} · ${c.totalParcels} colis',
        collectionId: c.id,
        createdAt: at ?? DateTime.now(),
        createdBy: by.id,
      ),
    ]);

/// Mission acceptée ou refusée par le chauffeur → logistique.
List<AppNotification> notificationsForDriverResponse(Collection c, AppUser driver,
    {DateTime? at}) {
  final accepted = c.driverResponse == DriverResponse.accepted;
  return _clean([
    AppNotification(
      userId: c.createdByUid ?? '',
      title: accepted
          ? '${driver.name} a accepté la mission'
          : '${driver.name} a refusé la mission',
      body: accepted
          ? '${c.zone} · ${frenchDate(c.date)} · ${c.stops.length} arrêt'
              '${c.stops.length > 1 ? 's' : ''}.'
          : '${c.zone} · ${frenchDate(c.date)} — « ${c.refuseReason ?? ''} ». '
              'Pense à la réattribuer.',
      collectionId: c.id,
      createdAt: at ?? c.driverRespondedAt ?? DateTime.now(),
      createdBy: driver.id,
    ),
  ]);
}

/// Arrêt collecté ou en problème → magasin et logistique ; tournée
/// terminée → logistique (US17, US18). « Je suis arrivé » ne notifie pas.
List<AppNotification> notificationsForStopUpdate(StopUpdate u, AppUser driver) {
  final s = u.stop;
  final c = u.collection;
  final at = s.doneAt ?? DateTime.now();
  if (s.status != StopStatus.collected && s.status != StopStatus.problem) return const [];
  final p = progressOf(c);
  final collected = s.status == StopStatus.collected;
  final supplier = c.createdByUid ?? '';
  AppNotification n(String userId, String title, String body) => AppNotification(
        userId: userId,
        title: title,
        body: body,
        requestId: s.requestId,
        collectionId: c.id,
        createdAt: at,
        createdBy: driver.id,
      );
  return _clean([
    if (collected) ...[
      n(s.requestedBy ?? '', '${s.ref} : ${ReturnStatus.collected.label}',
          '${s.parcels} colis collectés par ${driver.name} à ${_hm(at)}.'),
      n(supplier, '${s.storeName} : colis collectés',
          '${s.ref} · ${s.parcels} colis · tournée ${p.done}/${p.total}.'),
    ] else ...[
      n(s.requestedBy ?? '', '${s.ref} : problème à la collecte',
          '${driver.name} : ${s.comment ?? ''}'),
      n(supplier, '${s.storeName} : problème signalé',
          '${s.ref} · ${s.comment ?? ''} · tournée ${p.done}/${p.total}.'),
    ],
    if (u.completed)
      AppNotification(
        userId: supplier,
        title: 'Tournée terminée',
        body: '${c.driverName} · ${p.total - p.problems}/${p.total} arrêts collectés'
            '${p.problems > 0 ? ' · ${p.problems} problème${p.problems > 1 ? 's' : ''}' : ''}.',
        collectionId: c.id,
        createdAt: at,
        createdBy: driver.id,
      ),
  ]);
}
