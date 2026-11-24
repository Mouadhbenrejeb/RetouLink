import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/auth/data/demo_auth_repository.dart';
import 'package:retoulink/features/auth/domain/auth_repository.dart';

void main() {
  late DemoDatabase db;
  late DemoAuthRepository auth;

  setUp(() {
    db = DemoDatabase.seeded();
    auth = DemoAuthRepository(db);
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
}
