import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/app_notification.dart';

/// Notifications dans Cloud Firestore (`notifications`). Les règles ne
/// laissent lire et marquer comme lues que ses propres notifications.
class FirebaseNotificationsRepository implements NotificationsRepository {
  FirebaseNotificationsRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('notifications');

  static AppNotification _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    final created = m['createdAt'];
    // Horodatage serveur pas encore reçu : notification qui vient d'être créée.
    return AppNotification.fromMap(d.id, m,
        createdAt: created is Timestamp ? created.toDate() : DateTime.now());
  }

  /// Requête filtrée sur userId (sans tri côté serveur : pas d'index
  /// composite à créer), triée dans l'application.
  @override
  Stream<List<AppNotification>> watchForUser(String userId) => _col
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((s) => sortNewestNotifications(s.docs.map(_fromDoc)));

  @override
  Future<void> markRead(String notificationId) =>
      _col.doc(notificationId).update({'read': true});

  @override
  Future<void> markAllRead(String userId) async {
    final unread = await _col
        .where('userId', isEqualTo: userId)
        .where('read', isEqualTo: false)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }

  @override
  Future<void> send(List<AppNotification> notifications) async {
    if (notifications.isEmpty) return;
    final batch = _db.batch();
    for (final n in notifications) {
      batch.set(_col.doc(), {
        ...n.toMap(),
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
