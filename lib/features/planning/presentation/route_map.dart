import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/planning.dart';
import '../domain/resources.dart';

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

/// Trajet d'une collecte sur la carte (US14 ; CARTO ou OpenStreetMap) : dépôt, magasins
/// numérotés dans l'ordre de passage et tracé dépôt → arrêts → dépôt.
class RouteMap extends ConsumerWidget {
  const RouteMap({super.key, required this.depot, required this.stops, this.height = 260});

  final Depot depot;
  final List<PlanningStop> stops;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = ref.watch(mapTilesEnabledProvider);
    final depotPoint = LatLng(depot.lat, depot.lng);
    final points = [for (final s in stops) LatLng(s.lat, s.lng)];
    final all = [depotPoint, ...points];
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        key: const Key('route_map'),
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(16),
        ),
        child: FlutterMap(
          options: MapOptions(
            initialCenter: depotPoint,
            initialZoom: 11,
            initialCameraFit: all.length < 2
                ? null
                : CameraFit.coordinates(
                    coordinates: all,
                    padding: const EdgeInsets.fromLTRB(36, 36, 36, 44),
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
              ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [depotPoint, ...points, if (points.isNotEmpty) depotPoint],
                  color: AppColors.primary,
                  strokeWidth: 4,
                  borderColor: Colors.white,
                  borderStrokeWidth: 1.5,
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
                    child: const _Pin(
                      key: Key('map_depot'),
                      color: AppColors.ink,
                      child: Icon(Icons.warehouse, size: 18, color: Colors.white),
                    ),
                  ),
                ),
                for (final (i, s) in stops.indexed)
                  Marker(
                    point: LatLng(s.lat, s.lng),
                    width: 32,
                    height: 32,
                    child: Tooltip(
                      message: s.storeName,
                      child: _Pin(
                        key: Key('map_stop_${i + 1}'),
                        color: AppColors.primary,
                        child: Text('${i + 1}',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white)),
                      ),
                    ),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Color(0xCCFFFFFF),
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(mapAttribution,
                        style: const TextStyle(fontSize: 10, color: AppColors.ink2)),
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

class _Pin extends StatelessWidget {
  const _Pin({super.key, required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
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
