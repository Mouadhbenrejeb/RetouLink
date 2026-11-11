import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/admin/data/demo_user_admin_repository.dart';
import 'package:retoulink/features/admin/domain/user_admin.dart';
import 'package:retoulink/features/auth/data/demo_auth_repository.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/auth/domain/auth_repository.dart';
import 'package:retoulink/features/returns/data/demo_returns_repository.dart';
import 'package:retoulink/features/returns/domain/return_draft.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';
import 'package:retoulink/features/review/data/review_service.dart';
import 'package:retoulink/features/review/domain/review_decision.dart';

void main() {
  late DemoDatabase db;
  late DemoAuthRepository auth;
  late DemoReturnsRepository returns;
  late DemoUserAdminRepository admin;

  setUp(() {
    db = DemoDatabase.seeded();
    auth = DemoAuthRepository(db);
    returns = DemoReturnsRepository(db);
    admin = DemoUserAdminRepository(db);
  });

  tearDown(() => db.dispose());

  group('Authentification (US01, US03)', () {
    test('connexion avec un compte de démo', () async {
      final user = await auth.signIn(email: ' Magasin@RetouLink.tn ', password: demoPassword);
      expect(user.role, UserRole.store);
      expect(auth.currentUser?.id, user.id);
    });

    test('mot de passe incorrect refusé', () {
      expect(auth.signIn(email: 'magasin@retoulink.tn', password: 'faux'),
          throwsA(isA<AuthException>()));
    });

    test('compte désactivé refusé', () {
      final account = db.accounts['u-driver']!;
      account.user = account.user.copyWith(active: false);
      expect(auth.signIn(email: 'chauffeur@retoulink.tn', password: demoPassword),
          throwsA(isA<AuthException>()));
    });

    test('déconnexion', () async {
      await auth.signIn(email: 'admin@retoulink.tn', password: demoPassword);
      await auth.signOut();
      expect(auth.currentUser, isNull);
    });
  });

  group('Demandes de retour (US05, US06)', () {
    test('le magasin ne voit que ses demandes, la plus récente en premier', () async {
      final list = await returns.watchStoreRequests('store-gabes').first;
      expect(list, isNotEmpty);
      expect(list.every((r) => r.storeId == 'store-gabes'), isTrue);
      expect(list.first.ref, 'RET-0148');
    });

    test('une nouvelle demande est « En attente » avec une nouvelle référence',
        () async {
      final user = await auth.signIn(email: 'magasin@retoulink.tn', password: demoPassword);
      final created = await returns.createRequest(
        const ReturnDraft(items: [
          ReturnItemDraft(productName: 'Lait 1 L', quantity: 4, reason: ReturnReason.damaged),
        ], parcels: 1, comment: '  '),
        user,
      );
      expect(created.ref, 'RET-0149');
      expect(created.status, ReturnStatus.pending);
      expect(created.storeName, 'Magasin Gabès Centre');
      expect(created.comment, isNull);
      expect(created.history.single.status, ReturnStatus.pending);
      final list = await returns.watchStoreRequests('store-gabes').first;
      expect(list.first.id, created.id);
    });

    test('une demande invalide est refusée', () async {
      final user = await auth.signIn(email: 'magasin@retoulink.tn', password: demoPassword);
      expect(returns.createRequest(const ReturnDraft(items: [], parcels: 1), user),
          throwsA(isA<ReturnValidationException>()));
    });

    test('le flux se met à jour en temps réel', () async {
      final user = await auth.signIn(email: 'magasin@retoulink.tn', password: demoPassword);
      final lengths = returns
          .watchStoreRequests('store-gabes')
          .map((l) => l.length)
          .take(2)
          .toList();
      await pumpEventQueue();
      await returns.createRequest(
        const ReturnDraft(items: [
          ReturnItemDraft(productName: 'Eau', quantity: 1, reason: ReturnReason.unsold),
        ], parcels: 1),
        user,
      );
      final counts = await lengths;
      expect(counts.last, counts.first + 1);
    });
  });

  group('Examen par le fournisseur (US09, US10)', () {
    test('valider une demande en attente', () async {
      final supplier =
          await auth.signIn(email: 'fournisseur@retoulink.tn', password: demoPassword);
      final service = ReviewService(returns);
      final pending = (await returns.watchAllRequests().first).first;
      expect(pending.status, ReturnStatus.pending);
      await service.review(pending, ReviewDecision.approve, reviewer: supplier);
      final updated = await returns.watchRequest(pending.id).first;
      expect(updated!.status, ReturnStatus.approved);
      expect(updated.history.last.by, supplier.name);
    });

    test('une demande déjà examinée ne peut pas l\'être à nouveau', () async {
      final supplier =
          await auth.signIn(email: 'fournisseur@retoulink.tn', password: demoPassword);
      final approved = db.requests['req-141']!;
      expect(ReviewService(returns).review(approved, ReviewDecision.reject,
              reviewer: supplier, note: 'x'),
          throwsA(isA<ReviewException>()));
    });

    test('seul le fournisseur peut examiner', () async {
      final store = await auth.signIn(email: 'magasin@retoulink.tn', password: demoPassword);
      expect(
          ReviewService(returns)
              .review(db.requests['req-148']!, ReviewDecision.approve, reviewer: store),
          throwsA(isA<ReviewException>()));
    });
  });

  group('Administration (US19)', () {
    test('le compte créé apparaît dans la liste et peut se connecter', () async {
      final user = await admin.createUser(const NewUserInput(
        name: 'Magasin Mareth',
        email: 'mareth@retoulink.tn',
        password: 'mareth1',
        role: UserRole.store,
        storeId: 'store-mareth',
      ));
      final users = await admin.watchUsers().first;
      expect(users.map((u) => u.id), contains(user.id));
      final signedIn = await auth.signIn(email: 'mareth@retoulink.tn', password: 'mareth1');
      expect(signedIn.storeId, 'store-mareth');
    });

    test('un e-mail déjà utilisé est refusé', () {
      expect(
        admin.createUser(const NewUserInput(
            name: 'X', email: 'admin@retoulink.tn', password: 'secret1', role: UserRole.admin)),
        throwsA(isA<UserAdminException>()),
      );
    });
  });
}
