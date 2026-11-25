import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/planning/domain/ai_planning.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/planning/domain/geo.dart';
import 'package:retoulink/features/planning/domain/heuristic_planner.dart';
import 'package:retoulink/features/planning/domain/planning.dart';
import 'package:retoulink/features/planning/domain/resources.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';

const _depot = Depot(name: 'Dépôt', address: 'Gabès', lat: 33.918, lng: 10.095);

PlanningStop _stop(String id, double lat, double lng, int parcels) => PlanningStop(
    requestId: id,
    ref: 'RET-$id',
    storeId: 's-$id',
    storeName: 'Magasin $id',
    lat: lat,
    lng: lng,
    parcels: parcels);

const _vehicles = [
  Vehicle(id: 'big', plate: '3 TU 3', label: 'Camion', capacityParcels: 30),
  Vehicle(id: 'small', plate: '1 TU 1', label: 'Fourgonnette', capacityParcels: 8),
  Vehicle(id: 'mid', plate: '2 TU 2', label: 'Fourgon', capacityParcels: 15),
  Vehicle(id: 'off', plate: '0 TU 0', label: 'En panne', capacityParcels: 50, active: false),
];

const _drivers = [
  DriverProfile(id: 'sami', name: 'Sami'),
  DriverProfile(id: 'karim', name: 'Karim'),
  DriverProfile(id: 'absent', name: 'Ali', available: false),
];

/// Mercredi 25 novembre 2026, 10 h.
final _now = DateTime(2026, 11, 25, 10);

PlanningInput _input(List<PlanningStop> stops,
        {List<Vehicle> vehicles = _vehicles,
        Map<DateTime, Set<String>> busyDrivers = const {},
        Map<DateTime, Set<String>> busyVehicles = const {},
        DateTime? now}) =>
    PlanningInput(
      zone: 'Test',
      depot: _depot,
      stops: stops,
      vehicles: vehicles,
      drivers: _drivers,
      now: now ?? _now,
      busyDriverIds: busyDrivers,
      busyVehicleIds: busyVehicles,
    );

void main() {
  group('Distance (haversine)', () {
    test('distance connue : Paris – Londres ≈ 344 km', () {
      final km = haversineKm(const GeoPoint(48.8566, 2.3522), const GeoPoint(51.5074, -0.1278));
      expect(km, closeTo(343.6, 1.5));
    });

    test('nulle pour un même point, symétrique', () {
      const a = GeoPoint(33.8815, 10.0982);
      const b = GeoPoint(33.3549, 10.5055);
      expect(haversineKm(a, a), 0);
      expect(haversineKm(a, b), closeTo(haversineKm(b, a), 1e-9));
      // Gabès Centre – Médenine : environ 70 km à vol d'oiseau.
      expect(haversineKm(a, b), inInclusiveRange(65, 75));
    });

    test('tournée aller-retour et durée estimée', () {
      const depot = GeoPoint(33.918, 10.095);
      const store = GeoPoint(33.6333, 10.2967);
      final oneWay = haversineKm(depot, store);
      expect(tourDistanceKm(depot, const [store]), closeTo(2 * oneWay, 1e-9));
      expect(tourDistanceKm(depot, const []), 0);
      expect(estimateTourMinutes(50, 2), 60 + 2 * stopDurationMin);
    });
  });

  group('Ordre des arrêts (plus proche voisin)', () {
    test('depuis le dépôt, toujours le magasin le plus proche', () {
      final order = nearestNeighbourOrder(const GeoPoint(0, 0), [
        _stop('c', 0, 0.3, 1),
        _stop('a', 0, 0.1, 1),
        _stop('d', 0, -0.5, 1),
        _stop('b', 0, 0.2, 1),
      ]);
      expect(order.map((s) => s.requestId), ['a', 'b', 'c', 'd']);
    });
  });

  group('Planificateur heuristique (US13)', () {
    const planner = HeuristicPlanner();

    test('plus petit véhicule actif couvrant tous les colis', () {
      final p = planner.plan(_input([
        _stop('1', 33.6333, 10.2967, 5),
        _stop('2', 33.3549, 10.5055, 4),
      ]));
      expect(p.vehicle.id, 'mid');
      expect(p.totalParcels, 9);
      expect(p.totalParcels, lessThanOrEqualTo(p.vehicle.capacityParcels));
      expect(p.fillRate, closeTo(0.6, 1e-9));
      expect(p.stops.map((s) => s.requestId), ['1', '2']);
      expect(p.deferred, isEmpty);
      expect(p.source, PlanningSource.heuristic);
      expect(p.validate(now: _now), isEmpty);
    });

    test('capacité respectée : ce qui ne tient pas reste à planifier', () {
      final p = planner.plan(_input([
        _stop('1', 33.93, 10.06, 6),
        _stop('2', 33.96, 10.00, 5),
        _stop('3', 33.89, 9.79, 4),
      ], vehicles: const [
        Vehicle(id: 'small', plate: '1 TU 1', label: '', capacityParcels: 10),
      ]));
      expect(p.totalParcels, lessThanOrEqualTo(10));
      expect(p.stops.map((s) => s.requestId), ['1', '3']);
      expect(p.deferred.map((s) => s.requestId), ['2']);
    });

    test('chauffeur disponible, premier jour ouvré, véhicule inactif ignoré', () {
      final p = planner.plan(_input([_stop('1', 33.93, 10.06, 20)]));
      expect(p.driver.id, 'karim'); // ordre alphabétique, Ali est indisponible
      expect(p.vehicle.id, 'big');
      expect(p.date, DateTime(2026, 11, 26));
    });

    test('pas de collecte le dimanche', () {
      final saturday = DateTime(2026, 11, 28, 15);
      expect(nextWorkingDay(saturday), DateTime(2026, 11, 30));
      final p = planner.plan(_input([_stop('1', 33.93, 10.06, 1)], now: saturday));
      expect(p.date.weekday, DateTime.monday);
    });

    test('un chauffeur déjà affecté passe la main ; sinon jour suivant', () {
      final day = DateTime(2026, 11, 26);
      final p = planner.plan(_input([_stop('1', 33.93, 10.06, 1)], busyDrivers: {
        day: {'karim'},
      }));
      expect(p.driver.id, 'sami');
      expect(p.date, day);

      final q = planner.plan(_input([_stop('1', 33.93, 10.06, 1)], busyDrivers: {
        day: {'karim', 'sami'},
      }));
      expect(q.date, DateTime(2026, 11, 27));
    });

    test('sans véhicule actif : erreur explicite', () {
      expect(
          () => planner.plan(_input([_stop('1', 33.93, 10.06, 1)],
              vehicles: const [_offVehicle])),
          throwsA(isA<PlanningException>()));
    });
  });

  group('Proposition modifiée (US15)', () {
    test('changer de véhicule recalcule le remplissage et détecte le dépassement', () {
      final p = const HeuristicPlanner().plan(_input([
        _stop('1', 33.6333, 10.2967, 5),
        _stop('2', 33.3549, 10.5055, 4),
      ]));
      final modified = p.copyWith(vehicle: _vehicles[1], source: PlanningSource.manual);
      expect(modified.fillRate, greaterThan(1));
      expect(modified.validate(now: _now).join(), contains('Capacité dépassée'));
    });

    test('inverser deux arrêts change la distance et les horaires', () {
      final p = const HeuristicPlanner().plan(_input([
        _stop('1', 33.6333, 10.2967, 5),
        _stop('2', 33.3549, 10.5055, 4),
      ]));
      final swapped = p.copyWith(stops: p.stops.reversed.toList());
      expect(swapped.stops.first.requestId, '2');
      expect(swapped.distanceKm, closeTo(p.distanceKm, 1e-6)); // aller-retour symétrique
      expect(swapped.plannedMinutes.first, greaterThan(p.plannedMinutes.first));
    });
  });

  group('Réponse de l\'IA (US13)', () {
    final stops = [
      _stop('1', 33.6333, 10.2967, 5),
      _stop('2', 33.3549, 10.5055, 4),
    ];

    Map<String, dynamic> json({String vehicle = 'mid', String date = '2026-11-27'}) => {
          'date': date,
          'driverId': 'sami',
          'vehicleId': vehicle,
          'stops': [
            {'order': 2, 'requestId': '1'},
            {'order': 1, 'requestId': '2'},
          ],
          'estimatedFillRate': 0.6,
          'rationale': 'Mareth et Médenine dans la même tournée.',
        };

    test('une réponse valide devient une proposition « Gemini »', () {
      final p = parseAiProposal(json(), _input(stops));
      expect(p.source, PlanningSource.ai);
      expect(p.date, DateTime(2026, 11, 27));
      expect(p.driver.id, 'sami');
      expect(p.stops.map((s) => s.requestId), ['2', '1']);
      expect(p.rationale, contains('Mareth'));
    });

    test('capacité dépassée, date passée ou dimanche : réponse rejetée', () {
      expect(() => parseAiProposal(json(vehicle: 'small'), _input(stops)),
          throwsA(isA<PlanningException>()));
      expect(() => parseAiProposal(json(date: '2026-11-20'), _input(stops)),
          throwsA(isA<PlanningException>()));
      expect(() => parseAiProposal(json(date: '2026-11-29'), _input(stops)),
          throwsA(isA<PlanningException>()));
      expect(() => parseAiProposal({'date': 'demain'}, _input(stops)),
          throwsA(isA<PlanningException>()));
    });

    test('la charge utile ne contient que des identifiants', () {
      final payload = aiRequestPayload(_input(stops));
      expect(payload['requestIds'], ['1', '2']);
      expect(payload['earliestDate'], '2026-11-26');
      expect(payload.toString(), isNot(contains('Magasin')));
    });

    test('secours local si l\'IA échoue ou renvoie une réponse invalide', () async {
      final failing = FallbackPlanningService(
        AiPlanningService((_) async => throw Exception('quota')),
        const HeuristicPlanner(),
      );
      final p = await failing.propose(_input(stops));
      expect(p.source, PlanningSource.heuristic);
      expect(p.warning, contains('heuristique locale'));

      final invalid = FallbackPlanningService(
        AiPlanningService((_) async => json(vehicle: 'small')),
        const HeuristicPlanner(),
      );
      final q = await invalid.propose(_input(stops));
      expect(q.source, PlanningSource.heuristic);
      expect(q.warning, contains('capacité dépassée'));

      final ok = FallbackPlanningService(
        AiPlanningService((_) async => json()),
        const HeuristicPlanner(),
      );
      expect((await ok.propose(_input(stops))).source, PlanningSource.ai);
    });
  });

  group('Validée → Planifiée (US15)', () {
    ReturnRequest req(ReturnStatus status) => ReturnRequest(
          id: '1', ref: 'RET-0001', storeId: 's', storeName: 'Magasin', createdBy: 'u',
          createdAt: DateTime(2026, 11, 20), status: status, items: const [], parcels: 5);

    final p = const HeuristicPlanner().plan(_input([_stop('1', 33.6333, 10.2967, 5)]));
    final c = Collection.fromProposal(p, id: 'col-1', by: 'Logistique', at: _now);

    test('une demande validée passe « Planifiée » avec une entrée d\'historique', () {
      final r = req(ReturnStatus.approved);
      final change = decidePlanning(r, c, by: 'Logistique');
      expect(change.status, ReturnStatus.planned);
      expect(change.note, contains('jeudi 26 novembre 2026'));
      final planned = r.planned(change, c.id);
      expect(planned.status, ReturnStatus.planned);
      expect(planned.collectionId, 'col-1');
      expect(planned.history.last, change);
    });

    test('seule une demande validée peut être planifiée', () {
      for (final s in ReturnStatus.values.where((s) => s != ReturnStatus.approved)) {
        expect(() => decidePlanning(req(s), c, by: 'x'), throwsA(isA<PlanningException>()),
            reason: s.name);
      }
    });

    test('la collecte reprend la proposition (arrêts, horaires, remplissage)', () {
      expect(c.status, CollectionStatus.accepted);
      expect(c.stops.single.order, 1);
      expect(c.stops.single.plannedTime, formatClock(p.plannedMinutes.first));
      expect(c.fillRate, closeTo(p.fillRate, 1e-9));
      expect(c.day, '2026-11-26');
      final busy = busyFrom([c]);
      expect(busy.drivers[DateTime(2026, 11, 26)], {c.driverId});
    });

    test('seul le responsable logistique accepte une proposition', () {
      const store = AppUser(id: 'm', name: 'M', email: 'm@x.tn', role: UserRole.store);
      expect(() => checkCanAccept(p, store, now: _now), throwsA(isA<PlanningException>()));
    });
  });
}

const _offVehicle =
    Vehicle(id: 'off', plate: '0 TU 0', label: '', capacityParcels: 50, active: false);
