import 'package:flutter_test/flutter_test.dart';

import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';
import 'package:retoulink/features/review/domain/return_stats.dart';

/// Tableau de bord statistique des retours (US22).
void main() {
  final now = DateTime(2026, 12, 2, 12);
  DateTime ago(int days, [int hours = 0]) =>
      DateTime(2026, 12, 2 - days, 9).add(Duration(hours: hours));

  ReturnRequest request(
    String id, {
    required int daysAgo,
    String storeId = 's1',
    String? storeName,
    int parcels = 1,
    List<ReturnItem> items = const [
      ReturnItem(productName: 'P', quantity: 1, reason: ReturnReason.unsold),
    ],
    List<(ReturnStatus, int)> decisions = const [],
  }) {
    var r = ReturnRequest(
      id: id,
      ref: id,
      storeId: storeId,
      storeName: storeName ?? 'Magasin $storeId',
      createdBy: 'u',
      createdAt: ago(daysAgo),
      status: ReturnStatus.pending,
      items: items,
      parcels: parcels,
      history: [
        StatusChange(status: ReturnStatus.pending, by: 'M', at: ago(daysAgo)),
      ],
    );
    for (final (status, hours) in decisions) {
      r = r.applying(StatusChange(status: status, by: 'F', at: ago(daysAgo, hours)));
    }
    return r;
  }

  Collection collection(String id,
      {required int daysAgo, required int capacity, required List<StopStatus> stops}) {
    final tour = DemoDatabase.seeded(now: now).collections[demoTourId]!;
    return Collection(
      id: id,
      zone: 'Z',
      date: DateTime(2026, 12, 2 - daysAgo),
      driverId: 'd',
      driverName: 'D',
      vehicleId: 'v',
      vehiclePlate: 'P',
      vehicleCapacity: capacity,
      status: CollectionStatus.done,
      stops: [
        for (final (i, s) in stops.indexed)
          CollectionStop(
              order: i + 1,
              requestId: 'r$i',
              ref: 'R$i',
              storeId: 's',
              storeName: 'S',
              lat: 0,
              lng: 0,
              parcels: 2,
              plannedTime: '08:00',
              status: s),
      ],
      distanceKm: 10,
      durationMin: 60,
      source: tour.source,
      depot: tour.depot,
      createdBy: 'F',
      createdAt: DateTime(2026, 12, 2 - daysAgo - 1),
    );
  }

  group('Période', () {
    test('30 jours, 90 jours et Tout selon la date de création', () {
      final requests = [
        request('a', daysAgo: 1),
        request('b', daysAgo: 30),
        request('c', daysAgo: 31),
        request('d', daysAgo: 90),
        request('e', daysAgo: 400),
      ];
      int count(StatsPeriod p) =>
          computeReturnStats(requests, const [], period: p, now: now).requests;
      expect(count(StatsPeriod.days30), 2);
      expect(count(StatsPeriod.days90), 4);
      expect(count(StatsPeriod.all), 5);
      expect(StatsPeriod.all.startFrom(now), isNull);
      expect(StatsPeriod.days30.startFrom(now), DateTime(2026, 11, 2));
    });

    test('libellés des puces', () {
      expect(StatsPeriod.values.map((p) => p.label), ['30 jours', '90 jours', 'Tout']);
    });
  });

  group('Indicateurs', () {
    final requests = [
      request('p', daysAgo: 1, parcels: 2),
      request('v', daysAgo: 2, parcels: 3, decisions: [(ReturnStatus.approved, 6)]),
      request('pl', daysAgo: 3, parcels: 1, decisions: [
        (ReturnStatus.approved, 2),
        (ReturnStatus.planned, 30),
      ]),
      request('c', daysAgo: 4, parcels: 4, decisions: [
        (ReturnStatus.approved, 10),
        (ReturnStatus.planned, 20),
        (ReturnStatus.collected, 40),
      ]),
      request('r', daysAgo: 5, parcels: 5, decisions: [(ReturnStatus.rejected, 30)]),
      request('k', daysAgo: 6, parcels: 1, decisions: [(ReturnStatus.correction, 24)]),
    ];
    final stats =
        computeReturnStats(requests, const [], period: StatsPeriod.days30, now: now);

    test('demandes reçues et colis retournés (hors refusées)', () {
      expect(stats.requests, 6);
      expect(stats.parcels, 2 + 3 + 1 + 4 + 1);
    });

    test('taux de validation : validées + planifiées + collectées / examinées', () {
      // 3 validées sur 5 examinées (la demande en attente ne compte pas).
      expect(stats.validationRate, closeTo(0.6, 1e-9));
      expect(formatPercent(stats.validationRate!), '60 %');
    });

    test('délai moyen : de la création à la première décision', () {
      // 6 h, 2 h, 10 h, 30 h, 24 h → 72 h / 5.
      expect(stats.averageDecisionDelay, const Duration(minutes: 72 * 60 ~/ 5));
      expect(decisionDelayOf(requests.first), isNull);
      expect(decisionDelayOf(requests[2]), const Duration(hours: 2));
    });

    test('demandes par statut, dans l\'ordre du cycle de vie', () {
      expect(stats.byStatus.map((b) => b.key), statusDisplayOrder);
      expect({for (final b in stats.byStatus) b.key: b.value}, {
        ReturnStatus.pending: 1,
        ReturnStatus.correction: 1,
        ReturnStatus.approved: 1,
        ReturnStatus.planned: 1,
        ReturnStatus.collected: 1,
        ReturnStatus.rejected: 1,
      });
      expect(stats.byStatus.first.total, 6);
    });

    test('aucune demande examinée : pas de taux ni de délai', () {
      final s = computeReturnStats([request('p', daysAgo: 1)], const [],
          period: StatsPeriod.all, now: now);
      expect(s.validationRate, isNull);
      expect(s.averageDecisionDelay, isNull);
    });
  });

  test('motifs : unités par motif et pourcentages', () {
    final stats = computeReturnStats([
      request('a', daysAgo: 1, items: const [
        ReturnItem(productName: 'A', quantity: 6, reason: ReturnReason.shortDate),
        ReturnItem(productName: 'B', quantity: 2, reason: ReturnReason.damaged),
      ]),
      request('b', daysAgo: 2, items: const [
        ReturnItem(productName: 'C', quantity: 2, reason: ReturnReason.shortDate),
      ]),
    ], const [], period: StatsPeriod.days30, now: now);
    final units = {for (final b in stats.byReason) b.key: b.value};
    expect(units, {
      ReturnReason.shortDate: 8,
      ReturnReason.damaged: 2,
      ReturnReason.deliveryError: 0,
      ReturnReason.unsold: 0,
    });
    expect(stats.totalUnits, 10);
    expect(stats.byReason.map((b) => b.percent), ['80 %', '20 %', '0 %', '0 %']);
    expect(stats.byReason.map((b) => b.label),
        ['Date courte', 'Produit endommagé', 'Erreur de livraison', 'Invendu']);
  });

  test('magasins : par nombre de demandes, puis de colis', () {
    final stats = computeReturnStats([
      request('a', daysAgo: 1, storeId: 'x', parcels: 1),
      request('b', daysAgo: 1, storeId: 'y', parcels: 2),
      request('c', daysAgo: 1, storeId: 'y', parcels: 3),
      request('d', daysAgo: 1, storeId: 'z', parcels: 4),
    ], const [], period: StatsPeriod.days30, now: now);
    expect(stats.byStore.map((s) => s.storeId), ['y', 'z', 'x']);
    expect(stats.byStore.first.requests, 2);
    expect(stats.byStore.first.parcels, 5);
  });

  group('Collectes', () {
    test('nombre, remplissage moyen, colis collectés et arrêts en problème', () {
      final c1 = collection('c1', daysAgo: 2, capacity: 4, stops: [
        StopStatus.collected,
        StopStatus.problem,
      ]);
      final c2 = collection('c2', daysAgo: 5, capacity: 0, stops: [StopStatus.toDo]);
      final old = collection('old', daysAgo: 60, capacity: 4, stops: [StopStatus.collected]);
      final stopParcels = c1.stops.first.parcels;
      final s = computeCollectionStats([c1, c2, old],
          period: StatsPeriod.days30, now: now);
      expect(s.count, 2);
      // Le véhicule sans capacité est exclu de la moyenne.
      expect(s.averageFillRate, closeTo(c1.fillRate, 1e-9));
      expect(s.parcelsCollected, stopParcels);
      expect(s.problemStops, 1);

      final all = computeCollectionStats([c1, old], period: StatsPeriod.all, now: now);
      expect(all.count, 2);
      expect(all.averageFillRate, closeTo((c1.fillRate + old.fillRate) / 2, 1e-9));
    });

    test('collectes annulées ignorées ; aucune collecte → pas de remplissage', () {
      final cancelled = collection('x', daysAgo: 1, capacity: 4, stops: [])
          .copyWith(status: CollectionStatus.cancelled);
      final s = computeCollectionStats([cancelled], period: StatsPeriod.all, now: now);
      expect(s.count, 0);
      expect(s.averageFillRate, isNull);
      expect(s.parcelsCollected, 0);
    });
  });

  test('période vide : tableau de bord vide, parts à zéro', () {
    final stats = computeReturnStats([request('old', daysAgo: 100)], const [],
        period: StatsPeriod.days90, now: now);
    expect(stats.isEmpty, isTrue);
    expect(stats.requests, 0);
    expect(stats.byStatus.every((b) => b.value == 0 && b.share == 0), isTrue);
    expect(stats.byReason.every((b) => b.percent == '0 %'), isTrue);
    expect(stats.byStore, isEmpty);
  });

  test('délais lisibles en minutes, heures ou jours', () {
    expect(formatDelay(const Duration(minutes: 45)), '45 min');
    expect(formatDelay(const Duration(hours: 6, minutes: 20)), '6 h');
    expect(formatDelay(const Duration(hours: 36)), '1,5 j');
    expect(formatDelay(const Duration(days: 2)), '2 j');
  });

  test('base de démonstration : 30 jours < 90 jours < Tout', () {
    final db = DemoDatabase.seeded(now: now);
    addTearDown(db.dispose);
    ReturnStats at(StatsPeriod p) => computeReturnStats(
        db.requests.values, db.collections.values, period: p, now: now);
    final d30 = at(StatsPeriod.days30);
    final d90 = at(StatsPeriod.days90);
    final all = at(StatsPeriod.all);
    expect(d30.requests, lessThan(d90.requests));
    expect(d90.requests, lessThan(all.requests));
    // Tous les statuts et tous les motifs sont représentés.
    expect(all.byStatus.every((b) => b.value > 0), isTrue);
    expect(d30.byReason.every((b) => b.value > 0), isTrue);
    expect(d30.validationRate, isNotNull);
    expect(d30.averageDecisionDelay, isNotNull);
    expect(d30.byStore.length, greaterThanOrEqualTo(5));
    expect(d30.collections.count, 1);
    expect(d30.collections.averageFillRate, isNotNull);
  });
}
