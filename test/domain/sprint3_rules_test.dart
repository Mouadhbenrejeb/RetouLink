import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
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

    test("aujourd'hui d'abord, puis à venir, puis en retard ; autres exclues", () {
      final tour = driverTour([
        on('later', DateTime(2026, 12, 8)),
        on('late', DateTime(2026, 12, 1)),
        on('today', DateTime(2026, 12, 3), status: CollectionStatus.inProgress),
        on('soon', DateTime(2026, 12, 4)),
        on('done', DateTime(2026, 12, 3), status: CollectionStatus.done),
        on('other', DateTime(2026, 12, 3), driver: 'u-driver2'),
        on('cancelled', DateTime(2026, 12, 5), status: CollectionStatus.cancelled),
      ], 'u-driver', now: now);
      expect(tour.map((c) => c.id), ['today', 'soon', 'later', 'late']);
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
}
