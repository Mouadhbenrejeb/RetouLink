import 'geo.dart';

/// Itinéraire d'une tournée sur la carte : le tracé à afficher, sa longueur
/// et sa durée. [isRoad] indique un vrai itinéraire routier (suivant les
/// routes) ; sinon il s'agit du tracé à vol d'oiseau de secours.
class RoadRoute {
  const RoadRoute({
    required this.path,
    required this.distanceKm,
    required this.durationMin,
    required this.isRoad,
  });

  final List<GeoPoint> path;
  final double distanceKm;
  final double durationMin;
  final bool isRoad;
}

/// Calcule l'itinéraire passant par [waypoints] dans l'ordre
/// (dépôt → arrêts → dépôt).
abstract interface class RoutingService {
  Future<RoadRoute> route(List<GeoPoint> waypoints);
}

/// Vitesse moyenne retenue pour estimer la durée d'un tracé à vol d'oiseau.
const straightLineSpeedKmh = 50.0;

/// Tracé de secours : segments droits entre les points, distance à vol
/// d'oiseau et durée estimée à 50 km/h. Utilisé hors ligne, si le service
/// d'itinéraire ne répond pas, et dans les tests.
class StraightLineRouting implements RoutingService {
  const StraightLineRouting();

  @override
  Future<RoadRoute> route(List<GeoPoint> waypoints) async => straightLine(waypoints);
}

RoadRoute straightLine(List<GeoPoint> waypoints) {
  var km = 0.0;
  for (var i = 1; i < waypoints.length; i++) {
    km += haversineKm(waypoints[i - 1], waypoints[i]);
  }
  return RoadRoute(
    path: List.unmodifiable(waypoints),
    distanceKm: km,
    durationMin: km / straightLineSpeedKmh * 60,
    isRoad: false,
  );
}

/// Essaie [primary] (itinéraire routier) et revient au tracé à vol d'oiseau
/// en cas d'erreur, de délai dépassé ou de réponse vide.
class FallbackRouting implements RoutingService {
  const FallbackRouting(this.primary, {this.timeout = const Duration(seconds: 10)});
  final RoutingService primary;
  final Duration timeout;

  @override
  Future<RoadRoute> route(List<GeoPoint> waypoints) async {
    if (waypoints.length < 2) return straightLine(waypoints);
    try {
      final r = await primary.route(waypoints).timeout(timeout);
      return r.path.length < 2 ? straightLine(waypoints) : r;
    } catch (_) {
      return straightLine(waypoints);
    }
  }
}

/// URL de la requête OSRM (`/route/v1/driving`) pour [waypoints] :
/// coordonnées en « longitude,latitude », tracé complet en GeoJSON.
Uri osrmRouteUri(List<GeoPoint> waypoints,
        {String base = 'https://router.project-osrm.org'}) =>
    Uri.parse('$base/route/v1/driving/'
        '${waypoints.map((p) => '${p.lng},${p.lat}').join(';')}'
        '?overview=full&geometries=geojson');

/// Lit la réponse OSRM : tracé, distance (m → km) et durée (s → min).
/// Lève [FormatException] si la réponse n'est pas un itinéraire valide.
RoadRoute parseOsrmRoute(Map<String, dynamic> json) {
  if (json['code'] != 'Ok') {
    throw FormatException('OSRM : ${json['code']} ${json['message'] ?? ''}');
  }
  final routes = json['routes'];
  if (routes is! List || routes.isEmpty) throw const FormatException('OSRM : aucun itinéraire');
  final r = routes.first as Map<String, dynamic>;
  final coords = (r['geometry'] as Map<String, dynamic>)['coordinates'] as List;
  return RoadRoute(
    path: [
      for (final c in coords)
        GeoPoint((c as List)[1].toDouble(), c[0].toDouble()),
    ],
    distanceKm: (r['distance'] as num).toDouble() / 1000,
    durationMin: (r['duration'] as num).toDouble() / 60,
    isRoad: true,
  );
}
