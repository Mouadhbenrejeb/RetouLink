import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/app.dart';
import 'package:retoulink/core/demo/demo_database.dart';

import '../support/app_harness.dart';

/// Recette (T17) : écrans du Sprint 3 sur un téléphone de 360 × 780 dp,
/// sans débordement, avec des cibles tactiles d'au moins 48 dp.
Future<DemoDatabase> _pumpPhone(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final db = DemoDatabase.seeded();
  await tester.pumpWidget(
      ProviderScope(overrides: testOverrides(db), child: const RetouLinkApp()));
  await tester.pumpAndSettle();
  return db;
}

Future<void> _login(WidgetTester tester, String email) async {
  await tester.enterText(find.byKey(const Key('login_email')), email);
  await tester.enterText(find.byKey(const Key('login_password')), demoPassword);
  await tester.ensureVisible(find.byKey(const Key('login_submit')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('login_submit')));
  await tester.pumpAndSettle();
}

/// Fait défiler la liste par sa position de défilement plutôt qu'en
/// glissant : un glissement peut tomber sur la carte (qui se déplace au lieu
/// de la liste), selon la hauteur de l'en-tête, qui dépend de la date du jour.
Future<void> _scrollBelowMap(WidgetTester tester, Finder target) async {
  final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
  for (var i = 0; i < 20 && target.evaluate().isEmpty; i++) {
    position.jumpTo((position.pixels + 200).clamp(0, position.maxScrollExtent));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('téléphone : tournée du chauffeur lisible et accessible (T17)', (tester) async {
    await _pumpPhone(tester);
    await _login(tester, 'chauffeur@retoulink.tn');
    expect(pageTitle(tester), 'Ma tournée');
    await _scrollBelowMap(tester, find.byKey(const Key('stop_arrive_1')));
    for (final key in ['stop_arrive_1', 'stop_problem_1']) {
      final size = tester.getSize(find.byKey(Key(key)));
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }
    expect(tester.getSize(find.byKey(const Key('notifications_bell'))).width,
        greaterThanOrEqualTo(48));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // Problème depuis un téléphone : la boîte de dialogue tient à l'écran.
    await tester.ensureVisible(find.byKey(const Key('stop_problem_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stop_problem_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('problem_comment')), findsOneWidget);
    await tester.tap(find.byKey(const Key('problem_cancel')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('téléphone : filtres du fournisseur et centre de notifications (T17)',
      (tester) async {
    await _pumpPhone(tester);
    await _login(tester, 'fournisseur@retoulink.tn');
    expect(find.byKey(const Key('result_count')), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.tap(find.byKey(const Key('notifications_bell')));
    await tester.pumpAndSettle();
    expect(find.text('Aucune notification'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
