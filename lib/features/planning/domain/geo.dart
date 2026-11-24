import 'dart:math' as math;

/// Point GPS (degrés décimaux).
class GeoPoint {
  const GeoPoint(this.lat, this.lng);
  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

const _earthRadiusKm = 6371.0;

/// Distance à vol d'oiseau entre deux points (formule de haversine), en km.
double haversineKm(GeoPoint a, GeoPoint b) {
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(b.lat - a.lat);
  final dLng = rad(b.lng - a.lng);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.lat)) * math.cos(rad(b.lat)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * _earthRadiusKm * math.asin(math.min(1, math.sqrt(h)));
}

/// Longueur d'une tournée : dépôt → arrêts dans l'ordre → retour au dépôt.
double tourDistanceKm(GeoPoint depot, List<GeoPoint> stops) {
  var total = 0.0;
  var from = depot;
  for (final p in stops) {
    total += haversineKm(from, p);
    from = p;
  }
  if (stops.isNotEmpty) total += haversineKm(from, depot);
  return total;
}

/// Vitesse moyenne retenue sur les routes de la région (km/h).
const averageSpeedKmh = 50.0;

/// Temps passé à chaque arrêt pour charger les colis (minutes).
const stopDurationMin = 15;

/// Durée d'un trajet de [km] kilomètres à la vitesse moyenne, en minutes.
int drivingMinutes(double km) => (km / averageSpeedKmh * 60).round();

/// Durée estimée d'une tournée : conduite + chargement à chaque arrêt.
int estimateTourMinutes(double km, int stopCount) =>
    drivingMinutes(km) + stopCount * stopDurationMin;
