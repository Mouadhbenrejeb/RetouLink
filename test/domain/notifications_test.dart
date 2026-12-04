import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/driver/domain/tour.dart';
import 'package:retoulink/features/notifications/domain/app_notification.dart';
import 'package:retoulink/features/notifications/presentation/notifications_screen.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';

const _supplier = AppUser(
    id: 'u-supplier', name: 'Responsable logistique', email: 'f@r.tn', role: UserRole.supplier);
const _driver =
    AppUser(id: 'u-driver', name: 'Karim B.', email: 'c@r.tn', role: UserRole.driver);

void main() {
  final now = DateTime(2026, 12, 3, 8, 30);
  late DemoDatabase db;
  setUp(() => db = DemoDatabase.seeded(now: now));
  tearDown(() => db.dispose());

  group('Destinataires des notifications (US18)', () {
    test('décision du fournisseur → magasin auteur uniquement', () {
      final r = db.requests['req-148']!;
      final change = StatusChange(
          status: ReturnStatus.rejected, by: _supplier.name, at: now, note: 'Hors délai');
      final list = notificationsForReview(r, change, _supplier);
      expect(list.single.userId, 'u-store');
      expect(list.single.title, 'RET-0148 : Refusée');
      expect(list.single.body, contains('Hors délai'));
      expect(list.single.requestId, 'req-148');
      expect(list.single.read, isFalse);
    });

    test('collecte acceptée → chauffeur et magasins concernés', () {
      final c = db.collections[demoTourId]!;
      final list = notificationsForCollectionAccepted(c, _supplier, at: now);
      expect(list.first.userId, 'u-driver');
      expect(list.first.title, 'Nouvelle mission à confirmer');
      expect(list.skip(1).map((n) => n.userId),
          ['u-store', 'u-store-chenini', 'u-store-ghannouch', 'u-store-metouia']);
    });

    test('arrêt collecté → magasin et logistique ; arrivée seule : rien', () {
      final c = db.collections[demoTourId]!;
      final arrived = decideStopUpdate(c, 1, StopAction.arrive, driver: _driver, at: now);
      expect(notificationsForStopUpdate(arrived, _driver), isEmpty);
      final done = decideStopUpdate(arrived.collection, 1, StopAction.collect,
          driver: _driver, at: now);
      final list = notificationsForStopUpdate(done, _driver);
      expect(list.map((n) => n.userId), ['u-store', 'u-supplier']);
      expect(list.first.title, 'RET-0125 : Collectée');
      expect(list.first.body, contains('08:30'));
    });

    test('problème → magasin et logistique avec le commentaire ; fin de tournée', () {
      var c = db.collections[demoTourId]!;
      for (final o in [1, 2, 3]) {
        c = decideStopUpdate(c, o, StopAction.arrive, driver: _driver, at: now).collection;
        c = decideStopUpdate(c, o, StopAction.collect, driver: _driver, at: now).collection;
      }
      final u = decideStopUpdate(c, 4, StopAction.problem,
          driver: _driver, comment: 'Magasin fermé', at: now);
      final list = notificationsForStopUpdate(u, _driver);
      expect(list.map((n) => n.userId), ['u-store-metouia', 'u-supplier', 'u-supplier']);
      expect(list[0].body, contains('Magasin fermé'));
      expect(list.last.title, 'Tournée terminée');
      expect(list.last.body, contains('3/4 arrêts collectés · 1 problème'));
    });

    test("l'auteur ne se notifie pas lui-même", () {
      final r = db.requests['req-148']!;
      const self = AppUser(id: 'u-store', name: 'X', email: 'x@r.tn', role: UserRole.supplier);
      final change = StatusChange(status: ReturnStatus.approved, by: 'X', at: now);
      expect(notificationsForReview(r, change, self), isEmpty);
    });
  });

  group('Centre de notifications (US18)', () {
    test('non lues, badge et tri', () {
      final list = sortNewestNotifications(db.notifications.values);
      expect(list.first.createdAt.isAfter(list.last.createdAt), isTrue);
      expect(unreadCount(db.notifications.values.where((n) => n.userId == 'u-store')), 1);
      expect(unreadBadgeLabel(3), '3');
      expect(unreadBadgeLabel(12), '9+');
    });

    test('écran ouvert selon le rôle', () {
      final n = AppNotification(
          userId: 'u',
          title: 't',
          body: 'b',
          requestId: 'req-1',
          collectionId: 'col-1',
          createdAt: now,
          createdBy: 'x');
      expect(notificationTarget(UserRole.store, n), '/magasin/demande/req-1');
      expect(notificationTarget(UserRole.supplier, n), '/fournisseur/demande/req-1');
      final c = AppNotification(
          userId: 'u', title: 't', body: 'b', collectionId: 'col-1', createdAt: now, createdBy: 'x');
      expect(notificationTarget(UserRole.supplier, c), '/fournisseur/collectes/col-1');
      expect(notificationTarget(UserRole.driver, c), '/chauffeur');
      expect(notificationTarget(UserRole.admin, n), isNull);
    });

    test('aller-retour Firestore', () {
      final n = AppNotification(
          userId: 'u-store',
          title: 'RET-0148 : Validée',
          body: 'ok',
          requestId: 'req-148',
          createdAt: now,
          createdBy: 'u-supplier');
      final back = AppNotification.fromMap('n1', n.toMap(), createdAt: now);
      expect(back.userId, 'u-store');
      expect(back.requestId, 'req-148');
      expect(back.collectionId, isNull);
      expect(back.read, isFalse);
      expect(n.toMap().keys,
          unorderedEquals(['userId', 'title', 'body', 'requestId', 'read', 'createdBy']));
    });
  });
}
