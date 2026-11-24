import 'geo.dart';
import 'planning.dart';
import 'resources.dart';

/// Planificateur local et déterministe (US13), utilisé en mode démo et en
/// secours quand l'IA ne répond pas ou renvoie une proposition invalide :
///
/// 1. date : premier jour de collecte (lundi–samedi) après aujourd'hui où un
///    chauffeur disponible et un véhicule actif sont libres ;
/// 2. véhicule : le plus petit dont la capacité couvre tous les colis, sinon
///    le plus grand (les demandes qui ne tiennent pas restent à planifier) ;
/// 3. ordre des arrêts : plus proche voisin depuis le dépôt.
class HeuristicPlanner implements PlanningService {
  const HeuristicPlanner({this.searchDays = 14});

  /// Nombre de jours examinés pour trouver un chauffeur et un véhicule libres.
  final int searchDays;

  @override
  Future<PlanningProposal> propose(PlanningInput input) async => plan(input);

  PlanningProposal plan(PlanningInput input) {
    if (input.stops.isEmpty) {
      throw const PlanningException('Aucune demande validée à planifier dans cette zone.');
    }
    final vehicles = input.usableVehicles;
    final drivers = input.usableDrivers;
    if (vehicles.isEmpty) {
      throw const PlanningException(
          'Aucun véhicule actif : ajoutez-en un dans l\'espace Administrateur.');
    }
    if (drivers.isEmpty) {
      throw const PlanningException('Aucun chauffeur disponible.');
    }
    final total = input.totalParcels;

    var day = nextWorkingDay(input.now);
    for (var i = 0; i < searchDays; i++) {
      final freeVehicles = vehicles.where((v) => input.vehicleFree(v.id, day)).toList();
      final freeDrivers = drivers.where((d) => input.driverFree(d.id, day)).toList();
      if (freeVehicles.isNotEmpty && freeDrivers.isNotEmpty) {
        final vehicle = freeVehicles.firstWhere((v) => v.capacityParcels >= total,
            orElse: () => freeVehicles.last);
        return _build(input, day, freeDrivers.first, vehicle);
      }
      day = nextWorkingDay(day);
    }
    throw PlanningException(
        'Aucun chauffeur ou véhicule libre dans les $searchDays prochains jours.');
  }

  PlanningProposal _build(
      PlanningInput input, DateTime day, DriverProfile driver, Vehicle vehicle) {
    final ordered = nearestNeighbourOrder(input.depotPoint, input.stops);
    final kept = <PlanningStop>[];
    final deferred = <PlanningStop>[];
    var load = 0;
    for (final s in ordered) {
      if (load + s.parcels <= vehicle.capacityParcels) {
        kept.add(s);
        load += s.parcels;
      } else {
        deferred.add(s);
      }
    }
    if (kept.isEmpty) {
      throw PlanningException(
          'Aucune demande ne tient dans le plus grand véhicule (${vehicle.capacityParcels} colis).');
    }
    final stops = deferred.isEmpty ? ordered : nearestNeighbourOrder(input.depotPoint, kept);
    final fill = (load / vehicle.capacityParcels * 100).round();
    return PlanningProposal(
      zone: input.zone,
      depot: input.depot,
      date: day,
      driver: driver,
      vehicle: vehicle,
      stops: stops,
      deferred: deferred,
      source: PlanningSource.heuristic,
      rationale: [
        'Tournée de ${stops.length} arrêt${stops.length > 1 ? 's' : ''} en zone ${input.zone}.',
        deferred.isEmpty
            ? 'Plus petit véhicule actif couvrant les $load colis (remplissage $fill %).'
            : 'Plus grand véhicule disponible, rempli à $fill % : '
                '${deferred.length} demande(s) restent à planifier.',
        'Ordre des arrêts par plus proche voisin depuis le dépôt ; premier jour '
            'de collecte où ${driver.name} et le véhicule sont libres.',
      ].join(' '),
    );
  }
}

/// Ordre de passage « plus proche voisin » : depuis le dépôt, aller chaque
/// fois au magasin non visité le plus proche (égalité : identifiant).
List<PlanningStop> nearestNeighbourOrder(GeoPoint depot, List<PlanningStop> stops) {
  final remaining = [...stops]..sort((a, b) => a.requestId.compareTo(b.requestId));
  final ordered = <PlanningStop>[];
  var from = depot;
  while (remaining.isNotEmpty) {
    var best = 0;
    var bestKm = haversineKm(from, remaining.first.point);
    for (var i = 1; i < remaining.length; i++) {
      final km = haversineKm(from, remaining[i].point);
      if (km < bestKm) {
        best = i;
        bestKm = km;
      }
    }
    final next = remaining.removeAt(best);
    ordered.add(next);
    from = next.point;
  }
  return ordered;
}
