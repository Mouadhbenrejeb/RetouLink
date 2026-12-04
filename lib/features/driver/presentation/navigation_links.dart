import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/common_widgets.dart';
import '../../planning/domain/collection.dart';
import '../../planning/domain/geo.dart';

/// Lien d'itinéraire Google Maps (format universel « api=1 ») : ouvre
/// l'application Google Maps en navigation voiture si elle est installée,
/// sinon le site. [waypoints] : arrêts intermédiaires (9 au plus).
Uri googleMapsDirections(GeoPoint destination, {List<GeoPoint> waypoints = const []}) {
  String p(GeoPoint g) => '${g.lat},${g.lng}';
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': p(destination),
    'travelmode': 'driving',
    if (waypoints.isNotEmpty) 'waypoints': waypoints.take(9).map(p).join('|'),
    'dir_action': 'navigate',
  });
}

/// Prochain arrêt à faire (ni collecté ni en problème), ou `null`.
CollectionStop? nextStop(Collection c) {
  for (final s in c.stops) {
    if (s.status == StopStatus.toDo || s.status == StopStatus.arrived) return s;
  }
  return null;
}

/// Itinéraire vers le prochain arrêt.
Uri nextStopDirections(CollectionStop s) => googleMapsDirections(GeoPoint(s.lat, s.lng));

/// Tournée complète : arrêts restants puis retour au dépôt.
Uri tourDirections(Collection c) {
  final left = [
    for (final s in c.stops)
      if (s.status == StopStatus.toDo || s.status == StopStatus.arrived) GeoPoint(s.lat, s.lng),
  ];
  return googleMapsDirections(GeoPoint(c.depot.lat, c.depot.lng), waypoints: left);
}

/// Ouvre le lien dans Google Maps (application externe).
Future<void> openDirections(BuildContext context, Uri uri) async {
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) {
    showMessage(context, 'Impossible d’ouvrir Google Maps sur cet appareil.');
  }
}
