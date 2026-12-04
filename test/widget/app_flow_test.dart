import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/widgets/brand.dart';
import 'package:retoulink/features/planning/domain/road_route.dart';
import 'package:retoulink/features/planning/presentation/route_map.dart';
import 'package:retoulink/app.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/core/providers.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';

Future<DemoDatabase> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1290, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final db = DemoDatabase.seeded();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...demoOverrides(db),
        mapTilesEnabledProvider.overrideWithValue(false),
        routingServiceProvider.overrideWithValue(const StraightLineRouting()),
        introEnabledProvider.overrideWithValue(false),
      ],
      child: const RetouLinkApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

String? _pageTitle(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('page_title'))).data;

Future<void> _login(WidgetTester tester, String email) async {
  await tester.enterText(find.byKey(const Key('login_email')), email);
  await tester.enterText(find.byKey(const Key('login_password')), demoPassword);
  await tester.tap(find.byKey(const Key('login_submit')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'connexion puis redirection vers l\'espace de chaque rôle (US01, US02)',
    (tester) async {
      await _pumpApp(tester);
      expect(find.text('Se connecter'), findsOneWidget);
      expect(find.textContaining('Mode démo'), findsOneWidget);

      const homes = {
        'magasin@retoulink.tn': 'Mes retours',
        'fournisseur@retoulink.tn': 'Demandes',
        'chauffeur@retoulink.tn': 'Ma tournée',
        'admin@retoulink.tn': 'Utilisateurs',
      };
      for (final MapEntry(key: email, value: title) in homes.entries) {
        await _login(tester, email);
        expect(_pageTitle(tester), title, reason: email);
        // Déconnexion (US03) : retour à l'écran de connexion.
        await tester.tap(find.byTooltip('Se déconnecter'));
        await tester.pumpAndSettle();
        expect(find.text('Se connecter'), findsOneWidget);
      }
    },
  );

  testWidgets('mauvais mot de passe : message d\'erreur', (tester) async {
    await _pumpApp(tester);
    await tester.enterText(
      find.byKey(const Key('login_email')),
      'magasin@retoulink.tn',
    );
    await tester.enterText(find.byKey(const Key('login_password')), 'faux');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou mot de passe incorrect.'), findsOneWidget);
  });

  testWidgets('le magasin crée une demande de retour (US05, US06)', (
    tester,
  ) async {
    final db = await _pumpApp(tester);
    await _login(tester, 'magasin@retoulink.tn');
    expect(find.text('RET-0148'), findsOneWidget);
    expect(find.textContaining('numéro de lot'), findsOneWidget);

    await tester.tap(find.byKey(const Key('new_request')));
    await tester.pumpAndSettle();

    // Envoi d'un formulaire vide : erreurs affichées.
    await tester.tap(find.byKey(const Key('submit_request')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('form_errors')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('item_name_0')),
      'Lait demi-écrémé 1 L',
    );
    await tester.tap(find.byKey(const Key('item_qty_plus_0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('item_qty_plus_0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('item_reason_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Produit endommagé').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('parcels')), '2');

    await tester.tap(find.byKey(const Key('submit_request')));
    await tester.pumpAndSettle();

    expect(find.text('Mes retours'), findsOneWidget);
    expect(find.text('RET-0149'), findsOneWidget);
    final created = db.requests.values.firstWhere((r) => r.ref == 'RET-0149');
    expect(created.status, ReturnStatus.pending);
    expect(created.items.single.quantity, 3);
    expect(created.items.single.reason, ReturnReason.damaged);
    expect(created.parcels, 2);
  });

  testWidgets('le fournisseur valide une demande (US09, US10)', (tester) async {
    final db = await _pumpApp(tester);
    await _login(tester, 'fournisseur@retoulink.tn');
    expect(find.text('À examiner · 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('request_RET-0148')));
    await tester.pumpAndSettle();
    expect(find.text('Yaourt nature 500 g'), findsOneWidget);

    // Refuser sans remarque est impossible.
    await tester.tap(find.byKey(const Key('reject')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('review_error')), findsOneWidget);
    expect(db.requests['req-148']!.status, ReturnStatus.pending);

    await tester.tap(find.byKey(const Key('approve')));
    await tester.pumpAndSettle();
    expect(db.requests['req-148']!.status, ReturnStatus.approved);
    expect(find.text('À examiner · 1'), findsOneWidget);
  });

  testWidgets("l'administrateur crée un compte Magasin (US19)", (tester) async {
    final db = await _pumpApp(tester);
    await _login(tester, 'admin@retoulink.tn');
    await tester.tap(find.byKey(const Key('new_user')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('user_name')), 'Gérant Mareth');
    await tester.enterText(
      find.byKey(const Key('user_email')),
      'mareth@retoulink.tn',
    );
    await tester.enterText(find.byKey(const Key('user_password')), 'mareth1');
    await tester.tap(find.byKey(const Key('user_store')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Magasin Mareth').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create_user')));
    await tester.pumpAndSettle();

    expect(_pageTitle(tester), 'Utilisateurs');
    expect(find.text('mareth@retoulink.tn'), findsOneWidget);
    expect(
      db.accounts.values.any((a) => a.user.storeId == 'store-mareth'),
      isTrue,
    );
  });

  testWidgets(
    'magasin : les filtres « En cours » / « Terminées » filtrent la liste',
    (tester) async {
      await _pumpApp(tester);
      await _login(tester, 'magasin@retoulink.tn');
      // « Toutes » par défaut.
      expect(find.text('RET-0148'), findsOneWidget);
      expect(find.text('RET-0132'), findsOneWidget);

      await tester.tap(find.byKey(const Key('store_filter_done')));
      await tester.pumpAndSettle();
      expect(find.text('RET-0132'), findsOneWidget); // refusée
      expect(find.text('RET-0148'), findsNothing);
      expect(find.text('RET-0146'), findsNothing);

      await tester.tap(find.byKey(const Key('store_filter_ongoing')));
      await tester.pumpAndSettle();
      expect(find.text('RET-0148'), findsOneWidget); // en attente
      expect(find.text('RET-0146'), findsOneWidget); // à corriger
      expect(find.text('RET-0141'), findsOneWidget); // validée
      expect(find.text('RET-0132'), findsNothing);
    },
  );

  testWidgets(
    'fournisseur : « À examiner » ne montre que les demandes en attente',
    (tester) async {
      await _pumpApp(tester);
      await _login(tester, 'fournisseur@retoulink.tn');
      expect(find.byKey(const Key('request_RET-0148')), findsOneWidget);
      expect(find.byKey(const Key('request_RET-0145')), findsOneWidget);
      expect(find.byKey(const Key('request_RET-0141')), findsNothing);
      expect(find.byKey(const Key('request_RET-0132')), findsNothing);

      await tester.tap(find.byKey(const Key('supplier_filter_approved')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('request_RET-0141')), findsOneWidget);
      expect(find.byKey(const Key('request_RET-0148')), findsNothing);

      await tester.tap(find.byKey(const Key('supplier_filter_all')));
      await tester.pumpAndSettle();
      for (final ref in [
        'RET-0148',
        'RET-0146',
        'RET-0145',
        'RET-0141',
        'RET-0132',
      ]) {
        await tester.scrollUntilVisible(find.byKey(Key('request_$ref')), 200);
        expect(find.byKey(Key('request_$ref')), findsOneWidget, reason: ref);
      }
    },
  );
}
