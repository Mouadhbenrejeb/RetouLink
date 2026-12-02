import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:retoulink/core/app_info.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';
import 'package:retoulink/features/returns/domain/tracking.dart';

import '../support/app_harness.dart';

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(Key('nav_$label')));
  await tester.pumpAndSettle();
}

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

int _selectedTab(WidgetTester tester) =>
    tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

Finder _inside(String parent, Finder child) =>
    find.descendant(of: find.byKey(Key(parent)), matching: child);

void main() {
  group('Magasin › Suivi', () {
    testWidgets('demandes en cours avec le suivi des étapes, puis détail',
        (tester) async {
      await pumpDemoApp(tester);
      await loginAs(tester, 'magasin@retoulink.tn');
      await _tab(tester, 'Suivi');
      expect(pageTitle(tester), 'Suivi');
      expect(_selectedTab(tester), 1);

      // En cours : en attente, à corriger, validée, planifiée ; pas la refusée.
      for (final ref in ['RET-0148', 'RET-0146', 'RET-0141', 'RET-0125']) {
        expect(find.byKey(Key('tracking_$ref')), findsOneWidget, reason: ref);
        expect(find.byKey(Key('tracker_$ref')), findsOneWidget, reason: ref);
      }
      expect(find.byKey(const Key('tracking_RET-0132')), findsNothing);
      expect(find.byKey(const Key('tracking_empty')), findsNothing);

      // Étape courante de chaque demande.
      expect(_inside('tracker_RET-0148', find.byKey(const Key('step_current_created'))),
          findsOneWidget);
      expect(_inside('tracker_RET-0141', find.byKey(const Key('step_current_reviewed'))),
          findsOneWidget);
      expect(_inside('tracker_RET-0125', find.byKey(const Key('step_current_planned'))),
          findsOneWidget);
      // Correction signalée sur l'étape « Examinée ».
      expect(_inside('tracker_RET-0146', find.byKey(const Key('step_current_reviewed'))),
          findsOneWidget);
      expect(_inside('tracker_RET-0146', find.text('À corriger')), findsOneWidget);
      for (final step in TrackingStep.values) {
        expect(_inside('tracker_RET-0148', find.text(step.label)), findsOneWidget);
      }

      // Dernier changement (auteur, remarque) et informations de collecte.
      expect(_text(tester, 'tracking_last_RET-0146'), contains('Responsable logistique'));
      expect(_inside('tracking_RET-0146', find.textContaining('numéro de lot')),
          findsOneWidget);
      expect(_inside('tracking_collection_RET-0125', find.textContaining('Karim B.')),
          findsOneWidget);

      await _tap(tester, 'tracking_RET-0146');
      expect(find.text('RET-0146'), findsWidgets);
      expect(find.byKey(const Key('page_title')), findsNothing);
      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      expect(pageTitle(tester), 'Suivi');
    });

    testWidgets('« Récemment collectées » et état vide', (tester) async {
      final db = DemoDatabase.seeded();
      final now = DateTime.now();
      // RET-0125 collectée il y a 2 jours ; les autres demandes en cours
      // de Gabès Centre sont retirées.
      db.requests['req-125'] = db.requests['req-125']!.collected(StatusChange(
          status: ReturnStatus.collected,
          by: 'Karim B.',
          at: now.subtract(const Duration(days: 2)),
          note: '2 colis collectés'));
      db.requests.removeWhere((_, r) =>
          r.storeId == 'store-gabes' && inProgressStatuses.contains(r.status));
      await pumpDemoApp(tester, db: db);
      await loginAs(tester, 'magasin@retoulink.tn');
      await _tab(tester, 'Suivi');

      expect(find.byKey(const Key('tracking_empty')), findsOneWidget);
      expect(find.text('Aucune demande en cours'), findsOneWidget);
      expect(find.text('Récemment collectées'), findsOneWidget);
      expect(find.byKey(const Key('tracking_RET-0125')), findsOneWidget);
      expect(_inside('tracker_RET-0125', find.byKey(const Key('step_current_collected'))),
          findsOneWidget);
    });
  });

  group('Profil', () {
    testWidgets('magasin : identité, magasin, version et mot de passe', (tester) async {
      await pumpDemoApp(tester);
      await loginAs(tester, 'magasin@retoulink.tn');
      await _tab(tester, 'Profil');
      expect(pageTitle(tester), 'Profil');
      expect(_selectedTab(tester), 2);
      expect(_text(tester, 'profile_name'), 'Magasin Gabès Centre');
      expect(_text(tester, 'profile_initials'), 'MG');
      expect(_text(tester, 'profile_email'), 'magasin@retoulink.tn');
      expect(_inside('profile_role', find.text('Magasin')), findsOneWidget);
      expect(_inside('profile_store', find.text('Magasin Gabès Centre')), findsOneWidget);
      expect(_inside('profile_version', find.textContaining(appVersion)), findsOneWidget);

      expect(find.byKey(const Key('profile_reset_done')), findsNothing);
      await _tap(tester, 'profile_reset');
      expect(find.byKey(const Key('profile_reset_done')), findsOneWidget);
      expect(find.textContaining('envoyé à magasin@retoulink.tn'), findsOneWidget);
    });

    testWidgets('fournisseur et chauffeur : rôle, barre du rôle, déconnexion',
        (tester) async {
      await pumpDemoApp(tester);
      await loginAs(tester, 'fournisseur@retoulink.tn');
      await _tab(tester, 'Profil');
      expect(pageTitle(tester), 'Profil');
      expect(_selectedTab(tester), 3); // après « Statistiques » (US22)
      expect(_text(tester, 'profile_email'), 'fournisseur@retoulink.tn');
      expect(_inside('profile_role', find.text('Fournisseur')), findsOneWidget);
      expect(find.byKey(const Key('profile_store')), findsNothing);
      expect(find.byKey(const Key('nav_Collectes')), findsOneWidget);
      await _logout(tester);

      await loginAs(tester, 'chauffeur@retoulink.tn');
      await _tab(tester, 'Profil');
      expect(_selectedTab(tester), 2);
      expect(_text(tester, 'profile_name'), 'Karim B.');
      expect(_text(tester, 'profile_initials'), 'KB');
      expect(_inside('profile_role', find.text('Chauffeur')), findsOneWidget);
      expect(find.byKey(const Key('nav_Planning')), findsOneWidget);

      await _tap(tester, 'profile_logout');
      expect(find.byKey(const Key('login_email')), findsOneWidget);
    });
  });

  group('Chauffeur › Planning', () {
    testWidgets('liste la collecte du jour et ouvre la tournée', (tester) async {
      await pumpDemoApp(tester);
      await loginAs(tester, 'chauffeur@retoulink.tn');
      await _tab(tester, 'Planning');
      expect(pageTitle(tester), 'Planning');
      expect(_selectedTab(tester), 1);
      expect(find.byKey(const Key('planning_$demoTourId')), findsOneWidget);
      expect(_text(tester, 'planning_counts_$demoTourId'), '4 arrêts · 8 colis');
      expect(_inside('planning_$demoTourId', find.text('Planifiée')), findsOneWidget);
      expect(find.textContaining("Aujourd'hui · "), findsOneWidget);

      await _tap(tester, 'planning_$demoTourId');
      expect(pageTitle(tester), 'Ma tournée');
      expect(find.text("Aujourd'hui"), findsOneWidget);
    });

    testWidgets('une collecte à venir ouvre la tournée sur cette collecte',
        (tester) async {
      final db = DemoDatabase.seeded();
      final today = db.collections[demoTourId]!;
      final tomorrow = today.date.add(const Duration(days: 1));
      db.collections['col-demain'] = Collection(
        id: 'col-demain',
        zone: 'Zone de test',
        date: DateTime(tomorrow.year, tomorrow.month, tomorrow.day),
        driverId: today.driverId,
        driverName: today.driverName,
        vehicleId: today.vehicleId,
        vehiclePlate: today.vehiclePlate,
        vehicleCapacity: today.vehicleCapacity,
        status: CollectionStatus.accepted,
        stops: [today.stops.first],
        distanceKm: 12,
        durationMin: 40,
        source: today.source,
        depot: today.depot,
        createdBy: today.createdBy,
        createdAt: today.createdAt,
      );
      await pumpDemoApp(tester, db: db);
      await loginAs(tester, 'chauffeur@retoulink.tn');
      await _tab(tester, 'Planning');

      // Ordre chronologique : aujourd'hui puis demain.
      final first = tester.getTopLeft(find.byKey(const Key('planning_$demoTourId'))).dy;
      final second = tester.getTopLeft(find.byKey(const Key('planning_col-demain'))).dy;
      expect(first, lessThan(second));
      expect(find.textContaining('Demain · '), findsOneWidget);

      await _tap(tester, 'planning_col-demain');
      expect(pageTitle(tester), 'Ma tournée');
      expect(find.text('Prochaine collecte'), findsOneWidget);
      expect(find.text('Zone de test · ${today.vehiclePlate}'), findsOneWidget);
    });

    testWidgets('état vide pour un chauffeur sans collecte', (tester) async {
      await pumpDemoApp(tester);
      await loginAs(tester, 'chauffeur2@retoulink.tn');
      await _tab(tester, 'Planning');
      expect(find.byKey(const Key('planning_empty')), findsOneWidget);
    });
  });

  testWidgets('aucun onglet n’affiche « prochain sprint »', (tester) async {
    await pumpDemoApp(tester);
    const tabs = {
      'magasin@retoulink.tn': {
        'Retours': 'Mes retours',
        'Suivi': 'Suivi',
        'Profil': 'Profil',
      },
      'fournisseur@retoulink.tn': {
        'Demandes': 'Demandes',
        'Collectes': 'Collectes',
        'Statistiques': 'Statistiques',
        'Profil': 'Profil',
      },
      'chauffeur@retoulink.tn': {
        'Tournée': 'Ma tournée',
        'Planning': 'Planning',
        'Profil': 'Profil',
      },
      'admin@retoulink.tn': {
        'Utilisateurs': 'Utilisateurs',
        'Flotte': 'Flotte',
        'Magasins': 'Magasins',
      },
    };
    for (final MapEntry(key: email, value: pages) in tabs.entries) {
      await loginAs(tester, email);
      // Chaque onglet, puis retour au premier.
      for (final label in [...pages.keys.skip(1), pages.keys.first]) {
        await _tab(tester, label);
        expect(pageTitle(tester), pages[label], reason: '$email › $label');
        expect(find.textContaining('prochain sprint'), findsNothing,
            reason: '$email › $label');
      }
      await _logout(tester);
    }
  });
}
