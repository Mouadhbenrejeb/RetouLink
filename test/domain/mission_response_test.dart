import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/features/auth/domain/app_user.dart';
import 'package:retoulink/features/driver/domain/tour.dart';
import 'package:retoulink/features/driver/presentation/navigation_links.dart';
import 'package:retoulink/features/notifications/domain/app_notification.dart';
import 'package:retoulink/features/planning/domain/collection.dart';
import 'package:retoulink/features/planning/domain/geo.dart';
import 'package:retoulink/features/planning/domain/resources.dart';

const _supplier = AppUser(
    id: 'u-supplier', name: 'Responsable logistique', email: 'f@r.tn', role: UserRole.supplier);
const _driver =
    AppUser(id: 'u-driver', name: 'Karim B.', email: 'c@r.tn', role: UserRole.driver);
const _other =
    AppUser(id: 'u-driver2', name: 'Sami Trabelsi', email: 'c2@r.tn', role: UserRole.driver);

void main() {
  final now = DateTime(2026, 12, 3, 8, 30);
  late DemoDatabase db;
  late Collection pending;
  setUp(() {
    db = DemoDatabase.seeded(now: now);
    pending = db.collections[demoTourId]!.copyWith(driverResponse: DriverResponse.pending);
  });
  tearDown(() => db.dispose());

  group('Réponse du chauffeur à une mission', () {
    test('une collecte sans réponse enregistrée est considérée acceptée', () {
      final map = db.collections[demoTourId]!.toMap()..remove('driverResponse');
      expect(Collection.fromMap(demoTourId, map, createdAt: now).driverResponse, DriverResponse.accepted);
    });

    test('la réponse est enregistrée et relue', () {
      final c = decideDriverResponse(pending, _driver, accept: false, reason: 'Panne', at: now);
      final back = Collection.fromMap(c.id, c.toMap(), createdAt: now);
      expect(back.driverResponse, DriverResponse.refused);
      expect(back.refuseReason, 'Panne');
      expect(back.driverRespondedAt, now);
    });

    test('accepter : la mission n’est plus « À confirmer »', () {
      expect(pending.awaitsDriver, isTrue);
      final c = decideDriverResponse(pending, _driver, accept: true, at: now);
      expect(c.driverResponse, DriverResponse.accepted);
      expect(c.awaitsDriver, isFalse);
      expect(c.refuseReason, isNull);
    });

    test('refuser exige un motif', () {
      expect(() => decideDriverResponse(pending, _driver, accept: false, reason: '  '),
          throwsA(isA<TourException>()));
    });

    test('seul le chauffeur de la mission répond, et une seule fois', () {
      expect(() => decideDriverResponse(pending, _other, accept: true),
          throwsA(isA<TourException>()));
      final accepted = decideDriverResponse(pending, _driver, accept: true);
      expect(() => decideDriverResponse(accepted, _driver, accept: false, reason: 'x'),
          throwsA(isA<TourException>()));
    });

    test('pas d’arrêt enregistré avant d’avoir accepté', () {
      expect(() => decideStopUpdate(pending, 1, StopAction.arrive, driver: _driver),
          throwsA(isA<TourException>()));
    });

    test('mission refusée : sortie de la tournée, chauffeur libéré', () {
      final refused = decideDriverResponse(pending, _driver, accept: false, reason: 'Congé');
      expect(driverTour([refused], 'u-driver', now: now), isEmpty);
      expect(busyFrom([refused]).drivers.values.expand((s) => s), isNot(contains('u-driver')));
      expect(busyFrom([refused]).vehicles.values.expand((s) => s), contains(refused.vehicleId));
    });

    test('la logistique est prévenue de la réponse', () {
      final refused = decideDriverResponse(pending, _driver, accept: false, reason: 'Congé');
      final n = notificationsForDriverResponse(refused, _driver).single;
      expect(n.userId, 'u-supplier');
      expect(n.title, 'Karim B. a refusé la mission');
      expect(n.body, contains('Congé'));
    });
  });

  group('Réattribution d’une mission refusée', () {
    late Collection refused;
    setUp(() => refused = decideDriverResponse(pending, _driver, accept: false, reason: 'Congé'));
    const sami = DriverProfile(id: 'u-driver2', name: 'Sami Trabelsi');

    test('nouveau chauffeur, mission de nouveau « À confirmer »', () {
      final c = decideReassign(refused, sami, _supplier, all: [refused]);
      expect(c.driverId, 'u-driver2');
      expect(c.driverName, 'Sami Trabelsi');
      expect(c.driverResponse, DriverResponse.pending);
      expect(c.refuseReason, isNull);
      expect(c.driverRespondedAt, isNull);
      expect(notificationsForReassign(c, _supplier).single.userId, 'u-driver2');
    });

    test('refusée si la mission n’a pas été refusée ou si le chauffeur est pris', () {
      expect(() => decideReassign(pending, sami, _supplier, all: [pending]),
          throwsA(isA<TourException>()));
      final busy = db.collections[demoTourId]!.copyWith(
          driverId: 'u-driver2', driverName: 'Sami Trabelsi');
      final other = Collection.fromMap('autre', busy.toMap(), createdAt: now);
      expect(() => decideReassign(refused, sami, _supplier, all: [refused, other]),
          throwsA(isA<TourException>()));
      expect(
          () => decideReassign(refused, sami.copyWith(available: false), _supplier,
              all: [refused]),
          throwsA(isA<TourException>()));
      expect(() => decideReassign(refused, sami, _driver, all: [refused]),
          throwsA(isA<TourException>()));
    });
  });

  group('Itinéraire Google Maps', () {
    test('lien vers un point, en voiture', () {
      final u = googleMapsDirections(const GeoPoint(33.88, 10.1));
      expect(u.host, 'www.google.com');
      expect(u.path, '/maps/dir/');
      expect(u.queryParameters['api'], '1');
      expect(u.queryParameters['destination'], '33.88,10.1');
      expect(u.queryParameters['travelmode'], 'driving');
      expect(u.queryParameters.containsKey('waypoints'), isFalse);
    });

    test('tournée : arrêts restants puis retour au dépôt', () {
      final c = db.collections[demoTourId]!;
      final done = c.copyWith(stops: [
        c.stops.first.copyWith(status: StopStatus.collected),
        ...c.stops.skip(1),
      ]);
      final u = tourDirections(done);
      expect(u.queryParameters['destination'], '${c.depot.lat},${c.depot.lng}');
      final wp = u.queryParameters['waypoints']!.split('|');
      expect(wp, hasLength(c.stops.length - 1));
      expect(wp.first, '${c.stops[1].lat},${c.stops[1].lng}');
      expect(nextStop(done)!.order, c.stops[1].order);
    });
  });
}
