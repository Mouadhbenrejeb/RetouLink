import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/planning/data/demo_collections_repository.dart';

void main() {
  late DemoDatabase db;
  late DemoCollectionsRepository collections;

  setUp(() {
    db = DemoDatabase.seeded();
    collections = DemoCollectionsRepository(db);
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
}
