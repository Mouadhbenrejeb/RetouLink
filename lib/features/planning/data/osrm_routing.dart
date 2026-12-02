import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/geo.dart';
import '../domain/road_route.dart';

/// Itinéraire routier réel calculé par OSRM (Open Source Routing Machine) à
/// partir des routes d'OpenStreetMap : gratuit et sans clé d'API. Le serveur
/// de démonstration public convient à un usage léger ; une instance OSRM
/// auto-hébergée peut être indiquée avec `--dart-define=OSRM_URL=…`.
class OsrmRouting implements RoutingService {
  OsrmRouting({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _base = baseUrl ?? (osrmBaseUrl.isEmpty ? defaultOsrmUrl : osrmBaseUrl);

  static const defaultOsrmUrl = 'https://router.project-osrm.org';
  static const osrmBaseUrl = String.fromEnvironment('OSRM_URL');

  final http.Client _client;
  final String _base;

  @override
  Future<RoadRoute> route(List<GeoPoint> waypoints) async {
    final res = await _client.get(osrmRouteUri(waypoints, base: _base),
        headers: const {'Accept': 'application/json'});
    if (res.statusCode != 200) {
      throw http.ClientException('OSRM : HTTP ${res.statusCode}');
    }
    return parseOsrmRoute(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
  }
}
