import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';

import '../support/app_harness.dart';

Future<void> _chooseStore(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const Key('supplier_store_filter')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

String? _resultCount(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('result_count'))).data;

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _logout(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Se déconnecter'));
  await tester.pumpAndSettle();
}

String? _text(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data;

/// Écran très haut : toute la tournée est construite sans défilement.
Future<void> _tall(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1290, 12000);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('fournisseur : filtres statut + magasin combinés (US11)', (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    expect(_resultCount(tester), '2 demandes');

    await _chooseStore(tester, 'Magasin Gabès Centre');
    expect(_resultCount(tester), '1 demande');
    expect(find.byKey(const Key('request_RET-0148')), findsOneWidget);
    expect(find.byKey(const Key('request_RET-0145')), findsNothing);

    await tester.tap(find.byKey(const Key('supplier_filter_all')));
    await tester.pumpAndSettle();
    expect(_resultCount(tester), '5 demandes');

    await tester.tap(find.byKey(const Key('supplier_filter_collected')));
    await tester.pumpAndSettle();
    expect(_resultCount(tester), 'Aucune demande');
    expect(find.text('Aucune demande ne correspond à ces filtres.'), findsOneWidget);

    await _chooseStore(tester, 'Magasin Médenine Nord');
    await tester.tap(find.byKey(const Key('supplier_filter_approved')));
    await tester.pumpAndSettle();
    expect(_resultCount(tester), '1 demande');
    expect(find.byKey(const Key('request_RET-0142')), findsOneWidget);

    await _chooseStore(tester, 'Tous les magasins');
    expect(_resultCount(tester), '7 demandes');
  });

  testWidgets('chauffeur : tournée du jour, arrêts ordonnés et carte (US16)',
      (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'chauffeur@retoulink.tn');
    await _tall(tester);
    expect(pageTitle(tester), 'Ma tournée');
    expect(find.byKey(const Key('tour_day')), findsOneWidget);
    expect(find.text("Aujourd'hui"), findsOneWidget);
    // Arrêts dans l'ordre avec l'heure prévue, le magasin et son adresse.
    for (final (order, time) in [(1, '08:30'), (2, '09:05'), (3, '09:45'), (4, '10:25')]) {
      expect(tester.widget<Text>(find.byKey(Key('stop_time_$order'))).data, time);
    }
    final y1 = tester.getTopLeft(find.byKey(const Key('stop_1'))).dy;
    final y4 = tester.getTopLeft(find.byKey(const Key('stop_4'))).dy;
    expect(y1, lessThan(y4));
    expect(find.text('Magasin Chenini'), findsOneWidget);
    expect(find.text('Route de Chenini, Gabès'), findsOneWidget);
    expect(find.text('RET-0127 · 3 colis'), findsOneWidget);
    // Trajet : dépôt + 4 arrêts numérotés sur la carte CARTO.
    expect(find.byKey(const Key('route_map')), findsOneWidget);
    expect(find.byKey(const Key('map_depot')), findsOneWidget);
    expect(find.byKey(const Key('map_stop_4')), findsOneWidget);
    expect(find.text('0 / 4 arrêts terminés'), findsOneWidget);
  });

  testWidgets('chauffeur sans collecte : état vide (US16)', (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'chauffeur2@retoulink.tn');
    expect(find.byKey(const Key('driver_empty')), findsOneWidget);
    expect(find.text('Aucune collecte attribuée'), findsOneWidget);
  });

  testWidgets('chauffeur : arrivé, collecté, problème avec commentaire (US17)',
      (tester) async {
    final db = await pumpDemoApp(tester);
    await loginAs(tester, 'chauffeur@retoulink.tn');
    await _tall(tester);

    // Arrêt 1 : « Je suis arrivé » puis « Collecté ».
    await _tap(tester, 'stop_arrive_1');
    expect(find.byKey(const Key('stop_collect_1')), findsOneWidget);
    expect(_text(tester, 'stop_done_1'), startsWith('Arrivé à '));
    await _tap(tester, 'stop_collect_1');
    expect(find.byKey(const Key('stop_collect_1')), findsNothing);
    expect(_text(tester, 'stop_done_1'), startsWith('Collecté à '));
    expect(db.requests['req-125']!.status, ReturnStatus.collected);
    expect(db.collections[demoTourId]!.status, CollectionStatus.inProgress);
    expect(find.text('1 / 4 arrêts terminés'), findsOneWidget);

    // Arrêt 2 : problème sans commentaire refusé, puis avec commentaire.
    await _tap(tester, 'stop_problem_2');
    await tester.tap(find.byKey(const Key('problem_confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('problem_error')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('problem_comment')), 'Magasin fermé');
    await tester.tap(find.byKey(const Key('problem_confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Problème : Magasin fermé'), findsOneWidget);
    expect(db.requests['req-126']!.status, ReturnStatus.planned);

    // Arrêts 3 et 4 : la tournée se termine.
    for (final order in [3, 4]) {
      await _tap(tester, 'stop_arrive_$order');
      await _tap(tester, 'stop_collect_$order');
    }
    expect(db.collections[demoTourId]!.status, CollectionStatus.done);
    expect(find.text('Terminée'), findsOneWidget);
    expect(find.text('4 / 4 arrêts terminés'), findsOneWidget);
    await _logout(tester);

    // Magasin : la demande est « Collectée », avec l'heure, dans l'historique.
    await loginAs(tester, 'magasin@retoulink.tn');
    await tester.scrollUntilVisible(find.byKey(const Key('store_request_RET-0125')), 200);
    await tester.tap(find.byKey(const Key('store_request_RET-0125')));
    await tester.pumpAndSettle();
    expect(find.text('Collectée'), findsWidgets);
    expect(find.byKey(const Key('history_3')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Karim B. · ')), findsOneWidget);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await _logout(tester);

    // Fournisseur : avancement visible dans l'onglet Collectes.
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await tester.tap(find.text('Collectes'));
    await tester.pumpAndSettle();
    await _tap(tester, 'collection_$demoTourId');
    expect(find.text('4 / 4 arrêts terminés'), findsOneWidget);
    expect(find.text('Problème'), findsOneWidget);
    expect(find.text('Collecté'), findsNWidgets(3));
  });

  testWidgets('fournisseur : avancement de la tournée en temps réel (US17)',
      (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await tester.tap(find.text('Collectes'));
    await tester.pumpAndSettle();
    expect(_text(tester, 'collection_progress_$demoTourId'), contains('0/4 arrêts'));
  });
}
