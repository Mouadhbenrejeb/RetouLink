import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/planning/domain/collection.dart';

import '../support/app_harness.dart';

Future<DemoDatabase> _pumpWithPendingMission(WidgetTester tester) async {
  final db = await pumpDemoApp(tester);
  db.collections[demoTourId] =
      db.collections[demoTourId]!.copyWith(driverResponse: DriverResponse.pending);
  db.notify();
  await tester.pumpAndSettle();
  return db;
}

void main() {
  testWidgets('chauffeur : glisser pour accepter la mission, puis itinéraire', (tester) async {
    final db = await _pumpWithPendingMission(tester);
    await loginAs(tester, 'chauffeur@retoulink.tn');

    expect(find.byKey(const Key('mission_offer')), findsOneWidget);
    expect(find.text('Nouvelle mission'), findsOneWidget);
    // Pas d'action sur les arrêts tant que la mission n'est pas acceptée.
    expect(find.byKey(const Key('stop_arrive_1')), findsNothing);

    await tester.drag(find.byKey(const Key('mission_accept')), const Offset(1200, 0));
    await tester.pumpAndSettle();

    expect(db.collections[demoTourId]!.driverResponse, DriverResponse.accepted);
    expect(find.byKey(const Key('mission_offer')), findsNothing);
    expect(find.byKey(const Key('tour_day')), findsOneWidget);
    expect(find.byKey(const Key('navigate_next')), findsOneWidget);
    expect(find.byKey(const Key('navigate_tour')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('stop_arrive_1')), 200);
    expect(find.byKey(const Key('stop_arrive_1')), findsOneWidget);
    expect(
        db.notifications.values
            .where((n) => n.userId == 'u-supplier' && n.title.contains('a accepté')),
        hasLength(1));
  });

  testWidgets('chauffeur : refuser avec un motif, la logistique peut réattribuer',
      (tester) async {
    final db = await _pumpWithPendingMission(tester);
    await loginAs(tester, 'chauffeur@retoulink.tn');

    await tester.tap(find.byKey(const Key('mission_refuse')));
    await tester.pumpAndSettle();
    // Sans motif : refusé.
    await tester.tap(find.byKey(const Key('refuse_confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('refuse_error')), findsOneWidget);
    await tester.tap(find.byKey(const Key('refuse_reason_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('refuse_confirm')));
    await tester.pumpAndSettle();

    final c = db.collections[demoTourId]!;
    expect(c.driverResponse, DriverResponse.refused);
    expect(c.refuseReason, 'Véhicule en panne');
    expect(find.byKey(const Key('driver_empty')), findsOneWidget);
    expect(
        db.notifications.values
            .where((n) => n.userId == 'u-supplier' && n.title.contains('a refusé')),
        hasLength(1));
  });
}
