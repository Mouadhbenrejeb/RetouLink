import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/core/router/app_router.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/review/domain/return_stats.dart';

import '../support/app_harness.dart';

const _sections = ['status', 'reasons', 'stores', 'collections'];

/// Écran très haut : tout le tableau de bord est construit sans défilement.
Future<void> _tall(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1290, 12000);
  await tester.pumpAndSettle();
}

Future<void> _openStats(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav_Statistiques')));
  await tester.pumpAndSettle();
}

String? _value(WidgetTester tester, String kpi) =>
    tester.widget<Text>(find.byKey(Key('${kpi}_value'))).data;

Future<void> _period(WidgetTester tester, StatsPeriod p) async {
  await tester.tap(find.byKey(Key('stats_period_${p.name}')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('fournisseur : onglet Statistiques et ses sections (US22)', (tester) async {
    final db = await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await _tall(tester);
    expect(find.byKey(const Key('nav_Statistiques')), findsOneWidget);
    await _openStats(tester);

    expect(pageTitle(tester), 'Statistiques');
    for (final s in _sections) {
      expect(find.byKey(Key('stats_section_$s')), findsOneWidget, reason: s);
    }
    for (final k in ['kpi_requests', 'kpi_parcels', 'kpi_validation', 'kpi_delay']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    for (final title in [
      'Demandes par statut',
      'Motifs de retour',
      'Retours par magasin',
      'Collectes',
    ]) {
      expect(find.text(title), findsWidgets, reason: title);
    }
    // Valeurs en texte, pas seulement en couleur.
    expect(find.text('Date courte'), findsOneWidget);
    expect(find.text('Produit endommagé'), findsOneWidget);
    expect(find.text('Remplissage moyen'), findsOneWidget);
    expect(find.byKey(const Key('stats_empty')), findsNothing);

    // Par défaut : 30 jours, identique au calcul du domaine.
    final now = DateTime.now();
    int expected(StatsPeriod p) => computeReturnStats(
            db.requests.values, db.collections.values, period: p, now: now)
        .requests;
    expect(_value(tester, 'kpi_requests'), '${expected(StatsPeriod.days30)}');

    await _period(tester, StatsPeriod.days90);
    expect(_value(tester, 'kpi_requests'), '${expected(StatsPeriod.days90)}');
    await _period(tester, StatsPeriod.all);
    expect(_value(tester, 'kpi_requests'), '${expected(StatsPeriod.all)}');
    expect(find.text("Tout l'historique des demandes"), findsOneWidget);
    expect(expected(StatsPeriod.all), greaterThan(expected(StatsPeriod.days30)));
  });

  testWidgets('tableau de bord mis à jour en temps réel', (tester) async {
    final db = await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await _openStats(tester);
    final before = int.parse(_value(tester, 'kpi_requests')!);
    final model = db.requests['req-148']!;
    db.requests['req-999'] = model.applying(model.history.first);
    db.notify();
    await tester.pumpAndSettle();
    expect(_value(tester, 'kpi_requests'), '${before + 1}');
  });

  testWidgets('aucune donnée sur la période : état vide', (tester) async {
    final db = DemoDatabase.seeded();
    db.requests.clear();
    db.collections.clear();
    await pumpDemoApp(tester, db: db);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await _openStats(tester);
    expect(find.byKey(const Key('stats_empty')), findsOneWidget);
    expect(find.text('Aucune donnée sur la période'), findsOneWidget);
    expect(find.byKey(const Key('stats_section_status')), findsNothing);
  });

  testWidgets('4 onglets sur un téléphone de 360 dp, cibles de 48 dp', (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    tester.view.physicalSize = const Size(1080, 2340); // 360 × 780 dp
    await tester.pumpAndSettle();
    await _openStats(tester);
    expect(tester.takeException(), isNull);
    for (final label in ['Demandes', 'Collectes', 'Statistiques', 'Profil']) {
      final tab = find.byKey(Key('nav_$label'));
      expect(tab, findsOneWidget, reason: label);
      final size = tester.getSize(tab);
      expect(size.width, greaterThanOrEqualTo(48), reason: label);
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
      // Le libellé tient dans la largeur de son onglet.
      final text = tester.getSize(
          find.descendant(of: tab, matching: find.text(label)).last);
      expect(text.width, lessThanOrEqualTo(size.width), reason: label);
    }
    for (final p in StatsPeriod.values) {
      final size = tester.getSize(find.byKey(Key('stats_period_${p.name}')));
      expect(size.height, greaterThanOrEqualTo(48), reason: p.label);
    }
    await tester.tap(find.byKey(const Key('nav_Profil')));
    await tester.pumpAndSettle();
    expect(pageTitle(tester), 'Profil');
  });

  testWidgets('les autres rôles ne voient pas l\'onglet et ne peuvent pas ouvrir la route',
      (tester) async {
    await pumpDemoApp(tester);
    for (final (email, title) in const [
      ('magasin@retoulink.tn', 'Mes retours'),
      ('chauffeur@retoulink.tn', 'Ma tournée'),
      ('admin@retoulink.tn', 'Utilisateurs'),
    ]) {
      await loginAs(tester, email);
      expect(find.byKey(const Key('nav_Statistiques')), findsNothing, reason: email);
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .go('/fournisseur/statistiques');
      await tester.pumpAndSettle();
      expect(pageTitle(tester), title, reason: email);
      expect(find.byKey(const Key('stats_section_status')), findsNothing, reason: email);
      await tester.tap(find.byTooltip('Se déconnecter'));
      await tester.pumpAndSettle();
    }
  });

  test('garde de rôle : /fournisseur/statistiques réservé au fournisseur', () {
    for (final role in UserRole.values) {
      final user = AppUser(
          id: 'u', name: 'U', email: 'u@x.tn', role: role, storeId: 's');
      expect(roleRedirect(user, '/fournisseur/statistiques'),
          role == UserRole.supplier ? isNull : role.homePath,
          reason: role.name);
    }
    expect(roleRedirect(null, '/fournisseur/statistiques'), '/login');
  });
}
