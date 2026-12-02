import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:retoulink/core/app_info.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/core/router/app_router.dart';
import 'package:retoulink/core/widgets/app_bottom_nav.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/auth/presentation/profile_screen.dart';
import 'package:retoulink/features/driver/domain/tour.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';
import 'package:retoulink/features/returns/domain/tracking.dart';

void main() {
  final now = DateTime(2026, 11, 27, 10);

  test('étape de suivi de chaque statut', () {
    expect(trackingStepOf(ReturnStatus.pending), TrackingStep.created);
    expect(trackingStepOf(ReturnStatus.approved), TrackingStep.reviewed);
    expect(trackingStepOf(ReturnStatus.correction), TrackingStep.reviewed);
    expect(trackingStepOf(ReturnStatus.rejected), TrackingStep.reviewed);
    expect(trackingStepOf(ReturnStatus.planned), TrackingStep.planned);
    expect(trackingStepOf(ReturnStatus.collected), TrackingStep.collected);
  });

  test('demandes en cours et récemment collectées (14 jours)', () {
    final db = DemoDatabase.seeded(now: now);
    final gabes = db.requests.values.where((r) => r.storeId == 'store-gabes').toList();
    expect(inProgressRequests(gabes).map((r) => r.ref).toSet(),
        {'RET-0125', 'RET-0141', 'RET-0146', 'RET-0148'});
    // Mise à jour la plus récente d'abord : RET-0125 planifiée hier à 16 h,
    // puis RET-0148 créée hier à 9 h.
    expect(inProgressRequests(gabes).take(2).map((r) => r.ref), ['RET-0125', 'RET-0148']);
    expect(plannedCollectionInfo(db.requests['req-125']!), contains('Karim B.'));
    expect(plannedCollectionInfo(db.requests['req-141']!), isNull);

    ReturnRequest collectedAt(DateTime at) => db.requests['req-125']!.collected(
        StatusChange(status: ReturnStatus.collected, by: 'Karim B.', at: at));
    expect(
        recentlyCollected([collectedAt(now.subtract(const Duration(days: 3)))], now: now),
        hasLength(1));
    expect(
        recentlyCollected([collectedAt(now.subtract(const Duration(days: 20)))], now: now),
        isEmpty);
  });

  test('planning du chauffeur : à venir, puis terminées des 7 derniers jours', () {
    final db = DemoDatabase.seeded(now: now);
    final today = db.collections[demoTourId]!;
    final plan = driverPlanning(db.collections.values, 'u-driver', now: now);
    expect(plan.upcoming.map((c) => c.id), [demoTourId]);
    expect(plan.recent, isEmpty);
    expect(driverPlanning(db.collections.values, 'u-driver2', now: now).upcoming, isEmpty);

    final finished = [today.copyWith(status: CollectionStatus.done)];
    final done =
        driverPlanning(finished, 'u-driver', now: now.add(const Duration(days: 3)));
    expect(done.upcoming, isEmpty);
    expect(done.recent, hasLength(1));
    final old =
        driverPlanning(finished, 'u-driver', now: now.add(const Duration(days: 10)));
    expect(old.recent, isEmpty);
  });

  test('onglets : un par rôle, chacun avec sa route, autorisée par la garde', () {
    for (final role in UserRole.values) {
      final items = navItemsFor(role);
      // Le fournisseur a un 4e onglet « Statistiques » (US22).
      expect(items, hasLength(role == UserRole.supplier ? 4 : 3), reason: role.name);
      for (final item in items) {
        expect(item.path.startsWith(role.homePath), isTrue, reason: item.path);
      }
    }
    const store = AppUser(
        id: 'u', name: 'M', email: 'm@x.tn', role: UserRole.store, storeId: 's');
    const driver = AppUser(id: 'd', name: 'D', email: 'd@x.tn', role: UserRole.driver);
    expect(roleRedirect(store, '/magasin/suivi'), isNull);
    expect(roleRedirect(store, '/magasin/profil'), isNull);
    expect(roleRedirect(driver, '/chauffeur/planning'), isNull);
    expect(roleRedirect(driver, '/magasin/profil'), '/chauffeur');
    expect(initialsOf('Karim B.'), 'KB');
  });

  test('version affichée alignée sur pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync().replaceAll('\r\n', '\n');
    expect(pubspec, contains('\nversion: $appVersion+'));
  });
}
