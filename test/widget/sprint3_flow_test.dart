import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Future<void> _chooseStore(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const Key('supplier_store_filter')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

String? _resultCount(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('result_count'))).data;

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
}
