import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/driver/domain/tour.dart';
import 'package:retoulink/features/planning/data/demo_collections_repository.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/returns/data/demo_returns_repository.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';

void main() {
  late DemoDatabase db;
  late DemoCollectionsRepository collections;
  late DemoReturnsRepository returns;

  setUp(() {
    db = DemoDatabase.seeded();
    collections = DemoCollectionsRepository(db);
    returns = DemoReturnsRepository(db);
  });

  tearDown(() => db.dispose());

  group('Collectes du chauffeur (US16)', () {
    test('le chauffeur ne reçoit que ses collectes', () async {
      final mine = await collections.watchDriverCollections('u-driver').first;
      expect(mine.map((c) => c.id), [demoTourId]);
      expect(await collections.watchDriverCollections('u-driver2').first, isEmpty);
    });

    test('les demandes de la tournée de démo sont planifiées et rattachées', () {
      final tour = db.collections[demoTourId]!;
      for (final s in tour.stops) {
        final r = db.requests[s.requestId]!;
        expect(r.status.name, 'planned');
        expect(r.collectionId, demoTourId);
        expect(s.requestedBy, r.createdBy);
      }
    });
  });

  group('Avancement de la collecte (US17)', () {
    const driver = AppUser(
        id: 'u-driver', name: 'Karim B.', email: 'chauffeur@retoulink.tn', role: UserRole.driver);

    test('collecté : la demande passe « Collectée » avec une entrée d\'historique', () async {
      final watched = returns.watchRequest('req-125');
      await collections.updateStop(demoTourId, 1, StopAction.arrive, driver);
      final u = await collections.updateStop(demoTourId, 1, StopAction.collect, driver);
      expect(u.collection.status, CollectionStatus.inProgress);
      final r = (await watched.first)!;
      expect(r.status, ReturnStatus.collected);
      expect(r.history.last.status, ReturnStatus.collected);
      expect(r.history.last.by, 'Karim B.');
      expect(db.collections[demoTourId]!.stops.first.status, StopStatus.collected);
    });

    test('problème : la demande reste planifiée, commentaire enregistré', () async {
      await collections.updateStop(demoTourId, 2, StopAction.problem, driver,
          comment: 'Magasin fermé');
      expect(db.requests['req-126']!.status, ReturnStatus.planned);
      expect(db.collections[demoTourId]!.stops[1].comment, 'Magasin fermé');
    });

    test('dernier arrêt traité : collecte « Terminée »', () async {
      for (final order in [1, 2, 3, 4]) {
        await collections.updateStop(demoTourId, order, StopAction.arrive, driver);
        await collections.updateStop(demoTourId, order, StopAction.collect, driver);
      }
      final c = db.collections[demoTourId]!;
      expect(c.status, CollectionStatus.done);
      expect(c.completedAt, isNotNull);
      for (final s in c.stops) {
        expect(db.requests[s.requestId]!.status, ReturnStatus.collected);
      }
    });

    test('un autre chauffeur ne peut pas modifier la collecte', () {
      const other = AppUser(
          id: 'u-driver2', name: 'Sami', email: 'c2@retoulink.tn', role: UserRole.driver);
      expect(collections.updateStop(demoTourId, 1, StopAction.arrive, other),
          throwsA(isA<TourException>()));
    });
  });
}
