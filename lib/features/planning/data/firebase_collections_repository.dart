import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../auth/domain/app_user.dart';
import '../../notifications/domain/app_notification.dart';
import '../../driver/domain/tour.dart';
import '../../returns/domain/return_request.dart';
import '../domain/collection.dart';
import '../domain/planning.dart';
import '../domain/resources.dart';

/// Collectes dans Cloud Firestore (`collections`).
class FirebaseCollectionsRepository implements CollectionsRepository {
  FirebaseCollectionsRepository(this._db, {NotificationsRepository? notifications})
      : _notifications = notifications;
  final FirebaseFirestore _db;

  /// Notifications des changements de statut (US18), écrites après la
  /// transaction : un échec n'annule pas la mise à jour.
  final NotificationsRepository? _notifications;

  Future<void> _notify(List<AppNotification> list) async {
    try {
      await _notifications?.send(list);
    } catch (e) {
      debugPrint('Notification non envoyée : $e');
    }
  }

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('collections');

  static Collection _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    final created = m['createdAt'];
    return Collection.fromMap(d.id, m,
        createdAt: created is Timestamp ? created.toDate() : DateTime.now());
  }

  @override
  Stream<List<Collection>> watchCollections() => _col.snapshots().map(
      (s) => s.docs.map(_fromDoc).toList()..sort((a, b) => a.date.compareTo(b.date)));

  @override
  Stream<Collection?> watchCollection(String id) =>
      _col.doc(id).snapshots().map((d) => d.exists ? _fromDoc(d) : null);

  /// Requête filtrée sur driverId : seule forme autorisée par les règles
  /// pour un chauffeur (US16).
  @override
  Stream<List<Collection>> watchDriverCollections(String driverId) => _col
      .where('driverId', isEqualTo: driverId)
      .snapshots()
      .map((s) => s.docs.map(_fromDoc).toList()..sort((a, b) => a.date.compareTo(b.date)));

  /// Transaction : relit la collecte, applique les règles métier, puis
  /// enregistre les arrêts et, si les colis sont collectés, passe la demande
  /// « Planifiée » → « Collectée ». Les règles Firestore n'autorisent au
  /// chauffeur que ces champs (stops, status, completedAt ; status, history).
  @override
  Future<StopUpdate> updateStop(
      String collectionId, int order, StopAction action, AppUser driver,
      {String? comment}) async {
    final docRef = _col.doc(collectionId);
    final update = await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) throw TourException('Collecte introuvable : $collectionId');
      final update =
          decideStopUpdate(_fromDoc(snap), order, action, driver: driver, comment: comment);
      final c = update.collection;
      tx.update(docRef, {
        'stops': [for (final s in c.stops) s.toMap()],
        'status': c.status.name,
        if (c.completedAt != null) 'completedAt': c.completedAt!.toIso8601String(),
      });
      final change = update.requestChange;
      if (change != null) {
        // Le chauffeur ne lit pas les demandes : la règle Firestore vérifie
        // que la demande est « Planifiée » et rattachée à sa collecte.
        tx.update(_db.collection('returnRequests').doc(update.stop.requestId), {
          'status': change.status.name,
          'history': FieldValue.arrayUnion([
            {
              'status': change.status.name,
              'by': change.by,
              'at': Timestamp.fromDate(change.at),
              'note': change.note,
            },
          ]),
        });
      }
      return update;
    });
    await _notify(notificationsForStopUpdate(update, driver));
    return update;
  }

  /// Vérifie que le nouveau chauffeur est libre ce jour-là, puis change le
  /// chauffeur et remet la réponse « À confirmer ».
  @override
  Future<Collection> reassignDriver(String collectionId, DriverProfile driver, AppUser by) async {
    final snap = await _col.doc(collectionId).get();
    if (!snap.exists) throw TourException('Collecte introuvable : $collectionId');
    final current = _fromDoc(snap);
    final sameDay = await _col.where('day', isEqualTo: current.day).get();
    final c = decideReassign(current, driver, by,
        all: [for (final d in sameDay.docs) _fromDoc(d)]);
    await _col.doc(collectionId).update({
      'driverId': c.driverId,
      'driverName': c.driverName,
      'driverResponse': c.driverResponse.name,
      'driverRespondedAt': null,
      'refuseReason': null,
    });
    await _notify(notificationsForReassign(c, by));
    return c;
  }

  /// Transaction : relit la collecte, vérifie qu'elle attend la réponse du
  /// chauffeur, puis n'écrit que les trois champs de la réponse (seuls
  /// champs autorisés par les règles Firestore pour cette étape).
  @override
  Future<Collection> respondToMission(String collectionId, AppUser driver,
      {required bool accept, String? reason}) async {
    final docRef = _col.doc(collectionId);
    final updated = await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) throw TourException('Collecte introuvable : $collectionId');
      final c = decideDriverResponse(_fromDoc(snap), driver, accept: accept, reason: reason);
      tx.update(docRef, {
        'driverResponse': c.driverResponse.name,
        'driverRespondedAt': c.driverRespondedAt!.toIso8601String(),
        'refuseReason': c.refuseReason,
      });
      return c;
    });
    await _notify(notificationsForDriverResponse(updated, driver));
    return updated;
  }

  /// Vérifie que le chauffeur et le véhicule sont libres ce jour-là, puis,
  /// dans une transaction, relit chaque demande (toujours « Validée » ?),
  /// crée la collecte et passe les demandes à « Planifiée ».
  @override
  Future<Collection> acceptProposal(PlanningProposal proposal, AppUser by) async {
    checkCanAccept(proposal, by);
    final now = DateTime.now();
    final docRef = _col.doc();
    var collection = Collection.fromProposal(proposal,
        id: docRef.id, by: by.name, byUid: by.id, at: now);
    final sameDay = await _col
        .where('status', isEqualTo: CollectionStatus.accepted.name)
        .where('day', isEqualTo: collection.day)
        .get();
    for (final c in sameDay.docs) {
      if (c.data()['driverId'] == collection.driverId) {
        throw PlanningException('${collection.driverName} a déjà une collecte ce jour-là.');
      }
      if (c.data()['vehicleId'] == collection.vehicleId) {
        throw PlanningException(
            'Le véhicule ${collection.vehiclePlate} est déjà pris ce jour-là.');
      }
    }
    final requests = _db.collection('returnRequests');
    await _db.runTransaction((tx) async {
      final changes = <DocumentReference<Map<String, dynamic>>, StatusChange>{};
      final authors = <String, String>{};
      for (final s in collection.stops) {
        final ref = requests.doc(s.requestId);
        final snap = await tx.get(ref);
        final data = snap.data();
        if (data == null) throw PlanningException('Demande introuvable : ${s.ref}');
        final author = data['createdBy'];
        if (author is String) authors[s.requestId] = author;
        final request = ReturnRequest(
          id: snap.id,
          ref: data['ref'] as String? ?? s.ref,
          storeId: data['storeId'] as String? ?? '',
          storeName: data['storeName'] as String? ?? '',
          createdBy: data['createdBy'] as String? ?? '',
          createdAt: now,
          status: ReturnStatus.fromName(data['status'] as String?),
          items: const [],
          parcels: (data['parcels'] as num?)?.toInt() ?? 0,
        );
        changes[ref] = decidePlanning(request, collection, by: by.name, at: now);
      }
      collection = Collection.fromProposal(proposal,
          id: docRef.id, by: by.name, byUid: by.id, at: now, authors: authors);
      tx.set(docRef, {
        ...collection.toMap(),
        'date': Timestamp.fromDate(collection.date),
        'createdAt': Timestamp.fromDate(now),
        'createdByUid': by.id,
      });
      for (final MapEntry(key: ref, value: change) in changes.entries) {
        tx.update(ref, {
          'status': change.status.name,
          'collectionId': docRef.id,
          'history': FieldValue.arrayUnion([
            {
              'status': change.status.name,
              'by': change.by,
              'at': Timestamp.fromDate(change.at),
              'note': change.note,
            },
          ]),
        });
      }
    });
    await _notify(notificationsForCollectionAccepted(collection, by, at: now));
    return collection;
  }
}
