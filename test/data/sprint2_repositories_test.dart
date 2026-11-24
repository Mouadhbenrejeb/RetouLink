import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/admin/data/demo_user_admin_repository.dart';
import 'package:retoulink/features/admin/domain/user_admin.dart';
import 'package:retoulink/features/auth/data/demo_auth_repository.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/auth/domain/auth_repository.dart';
import 'package:retoulink/features/planning/data/demo_resources_repository.dart';
import 'package:retoulink/features/planning/domain/resources.dart';
import 'package:retoulink/features/returns/data/demo_returns_repository.dart';
import 'package:retoulink/features/returns/domain/return_draft.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';

void main() {
  late DemoDatabase db;
  late DemoAuthRepository auth;
  late DemoReturnsRepository returns;

  setUp(() {
    db = DemoDatabase.seeded();
    auth = DemoAuthRepository(db);
    returns = DemoReturnsRepository(db);
  });

  tearDown(() => db.dispose());

  group('Réinitialisation du mot de passe (US04)', () {
    test('même réponse que le compte existe ou non', () async {
      await expectLater(auth.sendPasswordReset('magasin@retoulink.tn'), completes);
      await expectLater(auth.sendPasswordReset('inconnu@retoulink.tn'), completes);
    });

    test('une adresse mal formée est refusée', () {
      expect(auth.sendPasswordReset('pas-un-email'), throwsA(isA<AuthException>()));
    });
  });

  group("Correction d'une demande (US07)", () {
    test('une demande « À corriger » corrigée repasse « En attente »', () async {
      final store = await auth.signIn(email: 'magasin@retoulink.tn', password: demoPassword);
      final before = db.requests['req-146']!;
      expect(before.status, ReturnStatus.correction);
      final draft = draftFrom(before);
      await returns.resubmitRequest(
        before.id,
        ReturnDraft(items: [
          for (final i in draft.items)
            ReturnItemDraft(
                productName: i.productName,
                productRef: 'LOT-2611',
                quantity: i.quantity,
                reason: i.reason),
        ], parcels: 2),
        store,
      );
      final after = db.requests['req-146']!;
      expect(after.status, ReturnStatus.pending);
      expect(after.items.single.productRef, 'LOT-2611');
      expect(after.parcels, 2);
      expect(after.history.last.status, ReturnStatus.pending);
      expect(after.history.last.by, store.name);
      expect(after.history, hasLength(before.history.length + 1));
    });

    test("une demande qui n'est pas « À corriger » n'est pas modifiable", () async {
      final store = await auth.signIn(email: 'magasin@retoulink.tn', password: demoPassword);
      final approved = db.requests['req-141']!;
      expect(returns.resubmitRequest(approved.id, draftFrom(approved), store),
          throwsA(isA<ReturnValidationException>()));
    });

    test('un autre magasin ne peut pas corriger la demande', () async {
      final other = await auth.signIn(email: 'medenine@retoulink.tn', password: demoPassword);
      final r = db.requests['req-146']!;
      expect(returns.resubmitRequest(r.id, draftFrom(r), other),
          throwsA(isA<ReturnValidationException>()));
    });
  });

  group('Modifier ou désactiver un compte (US20)', () {
    test('un compte désactivé ne peut plus se connecter', () async {
      final admin = await auth.signIn(email: 'admin@retoulink.tn', password: demoPassword);
      await DemoUserAdminRepository(db).updateUser(
          'u-driver', const UserUpdate(role: UserRole.driver, active: false),
          by: admin);
      await auth.signOut();
      expect(auth.signIn(email: 'chauffeur@retoulink.tn', password: demoPassword),
          throwsA(isA<AuthException>()));
    });

    test("l'administrateur ne peut pas se désactiver", () async {
      final admin = await auth.signIn(email: 'admin@retoulink.tn', password: demoPassword);
      expect(
          DemoUserAdminRepository(db).updateUser(
              admin.id, const UserUpdate(role: UserRole.admin, active: false),
              by: admin),
          throwsA(isA<UserAdminException>()));
    });

    test('changer le rôle d\'un compte', () async {
      final admin = await auth.signIn(email: 'admin@retoulink.tn', password: demoPassword);
      final updated = await DemoUserAdminRepository(db).updateUser(
          'u-driver', const UserUpdate(role: UserRole.supplier, active: true),
          by: admin);
      expect(updated.role, UserRole.supplier);
      expect(db.accounts['u-driver']!.user.role, UserRole.supplier);
    });
  });

  group('Véhicules, chauffeurs et magasins (US21)', () {
    test('ajouter un véhicule ; immatriculation unique', () async {
      final repo = DemoResourcesRepository(db);
      final saved = await repo.saveVehicle(const Vehicle(
          id: '', plate: '230 tu 7788', label: 'Fourgon Citroën Jumper', capacityParcels: 12));
      expect(saved.id, isNotEmpty);
      expect(saved.plate, '230 TU 7788');
      final list = await repo.watchVehicles().first;
      expect(list.map((v) => v.plate), contains('230 TU 7788'));
      expect(
          repo.saveVehicle(const Vehicle(
              id: '', plate: '230 TU 7788', label: 'x', capacityParcels: 5)),
          throwsA(isA<ResourceException>()));
    });

    test('les chauffeurs sont les comptes Chauffeur actifs', () async {
      final repo = DemoResourcesRepository(db);
      final drivers = await repo.watchDrivers().first;
      expect(drivers.map((d) => d.id), containsAll(['u-driver', 'u-driver2', 'u-driver3']));
      expect(drivers.firstWhere((d) => d.id == 'u-driver3').available, isFalse);
      await repo.saveDriver(drivers.first.copyWith(available: false, phone: '+216 20 000 000'));
      final updated = await repo.watchDrivers().first;
      expect(updated.first.available, isFalse);
      expect(updated.first.phone, '+216 20 000 000');
    });

    test('modifier la position GPS et la zone d\'un magasin', () async {
      final repo = DemoResourcesRepository(db);
      final s = db.stores['store-mareth']!;
      await repo.saveStore(Store(
          id: s.id, name: s.name, address: s.address, lat: 33.64, lng: 10.30, zone: 'Sud'));
      expect(db.stores['store-mareth']!.lat, 33.64);
      expect(db.stores['store-mareth']!.zone, 'Sud');
      expect(
          repo.saveStore(const Store(id: '', name: 'X', address: 'Y', lat: 95, lng: 10, zone: 'Z')),
          throwsA(isA<ResourceException>()));
    });

    test('tous les magasins de démonstration ont une zone et des coordonnées', () {
      for (final s in db.stores.values) {
        expect(validateStore(s), isEmpty, reason: s.id);
      }
    });
  });
}
