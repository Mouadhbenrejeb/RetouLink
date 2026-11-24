import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('mot de passe oublié : confirmation neutre (US04)', (tester) async {
    await pumpDemoApp(tester);
    await tester.enterText(find.byKey(const Key('login_email')), 'inconnu@retoulink.tn');
    await tester.tap(find.byKey(const Key('forgot_password')));
    await tester.pumpAndSettle();
    expect(find.text('Mot de passe oublié'), findsOneWidget);

    // Adresse mal formée : message d'erreur.
    await tester.enterText(find.byKey(const Key('reset_email')), 'pas-un-email');
    await tester.tap(find.byKey(const Key('reset_submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reset_error')), findsOneWidget);

    // Compte inexistant : même confirmation que pour un compte existant.
    await tester.enterText(find.byKey(const Key('reset_email')), 'inconnu@retoulink.tn');
    await tester.tap(find.byKey(const Key('reset_submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reset_confirmation')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reset_back')));
    await tester.pumpAndSettle();
    expect(find.text('Se connecter'), findsOneWidget);
  });
}
