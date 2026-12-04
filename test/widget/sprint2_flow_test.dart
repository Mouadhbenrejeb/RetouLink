import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/core/widgets/app_button.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/planning/domain/planning.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';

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

  testWidgets("magasin : détail et historique d'une demande (US08)", (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'magasin@retoulink.tn');
    await tester.tap(find.byKey(const Key('store_request_RET-0146')));
    await tester.pumpAndSettle();

    expect(find.text('RET-0146'), findsOneWidget);
    expect(find.text('Yaourt nature 500 g'), findsOneWidget);
    expect(find.text('Historique'), findsOneWidget);
    // Création puis demande de correction : date, auteur et remarque.
    expect(find.byKey(const Key('history_0')), findsOneWidget);
    expect(find.byKey(const Key('history_1')), findsOneWidget);
    expect(find.textContaining('Responsable logistique ·'), findsOneWidget);
    expect(find.textContaining('Magasin Gabès Centre ·'), findsOneWidget);
    expect(find.text('Merci de préciser le numéro de lot du yaourt nature 500 g.'),
        findsOneWidget);
  });

  testWidgets('magasin : corriger puis renvoyer une demande (US07)', (tester) async {
    final db = await pumpDemoApp(tester);
    await loginAs(tester, 'magasin@retoulink.tn');

    // Une demande validée n'est pas modifiable.
    await tester.tap(find.byKey(const Key('store_request_RET-0141')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit_request')), findsNothing);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('store_request_RET-0146')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit_request')));
    await tester.pumpAndSettle();
    expect(find.text('Corriger RET-0146'), findsOneWidget);
    expect(find.byKey(const Key('correction_note')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('item_ref_0')), 'Lot 2611-B');
    await tester.tap(find.byKey(const Key('submit_request')));
    await tester.pumpAndSettle();

    final r = db.requests['req-146']!;
    expect(r.status, ReturnStatus.pending);
    expect(r.items.single.productRef, 'Lot 2611-B');
    // Retour au détail : plus de bouton de correction, historique complété.
    expect(find.text('RET-0146'), findsOneWidget);
    expect(find.byKey(const Key('edit_request')), findsNothing);
    expect(find.text('Demande corrigée et renvoyée.'), findsOneWidget);
  });

  testWidgets("admin : changer le rôle, désactiver un compte, pas soi-même (US20)",
      (tester) async {
    final db = await pumpDemoApp(tester);
    await loginAs(tester, 'admin@retoulink.tn');

    // Son propre compte : interrupteur et rôles verrouillés.
    await tester.tap(find.byKey(const Key('user_admin@retoulink.tn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('self_warning')), findsOneWidget);
    final selfSwitch = tester.widget<SwitchListTile>(find.byKey(const Key('user_active')));
    expect(selfSwitch.onChanged, isNull);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('user_chauffeur@retoulink.tn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('user_active')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_user')));
    await tester.pumpAndSettle();
    expect(pageTitle(tester), 'Utilisateurs');
    expect(db.accounts['u-driver']!.user.active, isFalse);
    expect(find.text('chauffeur@retoulink.tn · désactivé'), findsOneWidget);

    // Laisser disparaître le message de confirmation.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    // Changement de rôle : Chauffeur → Fournisseur.
    await tester.tap(find.byKey(const Key('user_chauffeur@retoulink.tn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit_role_supplier')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_user')));
    await tester.pumpAndSettle();
    expect(db.accounts['u-driver']!.user.role, UserRole.supplier);

    // Le compte désactivé ne peut plus se connecter.
    await tester.tap(find.byTooltip('Se déconnecter'));
    await tester.pumpAndSettle();
    await loginAs(tester, 'chauffeur@retoulink.tn');
    expect(find.byKey(const Key('login_error')), findsOneWidget);
  });

  testWidgets('admin : véhicules et position des magasins (US21)', (tester) async {
    final db = await pumpDemoApp(tester);
    await loginAs(tester, 'admin@retoulink.tn');

    await tester.tap(find.text('Flotte'));
    await tester.pumpAndSettle();
    expect(pageTitle(tester), 'Flotte');
    expect(find.byKey(const Key('vehicle_198 TU 3302')), findsOneWidget);
    expect(find.text('Hichem Mansouri'), findsOneWidget);

    await tester.tap(find.byKey(const Key('new_vehicle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_vehicle')));
    await tester.pumpAndSettle();
    expect(find.text("L'immatriculation est obligatoire."), findsOneWidget);
    await tester.enterText(find.byKey(const Key('vehicle_plate')), '230 TU 7788');
    await tester.enterText(find.byKey(const Key('vehicle_label')), 'Fourgon Citroën Jumper');
    await tester.enterText(find.byKey(const Key('vehicle_capacity')), '12');
    await tester.tap(find.byKey(const Key('save_vehicle')));
    await tester.pumpAndSettle();
    expect(pageTitle(tester), 'Flotte');
    expect(find.byKey(const Key('vehicle_230 TU 7788')), findsOneWidget);
    expect(db.vehicles.values.any((v) => v.capacityParcels == 12), isTrue);

    // Disponibilité d'un chauffeur.
    await tester.tap(find.byKey(const Key('driver_available_u-driver2')));
    await tester.pumpAndSettle();
    expect(db.driverDetails['u-driver2']!.available, isFalse);

    await tester.tap(find.text('Magasins'));
    await tester.pumpAndSettle();
    expect(pageTitle(tester), 'Magasins');
    await tester.tap(find.byKey(const Key('store_store-elhamma')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('place_lat')), '33,8901');
    await tester.enterText(find.byKey(const Key('place_lng')), '9.7952');
    await tester.tap(find.byKey(const Key('save_place')));
    await tester.pumpAndSettle();
    expect(db.stores['store-elhamma']!.lat, 33.8901);
    expect(db.stores['store-elhamma']!.lng, 9.7952);
    expect(db.stores['store-elhamma']!.zone, 'El Hamma');
  });

  testWidgets('logistique : demandes validées regroupées par zone (US12)', (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await tester.tap(find.text('Collectes'));
    await tester.pumpAndSettle();
    expect(pageTitle(tester), 'Collectes');

    const expected = {
      'Mareth – Médenine': '9 colis',
      'Gabès Nord': '6 colis',
      'Gabès Ville': '5 colis',
      'El Hamma': '3 colis',
    };
    for (final MapEntry(key: zone, value: parcels) in expected.entries) {
      final pill = find.byKey(Key('zone_parcels_$zone'));
      await tester.scrollUntilVisible(pill, 200);
      expect(find.descendant(of: pill, matching: find.text(parcels)), findsOneWidget,
          reason: zone);
    }
    // Les demandes en attente ou refusées ne sont pas à planifier.
    expect(find.textContaining('RET-0148'), findsNothing);
    expect(find.textContaining('RET-0132'), findsNothing);
  });

  testWidgets('logistique : proposition de planification (US13)', (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await tester.tap(find.text('Collectes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan_Mareth – Médenine')));
    await tester.pumpAndSettle();

    // 9 colis : la fourgonnette (8) ne suffit pas, le Master (15) est retenu.
    expect(find.descendant(
            of: find.byKey(const Key('proposal_vehicle')),
            matching: find.text('198 TU 3302')),
        findsOneWidget);
    expect(find.text('9 / 15 colis · 60 %'), findsOneWidget);
    expect(find.descendant(
            of: find.byKey(const Key('proposal_driver')), matching: find.text('Karim B.')),
        findsOneWidget);
    expect(find.text('Heuristique locale'), findsOneWidget);
    // Mareth, plus proche du dépôt, avant Médenine.
    expect(find.descendant(
            of: find.byKey(const Key('stop_0')), matching: find.text('Magasin Mareth')),
        findsOneWidget);
    expect(find.descendant(
            of: find.byKey(const Key('stop_1')),
            matching: find.text('Magasin Médenine Nord')),
        findsOneWidget);
    expect(find.byKey(const Key('proposal_distance')), findsOneWidget);
    expect(find.byKey(const Key('proposal_duration')), findsOneWidget);
  });

  testWidgets('logistique : trajet sur la carte CARTO (US14)', (tester) async {
    await pumpDemoApp(tester);
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await tester.tap(find.text('Collectes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan_Gabès Nord')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('route_map')), findsOneWidget);
    expect(find.byKey(const Key('map_depot')), findsOneWidget);
    expect(find.byKey(const Key('map_stop_1')), findsOneWidget);
    expect(find.byKey(const Key('map_stop_2')), findsOneWidget);
    expect(find.byKey(const Key('map_stop_3')), findsNothing);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    // Distance et durée totales.
    expect(find.descendant(
            of: find.byKey(const Key('proposal_distance')),
            matching: find.textContaining('km')),
        findsOneWidget);
    expect(find.descendant(
            of: find.byKey(const Key('proposal_duration')),
            matching: find.textContaining('min')),
        findsOneWidget);
  });

  Future<void> openProposal(WidgetTester tester, String zone) async {
    await loginAs(tester, 'fournisseur@retoulink.tn');
    await tester.tap(find.text('Collectes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(Key('plan_$zone')), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('plan_$zone')));
    await tester.pumpAndSettle();
  }

  testWidgets('logistique : accepter la proposition (US15)', (tester) async {
    final db = await pumpDemoApp(tester);
    await openProposal(tester, 'Gabès Nord');
    await tester.tap(find.byKey(const Key('accept_proposal')));
    await tester.pumpAndSettle();

    expect(pageTitle(tester), 'Collectes');
    expect(db.collections, hasLength(2));
    expect(db.requests['req-135']!.status, ReturnStatus.planned);
    expect(db.requests['req-137']!.status, ReturnStatus.planned);
    expect(find.byKey(const Key('zone_Gabès Nord')), findsNothing);
    expect(find.text('Collectes planifiées'), findsOneWidget);

    // Détail de la collecte.
    await tester.tap(find.byKey(Key('collection_${db.collections.keys.singleWhere((k) => k != demoTourId)}')));
    await tester.pumpAndSettle();
    expect(find.text('Magasin Ghannouch'), findsOneWidget);
    expect(find.byKey(const Key('route_map')), findsOneWidget);
  });

  testWidgets('logistique : modifier véhicule et ordre, capacité vérifiée (US15)',
      (tester) async {
    final db = await pumpDemoApp(tester);
    await openProposal(tester, 'Mareth – Médenine');
    await tester.tap(find.byKey(const Key('modify_proposal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit_panel')), findsOneWidget);

    // Fourgonnette de 8 colis pour 9 colis : refus, bouton désactivé.
    await tester.tap(find.byKey(const Key('edit_vehicle')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('214 TU 5871 · 8 colis').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('proposal_errors')), findsOneWidget);
    expect(find.textContaining('Capacité dépassée'), findsOneWidget);
    final accept = tester.widget<AppButton>(find.byKey(const Key('accept_proposal')));
    expect(accept.onPressed, isNull);

    await tester.tap(find.byKey(const Key('edit_vehicle')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('225 TU 1046 · 30 colis').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('proposal_errors')), findsNothing);

    // Médenine en premier.
    await tester.scrollUntilVisible(find.byKey(const Key('stop_down_0')), 200);
    await tester.tap(find.byKey(const Key('stop_down_0')));
    await tester.pumpAndSettle();
    expect(find.descendant(
            of: find.byKey(const Key('stop_0')),
            matching: find.text('Magasin Médenine Nord')),
        findsOneWidget);
    expect(find.text('Modifiée par la logistique'), findsOneWidget);

    await tester.tap(find.byKey(const Key('accept_proposal')));
    await tester.pumpAndSettle();
    final c = db.collections.values.singleWhere((c) => c.id != demoTourId);
    expect(c.vehicleId, 'veh-isuzu');
    expect(c.source, PlanningSource.manual);
    expect(c.stops.first.storeName, 'Magasin Médenine Nord');
    expect(db.requests['req-139']!.status, ReturnStatus.planned);
  });

  testWidgets('logistique : refuser la proposition (US15)', (tester) async {
    final db = await pumpDemoApp(tester);
    await openProposal(tester, 'El Hamma');
    await tester.tap(find.byKey(const Key('refuse_proposal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_refuse')));
    await tester.pumpAndSettle();

    expect(pageTitle(tester), 'Collectes');
    expect(db.collections.keys, [demoTourId]);
    expect(db.requests['req-138']!.status, ReturnStatus.approved);
    await tester.scrollUntilVisible(find.byKey(const Key('zone_El Hamma')), 200);
    expect(find.byKey(const Key('zone_El Hamma')), findsOneWidget);
  });
}
