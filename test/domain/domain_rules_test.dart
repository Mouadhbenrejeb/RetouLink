import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/router/app_router.dart';
import 'package:retoulink/features/admin/domain/user_admin.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/planning/domain/resources.dart';
import 'package:retoulink/features/planning/domain/zone_groups.dart';
import 'package:retoulink/features/returns/domain/return_draft.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';
import 'package:retoulink/features/review/domain/review_decision.dart';

ReturnRequest _request(ReturnStatus status) => ReturnRequest(
      id: 'r1',
      ref: 'RET-0001',
      storeId: 's1',
      storeName: 'Magasin test',
      createdBy: 'u1',
      createdAt: DateTime(2026, 11, 10),
      status: status,
      items: const [
        ReturnItem(productName: 'Lait', quantity: 2, reason: ReturnReason.damaged),
      ],
      parcels: 1,
    );

void main() {
  group('Référence RET-XXXX', () {
    test('est complétée sur 4 chiffres', () {
      expect(formatReturnRef(7), 'RET-0007');
      expect(formatReturnRef(148), 'RET-0148');
      expect(formatReturnRef(12345), 'RET-12345');
    });
  });

  group('ReturnDraft (US05)', () {
    test('une demande complète est valide', () {
      const draft = ReturnDraft(items: [
        ReturnItemDraft(productName: 'Yaourt', quantity: 3, reason: ReturnReason.shortDate),
      ], parcels: 1);
      expect(draft.validate(), isEmpty);
      expect(draft.toItems().single.quantity, 3);
    });

    test('au moins un produit est obligatoire', () {
      const draft = ReturnDraft(items: [], parcels: 1);
      expect(draft.validate(), contains('Ajoutez au moins un produit.'));
    });

    test('nom, quantité > 0 et motif sont obligatoires', () {
      const draft = ReturnDraft(items: [ReturnItemDraft(quantity: 0)], parcels: 1);
      final errors = draft.validate();
      expect(errors, hasLength(3));
      expect(errors.join(), contains('nom est obligatoire'));
      expect(errors.join(), contains('supérieure à 0'));
      expect(errors.join(), contains('motif'));
    });

    test('le nombre de colis doit être au moins 1', () {
      const draft = ReturnDraft(items: [
        ReturnItemDraft(productName: 'Yaourt', quantity: 3, reason: ReturnReason.unsold),
      ], parcels: 0);
      expect(draft.isValid, isFalse);
    });
  });

  group('Décision du fournisseur (US10)', () {
    test('valider une demande en attente, sans remarque', () {
      final change = decideReview(_request(ReturnStatus.pending), ReviewDecision.approve,
          by: 'Fournisseur');
      expect(change.status, ReturnStatus.approved);
      expect(change.note, isNull);
    });

    test('refuser ou demander correction exige une remarque', () {
      for (final d in [ReviewDecision.reject, ReviewDecision.requestCorrection]) {
        expect(
          () => decideReview(_request(ReturnStatus.pending), d, by: 'F', note: '  '),
          throwsA(isA<ReviewException>()),
        );
      }
      final change = decideReview(
          _request(ReturnStatus.pending), ReviewDecision.requestCorrection,
          by: 'F', note: ' Préciser le lot ');
      expect(change.status, ReturnStatus.correction);
      expect(change.note, 'Préciser le lot');
    });

    test('seule une demande en attente peut être examinée', () {
      for (final s in ReturnStatus.values.where((s) => s != ReturnStatus.pending)) {
        expect(
          () => decideReview(_request(s), ReviewDecision.approve, by: 'F'),
          throwsA(isA<ReviewException>()),
          reason: s.name,
        );
      }
    });

    test("le changement est ajouté à l'historique", () {
      final r = _request(ReturnStatus.pending);
      final change = decideReview(r, ReviewDecision.reject, by: 'F', note: 'Hors délai');
      final updated = r.applying(change);
      expect(updated.status, ReturnStatus.rejected);
      expect(updated.supplierNote, 'Hors délai');
      expect(updated.history.last, same(change));
    });
  });

  group('Tri des demandes', () {
    test('le fournisseur voit les demandes en attente en premier', () {
      final old = _request(ReturnStatus.pending);
      final recentApproved = ReturnRequest(
        id: 'r2', ref: 'RET-0002', storeId: 's1', storeName: 'M', createdBy: 'u',
        createdAt: DateTime(2026, 11, 11), status: ReturnStatus.approved,
        items: const [], parcels: 1,
      );
      expect(sortForReview([recentApproved, old]).first.id, 'r1');
      expect(sortNewestFirst([old, recentApproved]).first.id, 'r2');
    });
  });

  group('Création de compte (US19)', () {
    test('un compte Magasin doit être lié à un magasin', () {
      const input = NewUserInput(
          name: 'M', email: 'm@x.tn', password: 'secret1', role: UserRole.store);
      expect(input.validate().join(), contains('lié à un magasin'));
    });

    test('e-mail valide et mot de passe de 6 caractères', () {
      const input = NewUserInput(
          name: '', email: 'pas-un-email', password: '123', role: UserRole.driver);
      expect(input.validate(), hasLength(3));
    });
  });

  group('Garde de rôle (US02)', () {
    const store = AppUser(
        id: 'u', name: 'M', email: 'm@x.tn', role: UserRole.store, storeId: 's');

    test('un visiteur non connecté est envoyé vers la connexion', () {
      expect(roleRedirect(null, '/magasin'), '/login');
      expect(roleRedirect(null, '/login'), isNull);
      expect(roleRedirect(null, '/login/mot-de-passe'), isNull);
    });

    test("un utilisateur connecté arrive dans l'espace de son rôle", () {
      expect(roleRedirect(store, '/login'), '/magasin');
      expect(roleRedirect(store, '/login/mot-de-passe'), '/magasin');
      expect(roleRedirect(store, '/magasin/nouvelle'), isNull);
    });

    test("un utilisateur ne peut pas ouvrir l'espace d'un autre rôle", () {
      expect(roleRedirect(store, '/fournisseur'), '/magasin');
      expect(roleRedirect(store, '/admin/nouveau'), '/magasin');
      expect(roleRedirect(store, '/magasinier'), '/magasin');
    });
  });

  group('Transitions de statut (US07)', () {
    test('« À corriger » → « En attente » après correction', () {
      final r = _request(ReturnStatus.correction);
      final change = decideResubmission(r, draftFrom(r), by: 'Magasin test');
      expect(change.status, ReturnStatus.pending);
      final updated =
          r.resubmitting(items: r.items, parcels: 3, comment: null, change: change);
      expect(updated.status, ReturnStatus.pending);
      expect(updated.parcels, 3);
      expect(updated.history.last, change);
    });

    test('seules les demandes « À corriger » sont modifiables', () {
      for (final s in ReturnStatus.values) {
        expect(s.canBeEdited, s == ReturnStatus.correction, reason: s.name);
        if (s == ReturnStatus.correction) continue;
        expect(() => decideResubmission(_request(s), draftFrom(_request(s)), by: 'x'),
            throwsA(isA<ReturnValidationException>()),
            reason: s.name);
      }
    });

    test('une correction invalide est refusée', () {
      expect(
          () => decideResubmission(_request(ReturnStatus.correction),
              const ReturnDraft(items: [], parcels: 0), by: 'x'),
          throwsA(isA<ReturnValidationException>()));
    });
  });

  group('Modification de compte (US20)', () {
    const admin =
        AppUser(id: 'a', name: 'Admin', email: 'a@x.tn', role: UserRole.admin);
    const driver =
        AppUser(id: 'd', name: 'Karim', email: 'd@x.tn', role: UserRole.driver);

    test("l'administrateur ne peut pas se désactiver lui-même", () {
      const update = UserUpdate(role: UserRole.admin, active: false);
      expect(update.validate(target: admin, admin: admin).join(),
          contains('désactiver votre propre compte'));
    });

    test("l'administrateur ne peut pas changer son propre rôle", () {
      const update = UserUpdate(role: UserRole.driver, active: true);
      expect(update.validate(target: admin, admin: admin), isNotEmpty);
    });

    test('désactiver un autre compte et changer son rôle', () {
      const update =
          UserUpdate(role: UserRole.store, storeId: 'store-gabes', active: false);
      expect(update.validate(target: driver, admin: admin), isEmpty);
      final updated = update.applyTo(driver);
      expect(updated.role, UserRole.store);
      expect(updated.storeId, 'store-gabes');
      expect(updated.active, isFalse);
    });

    test('un compte Magasin doit garder un magasin', () {
      const update = UserUpdate(role: UserRole.store, active: true);
      expect(update.validate(target: driver, admin: admin), isNotEmpty);
    });
  });

  group('Ressources de planification (US21)', () {
    test('un véhicule a une immatriculation et une capacité', () {
      const ok = Vehicle(id: '', plate: '214 TU 5871', label: 'Fourgon', capacityParcels: 8);
      expect(ok.validate(), isEmpty);
      const bad = Vehicle(id: '', plate: ' ', label: '', capacityParcels: 0);
      expect(bad.validate(), hasLength(2));
    });

    test('un magasin a une adresse, une zone et des coordonnées GPS', () {
      const ok = Store(
          id: 's', name: 'Magasin', address: 'Gabès', lat: 33.88, lng: 10.09, zone: 'Gabès Ville');
      expect(validateStore(ok), isEmpty);
      const bad = Store(id: 's', name: '', address: '', lat: 120, lng: 10);
      expect(validateStore(bad), hasLength(4));
    });

    test('téléphone du chauffeur', () {
      expect(const DriverProfile(id: 'd', name: 'K', phone: '+216 98 123 456').validate(),
          isEmpty);
      expect(const DriverProfile(id: 'd', name: 'K', phone: 'abc').validate(), isNotEmpty);
    });
  });

  group('Regroupement par zone (US12)', () {
    ReturnRequest req(String id, String storeId, ReturnStatus status, int parcels) =>
        ReturnRequest(
          id: id, ref: id, storeId: storeId, storeName: storeId, createdBy: 'u',
          createdAt: DateTime(2026, 11, 20), status: status, items: const [],
          parcels: parcels,
        );
    const stores = {
      'a': Store(id: 'a', name: 'A', address: '', lat: 0, lng: 0, zone: 'Nord'),
      'b': Store(id: 'b', name: 'B', address: '', lat: 0, lng: 0, zone: 'Nord'),
      'c': Store(id: 'c', name: 'C', address: '', lat: 0, lng: 0, zone: 'Sud'),
      'd': Store(id: 'd', name: 'D', address: '', lat: 0, lng: 0),
    };

    test('seules les demandes validées non planifiées sont regroupées', () {
      final groups = groupByZone([
        req('1', 'a', ReturnStatus.approved, 2),
        req('2', 'b', ReturnStatus.approved, 3),
        req('3', 'c', ReturnStatus.approved, 1),
        req('4', 'c', ReturnStatus.planned, 9),
        req('5', 'a', ReturnStatus.pending, 9),
        req('6', 'd', ReturnStatus.approved, 1),
      ], stores);
      expect(groups.map((g) => g.zone), ['Nord', 'Sud', unknownZone]);
      final nord = groups.first;
      expect(nord.requests.map((r) => r.id), ['1', '2']);
      expect(nord.totalParcels, 5);
      expect(nord.storeCount, 2);
      expect(groups.last.totalParcels, 1);
    });
  });
}
