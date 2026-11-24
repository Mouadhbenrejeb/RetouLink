import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/auth/data/demo_auth_repository.dart';
import 'package:retoulink/features/auth/domain/auth_repository.dart';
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
}
