import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:retoulink/features/planning/data/osrm_routing.dart';
import 'package:retoulink/features/planning/domain/geo.dart';
import 'package:retoulink/features/planning/domain/road_route.dart';

const _depot = GeoPoint(33.918, 10.095);
const _gabes = GeoPoint(33.8815, 10.0982);
const _waypoints = [_depot, _gabes, _depot];

/// Réponse OSRM réduite : un tracé de 4 points qui suit la route.
Map<String, dynamic> _osrmOk() => {
      'code': 'Ok',
      'routes': [
        {
          'distance': 9180.4,
          'duration': 812.6,
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              [10.095, 33.918],
              [10.0991, 33.9002],
              [10.0982, 33.8815],
              [10.095, 33.918],
            ],
          },
        }
      ],
    };

class _Failing implements RoutingService {
  @override
  Future<RoadRoute> route(List<GeoPoint> waypoints) async => throw Exception('hors ligne');
}

void main() {
  group('Itinéraire routier (OSRM)', () {
    test('URL : longitude,latitude dans l\'ordre, tracé complet en GeoJSON', () {
      final uri = osrmRouteUri(_waypoints);
      expect(uri.toString(),
          'https://router.project-osrm.org/route/v1/driving/10.095,33.918;10.0982,33.8815;10.095,33.918?overview=full&geometries=geojson');
    });

    test('réponse OSRM : tracé (lat/lng inversés), km et minutes', () {
      final r = parseOsrmRoute(_osrmOk());
      expect(r.isRoad, isTrue);
      expect(r.path, hasLength(4));
      expect(r.path[1], const GeoPoint(33.9002, 10.0991));
      expect(r.distanceKm, closeTo(9.18, 0.01));
      expect(r.durationMin, closeTo(13.5, 0.1));
    });

    test('réponse en erreur ou sans itinéraire : FormatException', () {
      expect(() => parseOsrmRoute({'code': 'NoRoute', 'message': 'Impossible'}),
          throwsA(isA<FormatException>()));
      expect(() => parseOsrmRoute({'code': 'Ok', 'routes': []}), throwsA(isA<FormatException>()));
    });

    test('service OSRM appelé via HTTP', () async {
      late Uri called;
      final client = MockClient((req) async {
        called = req.url;
        return http.Response(jsonEncode(_osrmOk()), 200);
      });
      final r = await OsrmRouting(client: client).route(_waypoints);
      expect(called.path, '/route/v1/driving/10.095,33.918;10.0982,33.8815;10.095,33.918');
      expect(r.isRoad, isTrue);
      expect(r.path, hasLength(4));
    });

    test('HTTP en erreur : le secours trace à vol d\'oiseau', () async {
      final client = MockClient((_) async => http.Response('indisponible', 503));
      final r = await FallbackRouting(OsrmRouting(client: client)).route(_waypoints);
      expect(r.isRoad, isFalse);
      expect(r.path, _waypoints);
    });
  });

  group('Tracé de secours', () {
    test('vol d\'oiseau : segments droits, distance haversine, 50 km/h', () {
      final r = straightLine(_waypoints);
      final km = 2 * haversineKm(_depot, _gabes);
      expect(r.isRoad, isFalse);
      expect(r.path, _waypoints);
      expect(r.distanceKm, closeTo(km, 1e-9));
      expect(r.durationMin, closeTo(km / 50 * 60, 1e-9));
    });

    test('service en échec : secours sans exception', () async {
      final r = await FallbackRouting(_Failing()).route(_waypoints);
      expect(r.isRoad, isFalse);
    });

    test('moins de deux points : pas d\'appel réseau', () async {
      final r = await FallbackRouting(_Failing()).route(const [_depot]);
      expect(r.path, const [_depot]);
      expect(r.distanceKm, 0);
    });
  });
}
