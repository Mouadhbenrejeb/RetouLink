import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/driver/domain/tour.dart';
import 'package:retoulink/features/notifications/data/demo_notifications_repository.dart';
import 'package:retoulink/features/notifications/domain/app_notification.dart';
import 'package:retoulink/features/planning/data/demo_collections_repository.dart';
import 'package:retoulink/features/returns/data/demo_returns_repository.dart';
import 'package:retoulink/features/review/data/review_service.dart';
import 'package:retoulink/features/review/domain/review_decision.dart';

const _supplier = AppUser(
    id: 'u-supplier',
    name: 'Responsable logistique',
    email: 'fournisseur@retoulink.tn',
    role: UserRole.supplier);
const _driver = AppUser(
    id: 'u-driver', name: 'Karim B.', email: 'chauffeur@retoulink.tn', role: UserRole.driver);

void main() {
  late DemoDatabase db;
  late DemoNotificationsRepository notifications;

  setUp(() {
    db = DemoDatabase.seeded();
    notifications = DemoNotificationsRepository(db);
  });

  tearDown(() => db.dispose());

  Future<List<AppNotification>> inbox(String uid) => notifications.watchForUser(uid).first;

  test('chaque utilisateur ne voit que ses notifications', () async {
    final store = await inbox('u-store');
    expect(store, hasLength(2));
    expect(store.every((n) => n.userId == 'u-store'), isTrue);
    expect(store.first.title, 'RET-0146 : À corriger'); // la plus récente
    expect(await inbox('u-admin'), isEmpty);
  });

  test('marquer une notification, puis toutes, comme lues', () async {
    await notifications.send([
      AppNotification(
          userId: 'u-store',
          title: 'Test',
          body: 'b',
          createdAt: DateTime.now(),
          createdBy: 'u-supplier'),
    ]);
    var list = await inbox('u-store');
    expect(unreadCount(list), 2);
    await notifications.markRead(list.firstWhere((n) => !n.read).id);
    expect(unreadCount(await inbox('u-store')), 1);
    await notifications.markAllRead('u-store');
    list = await inbox('u-store');
    expect(unreadCount(list), 0);
    // Les notifications des autres ne sont pas touchées.
    expect(unreadCount(await inbox('u-driver')), 1);
  });

  test('décision du fournisseur : le magasin est notifié', () async {
    final returns = DemoReturnsRepository(db);
    final service = ReviewService(returns, notifications: notifications);
    await service.review(db.requests['req-145']!, ReviewDecision.approve, reviewer: _supplier);
    final list = await inbox('u-store2');
    expect(list.single.title, 'RET-0145 : Validée');
    expect(list.single.read, isFalse);
  });

  test('arrêt collecté : magasin et logistique notifiés', () async {
    final collections = DemoCollectionsRepository(db, notifications: notifications);
    await collections.updateStop(demoTourId, 1, StopAction.arrive, _driver);
    expect((await inbox('u-supplier')), isEmpty);
    await collections.updateStop(demoTourId, 1, StopAction.collect, _driver);
    expect((await inbox('u-store')).first.title, 'RET-0125 : Collectée');
    expect((await inbox('u-supplier')).single.title, 'Magasin Gabès Centre : colis collectés');
  });
}
