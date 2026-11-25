import '../../../core/demo/demo_database.dart';
import '../domain/app_notification.dart';

class DemoNotificationsRepository implements NotificationsRepository {
  DemoNotificationsRepository(this._db);
  final DemoDatabase _db;

  @override
  Stream<List<AppNotification>> watchForUser(String userId) => _db.watch(() =>
      sortNewestNotifications(_db.notifications.values.where((n) => n.userId == userId)));

  @override
  Future<void> markRead(String notificationId) async {
    final n = _db.notifications[notificationId];
    if (n == null || n.read) return;
    _db.notifications[notificationId] = n.copyWith(read: true);
    _db.notify();
  }

  @override
  Future<void> markAllRead(String userId) async {
    for (final n in _db.notifications.values.toList()) {
      if (n.userId == userId && !n.read) {
        _db.notifications[n.id] = n.copyWith(read: true);
      }
    }
    _db.notify();
  }

  @override
  Future<void> send(List<AppNotification> notifications) async {
    if (notifications.isEmpty) return;
    for (final n in notifications) {
      final id = _db.nextId('notif');
      _db.notifications[id] = n.copyWith(id: id);
    }
    _db.notify();
  }
}
