import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/domain/app_user.dart';
import '../domain/return_draft.dart';
import '../domain/return_request.dart';
import '../domain/returns_repository.dart';

/// Demandes de retour dans Cloud Firestore (`returnRequests`).
class FirebaseReturnsRepository implements ReturnsRepository {
  FirebaseReturnsRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('returnRequests');

  @override
  Stream<List<ReturnRequest>> watchStoreRequests(String storeId) => _col
      .where('storeId', isEqualTo: storeId)
      .snapshots()
      .map((s) => sortNewestFirst(s.docs.map(_fromDoc)));

  @override
  Stream<List<ReturnRequest>> watchAllRequests() =>
      _col.snapshots().map((s) => sortForReview(s.docs.map(_fromDoc)));

  @override
  Stream<ReturnRequest?> watchRequest(String id) => _col
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? _fromDoc(d) : null);

  @override
  Future<ReturnRequest> createRequest(ReturnDraft draft, AppUser author) async {
    final errors = draft.validate();
    if (errors.isNotEmpty) throw ReturnValidationException(errors);
    final storeId = author.storeId;
    if (author.role != UserRole.store || storeId == null) {
      throw const ReturnValidationException(
          ['Seul un compte Magasin rattaché à un magasin peut créer une demande.']);
    }
    final storeDoc = await _db.collection('stores').doc(storeId).get();
    final storeName = storeDoc.data()?['name'] as String? ?? author.name;
    final counter = _db.collection('counters').doc('returnRequests');
    final docRef = _col.doc();
    final now = DateTime.now();
    final comment = draft.comment?.trim();

    // Le compteur garantit des références RET-XXXX uniques et croissantes.
    final ref = await _db.runTransaction((tx) async {
      final snap = await tx.get(counter);
      final next = ((snap.data()?['last'] as num?)?.toInt() ?? 0) + 1;
      final ref = formatReturnRef(next);
      tx.set(counter, {'last': next});
      tx.set(docRef, {
        'ref': ref,
        'storeId': storeId,
        'storeName': storeName,
        'createdBy': author.id,
        'createdAt': Timestamp.fromDate(now),
        'status': ReturnStatus.pending.name,
        'items': draft.toItems().map((i) => i.toMap()).toList(),
        'parcels': draft.parcels,
        'comment': (comment == null || comment.isEmpty) ? null : comment,
        'supplierNote': null,
        'history': [
          _changeToMap(StatusChange(
              status: ReturnStatus.pending, by: author.name, at: now)),
        ],
      });
      return ref;
    });
    final created = await docRef.get();
    return created.exists ? _fromDoc(created) : throw StateError('Création échouée ($ref)');
  }

  @override
  Future<void> applyReview(String requestId, StatusChange change) async {
    final docRef = _col.doc(requestId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      final data = snap.data();
      if (data == null) throw StateError('Demande introuvable : $requestId');
      final status = ReturnStatus.fromName(data['status'] as String?);
      if (!status.canBeReviewed) {
        throw StateError('La demande ${data['ref']} a déjà été examinée.');
      }
      tx.update(docRef, {
        'status': change.status.name,
        'supplierNote': change.note ?? data['supplierNote'],
        'history': FieldValue.arrayUnion([_changeToMap(change)]),
      });
    });
  }

  @override
  Future<void> resubmitRequest(
      String requestId, ReturnDraft draft, AppUser author) async {
    final docRef = _col.doc(requestId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(docRef);
      if (!snap.exists) throw StateError('Demande introuvable : $requestId');
      final current = _fromDoc(snap);
      if (author.role != UserRole.store || author.storeId != current.storeId) {
        throw const ReturnValidationException(
            ['Seul le magasin auteur de la demande peut la corriger.']);
      }
      final change = decideResubmission(current, draft, by: author.name);
      final comment = draft.comment?.trim();
      tx.update(docRef, {
        'items': draft.toItems().map((i) => i.toMap()).toList(),
        'parcels': draft.parcels,
        'comment': (comment == null || comment.isEmpty) ? null : comment,
        'status': change.status.name,
        'history': FieldValue.arrayUnion([_changeToMap(change)]),
      });
    });
  }

  static Map<String, dynamic> _changeToMap(StatusChange c) => {
        'status': c.status.name,
        'by': c.by,
        'at': Timestamp.fromDate(c.at),
        'note': c.note,
      };

  static DateTime _date(Object? v) =>
      v is Timestamp ? v.toDate() : DateTime.fromMillisecondsSinceEpoch(0);

  static ReturnRequest _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data()!;
    return ReturnRequest(
      id: doc.id,
      ref: m['ref'] as String? ?? '',
      storeId: m['storeId'] as String? ?? '',
      storeName: m['storeName'] as String? ?? '',
      createdBy: m['createdBy'] as String? ?? '',
      createdAt: _date(m['createdAt']),
      status: ReturnStatus.fromName(m['status'] as String?),
      items: [
        for (final i in (m['items'] as List? ?? const []))
          ReturnItem.fromMap(Map<String, dynamic>.from(i as Map)),
      ],
      parcels: (m['parcels'] as num?)?.toInt() ?? 0,
      comment: m['comment'] as String?,
      supplierNote: m['supplierNote'] as String?,
      collectionId: m['collectionId'] as String?,
      history: [
        for (final h in (m['history'] as List? ?? const []))
          StatusChange(
            status: ReturnStatus.fromName((h as Map)['status'] as String?),
            by: h['by'] as String? ?? '',
            at: _date(h['at']),
            note: h['note'] as String?,
          ),
      ],
    );
  }
}
