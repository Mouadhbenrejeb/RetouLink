import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';

Finder _badgeLabel(String label) =>
    find.descendant(of: find.byKey(const Key('notifications_badge')), matching: find.text(label));

Future<void> _openCenter(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('notifications_bell')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('magasin : cloche, centre de notifications, marquer comme lu (US18)',
      (tester) async {
    final db = await pumpDemoApp(tester);
    await loginAs(tester, 'magasin@retoulink.tn');
    expect(_badgeLabel('1'), findsOneWidget);
    expect(find.byTooltip('Notifications, 1 non lue'), findsOneWidget);

    await _openCenter(tester);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('RET-0146 : À corriger'), findsOneWidget);
    expect(find.text('RET-0141 : Validée'), findsOneWidget);

    // Ouvrir la notification : elle est lue et la demande s'affiche.
    await tester.tap(find.text('RET-0146 : À corriger'));
    await tester.pumpAndSettle();
    expect(find.text('Historique'), findsOneWidget);
    expect(db.notifications.values.every((n) => n.userId != 'u-store' || n.read), isTrue);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tout marquer comme lu'), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(pageTitle(tester), 'Mes retours');
    expect(_badgeLabel('1'), findsNothing);
    expect(find.byTooltip('Notifications'), findsOneWidget);
  });

  testWidgets('collecte : le magasin et la logistique sont notifiés (US17, US18)',
      (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'chauffeur@retoulink.tn');
    // Le chauffeur a reçu sa collecte : tout marquer comme lu.
    expect(_badgeLabel('1'), findsOneWidget);
    await _openCenter(tester);
    expect(find.text('Nouvelle collecte attribuée'), findsOneWidget);
    await tester.tap(find.byTooltip('Tout marquer comme lu'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tout marquer comme lu'), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(_badgeLabel('1'), findsNothing);

    await tester.tap(find.byKey(const Key('stop_arrive_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stop_collect_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Se déconnecter'));
    await tester.pumpAndSettle();

    await loginAs(tester, 'magasin@retoulink.tn');
    expect(_badgeLabel('2'), findsOneWidget);
    await _openCenter(tester);
    expect(find.text('RET-0125 : Collectée'), findsOneWidget);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Se déconnecter'));
    await tester.pumpAndSettle();

    await loginAs(tester, 'fournisseur@retoulink.tn');
    expect(_badgeLabel('1'), findsOneWidget);
    await _openCenter(tester);
    await tester.tap(find.text('Magasin Gabès Centre : colis collectés'));
    await tester.pumpAndSettle();
    // Ouvre la demande collectée.
    expect(find.text('RET-0125'), findsOneWidget);
  });
}
