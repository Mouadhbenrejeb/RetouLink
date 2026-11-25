import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/domain/app_user.dart';
import '../../returns/domain/return_request.dart';
import '../domain/collection.dart';
import '../domain/planning.dart';

/// Collectes dans Cloud Firestore (`collections`).
class FirebaseCollectionsRepository implements CollectionsRepository {
  FirebaseCollectionsRepository(this._db);
  final FirebaseFirestore _db;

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
    return collection;
  }
}
