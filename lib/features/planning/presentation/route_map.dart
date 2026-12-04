import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/formatters.dart';
import '../data/osrm_routing.dart';
import '../domain/geo.dart';
import '../domain/planning.dart';
import '../domain/resources.dart';
import '../domain/road_route.dart';

/// Fond de carte CARTO « Voyager » (tuiles raster, sous-domaines a–d).
/// Depuis 2026, CARTO exige une clé d'API pour ses fonds de carte : sans
/// clé, chaque tuile affiche « API KEY REQUIRED ».
const cartoVoyagerUrl =
    'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';

/// Fond OpenStreetMap standard (sans clé), utilisé par défaut.
const osmUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Clé CARTO éventuelle : `flutter build apk --dart-define=CARTO_API_KEY=…`.
const cartoApiKey = String.fromEnvironment('CARTO_API_KEY');

/// Source des tuiles : CARTO si une clé est fournie, sinon OpenStreetMap.
({String url, List<String> subdomains, String attribution}) mapTileSource(
        {String cartoKey = cartoApiKey}) =>
    cartoKey.isEmpty
        ? (url: osmUrl, subdomains: const <String>[], attribution: '© OpenStreetMap contributors')
        : (
            url: '$cartoVoyagerUrl?api_key=$cartoKey',
            subdomains: const ['a', 'b', 'c', 'd'],
            attribution: '© OpenStreetMap contributors © CARTO',
          );

/// Mention obligatoire des fournisseurs des données et des tuiles.
final mapAttribution = mapTileSource().attribution;

/// Désactivé dans les tests (pas d'accès réseau aux tuiles).
final mapTilesEnabledProvider = Provider<bool>((ref) => true);

/// Calcul d'itinéraire : routes réelles (OSRM), tracé à vol d'oiseau en
/// secours. Remplacé par [StraightLineRouting] dans les tests (pas de réseau).
final routingServiceProvider =
    Provider<RoutingService>((ref) => FallbackRouting(OsrmRouting()));

/// Itinéraire d'une suite de points, gardé en mémoire pendant la session
/// pour ne pas recalculer à chaque affichage. Clé : « lat,lng;lat,lng;… ».
final roadRouteProvider = FutureProvider.family<RoadRoute, String>((ref, key) {
  final waypoints = [
    for (final p in key.split(';'))
      GeoPoint(double.parse(p.split(',')[0]), double.parse(p.split(',')[1])),
  ];
  return ref.watch(routingServiceProvider).route(waypoints);
});

/// Points de passage d'une tournée : dépôt → arrêts → dépôt.
List<GeoPoint> tourWaypoints(Depot depot, List<PlanningStop> stops) {
  final d = GeoPoint(depot.lat, depot.lng);
  return [d, for (final s in stops) GeoPoint(s.lat, s.lng), if (stops.isNotEmpty) d];
}

String routeKey(List<GeoPoint> points) => points.map((p) => '${p.lat},${p.lng}').join(';');

/// Trajet d'une collecte sur la carte (US14 ; CARTO ou OpenStreetMap) : dépôt, magasins
/// numérotés dans l'ordre de passage et tracé dépôt → arrêts → dépôt.
///
/// [dark] : fond nuit (tuiles OSM assombries, sans clé), trajet citron —
/// la vue du chauffeur. [focus] : index de l'arrêt suivant, mis en avant.
class RouteMap extends ConsumerWidget {
  const RouteMap({
    super.key,
    required this.depot,
    required this.stops,
    this.height = 260,
    this.dark = false,
    this.focus,
    this.radius = 16,
    this.showChip = true,
  });

  final Depot depot;
  final List<PlanningStop> stops;
  final double height;
  final bool dark;
  final int? focus;
  final double radius;
  final bool showChip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = ref.watch(mapTilesEnabledProvider);
    final depotPoint = LatLng(depot.lat, depot.lng);
    final points = [for (final s in stops) LatLng(s.lat, s.lng)];
    final all = [depotPoint, ...points];
    final waypoints = tourWaypoints(depot, stops);
    final routeAsync = stops.isEmpty
        ? null
        : ref.watch(roadRouteProvider(routeKey(waypoints)));
    final route = routeAsync?.value ?? straightLine(waypoints);
    final loading = routeAsync != null && routeAsync.isLoading;
    final path = [for (final p in route.path) LatLng(p.lat, p.lng)];
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        key: const Key('route_map'),
        height: height,
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1B1922) : AppColors.surfaceVariant,
          border: dark ? null : Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: FlutterMap(
          // Recadrage quand l'itinéraire routier arrive : la route peut sortir
          // du rectangle formé par le dépôt et les arrêts.
          key: ValueKey(route.isRoad),
          options: MapOptions(
            // Fond visible pendant le chargement des tuiles.
            backgroundColor: dark ? const Color(0xFF1B1922) : const Color(0xFFE6E1D6),
            initialCenter: depotPoint,
            initialZoom: 11,
            initialCameraFit: all.length < 2
                ? null
                : CameraFit.coordinates(
                    coordinates: [
                      ...all,
                      for (final p in route.path) LatLng(p.lat, p.lng),
                    ],
                    // Haut : place pour l'encart « Par la route » ; bas : crédits.
                    padding: const EdgeInsets.fromLTRB(36, 64, 36, 44),
                    maxZoom: 14,
                  ),
            interactionOptions: const InteractionOptions(
              // Pas de zoom à la molette : la page défile au-dessus de la carte
              // (anomalie de recette T17) ; le pincement reste disponible.
              flags: InteractiveFlag.all &
                  ~InteractiveFlag.rotate &
                  ~InteractiveFlag.scrollWheelZoom,
            ),
          ),
          children: [
            if (tiles)
              TileLayer(
                urlTemplate: mapTileSource().url,
                subdomains: mapTileSource().subdomains,
                userAgentPackageName: 'tn.isggabes.retoulink',
                maxZoom: 19,
                tileBuilder: dark ? _nightTile : null,
              ),
            PolylineLayer(
              polylines: [
                // Halo sous le trajet (vue nuit).
                if (dark && route.isRoad)
                  Polyline(
                    points: path,
                    color: AppColors.accent.withValues(alpha: 0.22),
                    strokeWidth: 14,
                  ),
                Polyline(
                  points: path,
                  color: dark ? AppColors.accent : AppColors.primary,
                  strokeWidth: route.isRoad ? 5 : 3,
                  borderColor: dark ? const Color(0xFF141218) : Colors.white,
                  borderStrokeWidth: dark ? 1 : 1.5,
                  // Tracé à vol d'oiseau (chargement ou secours) : en pointillés.
                  pattern: route.isRoad
                      ? const StrokePattern.solid()
                      : StrokePattern.dashed(segments: const [10, 8]),
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: depotPoint,
                  width: 36,
                  height: 36,
                  child: Tooltip(
                    message: depot.name,
                    child: _Pin(
                      key: const Key('map_depot'),
                      color: dark ? AppColors.primary : AppColors.ink,
                      child: const Icon(Icons.warehouse, size: 18, color: Colors.white),
                    ),
                  ),
                ),
                for (final (i, s) in stops.indexed)
                  Marker(
                    point: LatLng(s.lat, s.lng),
                    width: focus == i ? 40 : 32,
                    height: focus == i ? 40 : 32,
                    child: Tooltip(
                      message: s.storeName,
                      child: _Pin(
                        key: Key('map_stop_${i + 1}'),
                        color: !dark
                            ? AppColors.primary
                            : focus == i
                                ? AppColors.accent
                                : Colors.white,
                        border: dark ? const Color(0xFF141218) : Colors.white,
                        child: Text('${i + 1}',
                            style: TextStyle(
                                fontSize: focus == i ? 15 : 13,
                                fontWeight: FontWeight.w800,
                                color: dark ? AppColors.ink : Colors.white)),
                      ),
                    ),
                  ),
              ],
            ),
            if (stops.isNotEmpty && showChip)
              Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 56, 8),
                  child: _RouteChip(route: route, loading: loading, dark: dark),
                ),
              ),
            Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xB3141218) : const Color(0xCCFFFFFF),
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(mapAttribution,
                        style: TextStyle(
                            fontSize: 10,
                            color: dark ? AppColors.onDarkMuted : AppColors.ink2)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Étiquette de l'itinéraire : routier (distance et durée par la route),
/// en cours de calcul, ou à vol d'oiseau si le service ne répond pas.
class _RouteChip extends StatelessWidget {
  const _RouteChip({required this.route, required this.loading, this.dark = false});
  final RoadRoute route;
  final bool loading;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final (icon, text) = loading
        ? (Icons.route_outlined, 'Calcul de l’itinéraire…')
        : route.isRoad
            ? (Icons.alt_route,
                'Par la route · ${formatDistance(route.distanceKm)} · ${formatDuration(route.durationMin.round())}')
            : (Icons.straighten, 'À vol d’oiseau (sans réseau)');
    return Semantics(
      label: text,
      child: DecoratedBox(
        key: Key(route.isRoad ? 'route_chip_road' : 'route_chip_straight'),
        decoration: BoxDecoration(
          color: dark ? const Color(0xE6141218) : const Color(0xEFFFFFFF),
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 14,
                  color: dark
                      ? AppColors.accent
                      : route.isRoad
                          ? AppColors.primary
                          : AppColors.ink3),
              const SizedBox(width: 5),
              Flexible(
                child: Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: dark ? Colors.white : AppColors.ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tuile « nuit » : OpenStreetMap passé en négatif et désaturé, ce qui
/// donne un fond sombre lisible sans fournisseur payant.
Widget _nightTile(BuildContext context, Widget tile, TileImage _) => ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -0.30, -0.55, -0.10, 0, 232, //
        -0.30, -0.55, -0.10, 0, 228, //
        -0.28, -0.52, -0.10, 0, 240, //
        0, 0, 0, 1, 0,
      ]),
      child: tile,
    );

class _Pin extends StatelessWidget {
  const _Pin({
    super.key,
    required this.color,
    required this.child,
    this.border = Colors.white,
  });
  final Color color;
  final Color border;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
        child: child,
      );
}

/// Légende sous la carte : distance et durée totales.
class RouteSummary extends StatelessWidget {
  const RouteSummary(this.p, {super.key});
  final PlanningProposal p;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, left: 4),
        child: Text(
          'Dépôt → ${p.stops.length} magasin${p.stops.length > 1 ? 's' : ''} → dépôt',
          style: const TextStyle(fontSize: 12, color: AppColors.ink3),
        ),
      );
}
