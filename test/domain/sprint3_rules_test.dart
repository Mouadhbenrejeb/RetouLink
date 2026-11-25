import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/driver/domain/tour.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';
import 'package:retoulink/features/review/domain/request_filter.dart';

ReturnRequest _request(String id, String storeId, ReturnStatus status) => ReturnRequest(
      id: id,
      ref: 'RET-$id',
      storeId: storeId,
      storeName: storeId == 'a' ? 'Magasin A' : 'Magasin B',
      createdBy: 'u1',
      createdAt: DateTime(2026, 11, 10),
      status: status,
      items: const [
        ReturnItem(productName: 'Lait', quantity: 2, reason: ReturnReason.damaged),
      ],
      parcels: 1,
    );

void main() {
  group('Filtres du fournisseur (US11)', () {
    final requests = [
      _request('1', 'a', ReturnStatus.pending),
      _request('2', 'b', ReturnStatus.pending),
      _request('3', 'a', ReturnStatus.approved),
      _request('4', 'b', ReturnStatus.rejected),
      _request('5', 'a', ReturnStatus.collected),
    ];

    test('par défaut : demandes en attente de tous les magasins', () {
      const f = RequestFilter();
      expect(f.apply(requests).map((r) => r.id), ['1', '2']);
    });

    test('statut et magasin sont combinables', () {
      const f = RequestFilter(status: StatusFilter.toReview, storeId: 'a');
      expect(f.apply(requests).map((r) => r.id), ['1']);
      expect(f.withStatus(StatusFilter.all).apply(requests).map((r) => r.id),
          ['1', '3', '5']);
      expect(f.withStore(null).withStatus(StatusFilter.rejected).apply(requests).single.id,
          '4');
      expect(f.withStatus(StatusFilter.rejected).apply(requests), isEmpty);
    });

    test('compteur par statut pour le magasin choisi', () {
      const f = RequestFilter(storeId: 'b');
      expect(f.countFor(StatusFilter.toReview, requests), 1);
      expect(f.countFor(StatusFilter.all, requests), 2);
      expect(const RequestFilter().countFor(StatusFilter.toReview, requests), 2);
    });

    test('magasins proposés : sans doublon, triés par nom', () {
      expect(storeOptions(requests), [
        (id: 'a', name: 'Magasin A'),
        (id: 'b', name: 'Magasin B'),
      ]);
    });

    test('nombre de résultats affiché', () {
      expect(resultCountLabel(0), 'Aucune demande');
      expect(resultCountLabel(1), '1 demande');
      expect(resultCountLabel(5), '5 demandes');
    });
  });

  group('Ma tournée (US16)', () {
    final now = DateTime(2026, 12, 3, 7, 45);
    final seed = DemoDatabase.seeded(now: now).collections['col-today']!;
    Collection on(String id, DateTime day, {CollectionStatus? status, String? driver}) =>
        Collection.fromMap(
            id,
            {
              ...seed.toMap(),
              'day': '${day.year}-${day.month.toString().padLeft(2, '0')}-'
                  '${day.day.toString().padLeft(2, '0')}',
              'status': (status ?? CollectionStatus.accepted).name,
              'driverId': driver ?? 'u-driver',
            },
            createdAt: now);

    test('collecte de démo du jour : 4 arrêts ordonnés avec heure prévue', () {
      expect(isToday(seed, now), isTrue);
      expect(seed.driverId, 'u-driver');
      expect(seed.stops.map((s) => s.order), [1, 2, 3, 4]);
      expect(seed.stops.map((s) => s.plannedTime), ['08:30', '09:05', '09:45', '10:25']);
      expect(seed.stops.every((s) => s.status == StopStatus.toDo), isTrue);
      expect(seed.totalParcels, lessThanOrEqualTo(seed.vehicleCapacity));
    });

    test("aujourd'hui d'abord, puis à venir, puis en retard ; terminée du jour ensuite", () {
      final tour = driverTour([
        on('later', DateTime(2026, 12, 8)),
        on('late', DateTime(2026, 12, 1)),
        on('today', DateTime(2026, 12, 3), status: CollectionStatus.inProgress),
        on('soon', DateTime(2026, 12, 4)),
        on('done', DateTime(2026, 12, 3), status: CollectionStatus.done),
        on('other', DateTime(2026, 12, 3), driver: 'u-driver2'),
        on('cancelled', DateTime(2026, 12, 5), status: CollectionStatus.cancelled),
      ], 'u-driver', now: now);
      expect(tour.map((c) => c.id), ['today', 'done', 'soon', 'later', 'late']);
    });

    test('les états des arrêts sont relus depuis Firestore', () {
      final at = DateTime(2026, 12, 3, 8, 40);
      final stop = seed.stops.first.copyWith(status: StopStatus.problem, doneAt: at, comment: 'Fermé');
      final back = CollectionStop.fromMap(stop.toMap());
      expect(back.status, StopStatus.problem);
      expect(back.doneAt, at);
      expect(back.comment, 'Fermé');
      expect(back.requestedBy, 'u-store');
      expect(progressOf(seed.copyWith(stops: [stop, ...seed.stops.skip(1)])),
          (done: 1, total: 4, problems: 1));
    });
  });

  group("Mise à jour d'un arrêt (US17)", () {
    final now = DateTime(2026, 12, 3, 8, 30);
    late Collection tour;
    const driver = AppUser(
        id: 'u-driver', name: 'Karim B.', email: 'c@r.tn', role: UserRole.driver);
    setUp(() => tour = DemoDatabase.seeded(now: now).collections[demoTourId]!);

    test('arrivé puis collecté : demande « Collectée », collecte « En cours »', () {
      final a = decideStopUpdate(tour, 1, StopAction.arrive, driver: driver, at: now);
      expect(a.stop.status, StopStatus.arrived);
      expect(a.stop.arrivedAt, now);
      expect(a.collection.status, CollectionStatus.inProgress);
      expect(a.requestChange, isNull);
      final later = now.add(const Duration(minutes: 9));
      final c = decideStopUpdate(a.collection, 1, StopAction.collect, driver: driver, at: later);
      expect(c.stop.status, StopStatus.collected);
      expect(c.stop.doneAt, later);
      expect(c.requestChange!.status, ReturnStatus.collected);
      expect(c.requestChange!.by, 'Karim B.');
      expect(c.completed, isFalse);
    });

    test('collecter sans être arrivé est impossible', () {
      expect(() => decideStopUpdate(tour, 2, StopAction.collect, driver: driver),
          throwsA(isA<TourException>()));
    });

    test('un problème exige un commentaire', () {
      expect(() => decideStopUpdate(tour, 2, StopAction.problem, driver: driver, comment: ' '),
          throwsA(isA<TourException>()));
      final u = decideStopUpdate(tour, 2, StopAction.problem,
          driver: driver, comment: ' Magasin fermé ');
      expect(u.stop.status, StopStatus.problem);
      expect(u.stop.comment, 'Magasin fermé');
      expect(u.requestChange, isNull);
      // Un arrêt en problème est définitif.
      expect(() => decideStopUpdate(u.collection, 2, StopAction.arrive, driver: driver),
          throwsA(isA<TourException>()));
    });

    test('seul le chauffeur de la collecte peut la mettre à jour', () {
      const other = AppUser(
          id: 'u-driver2', name: 'Sami', email: 's@r.tn', role: UserRole.driver);
      const supplier = AppUser(
          id: 'u-driver', name: 'X', email: 'x@r.tn', role: UserRole.supplier);
      for (final u in [other, supplier]) {
        expect(() => decideStopUpdate(tour, 1, StopAction.arrive, driver: u),
            throwsA(isA<TourException>()));
      }
    });

    test('tous les arrêts collectés ou en problème : collecte « Terminée »', () {
      var c = tour;
      StopUpdate? last;
      for (final s in tour.stops) {
        c = decideStopUpdate(c, s.order, StopAction.arrive, driver: driver, at: now).collection;
        last = s.order == 3
            ? decideStopUpdate(c, s.order, StopAction.problem,
                driver: driver, comment: 'Colis non prêts', at: now)
            : decideStopUpdate(c, s.order, StopAction.collect, driver: driver, at: now);
        c = last.collection;
      }
      expect(last!.completed, isTrue);
      expect(c.status, CollectionStatus.done);
      expect(c.completedAt, now);
      expect(progressOf(c), (done: 4, total: 4, problems: 1));
      // Collecte terminée : plus aucune modification.
      expect(() => decideStopUpdate(c, 1, StopAction.arrive, driver: driver),
          throwsA(isA<TourException>()));
    });

    test('actions proposées selon l\'état de l\'arrêt', () {
      expect(availableActions(StopStatus.toDo), [StopAction.arrive, StopAction.problem]);
      expect(availableActions(StopStatus.arrived), [StopAction.collect, StopAction.problem]);
      expect(availableActions(StopStatus.collected), isEmpty);
      expect(availableActions(StopStatus.problem), isEmpty);
    });

    test('seule une demande planifiée peut être collectée', () {
      expect(ReturnStatus.planned.canBeCollected, isTrue);
      expect(ReturnStatus.approved.canBeCollected, isFalse);
    });
  });
}
