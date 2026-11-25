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
    expect(_resultCount(tester), '4 demandes');

    await tester.tap(find.byKey(const Key('supplier_filter_planned')));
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
}
