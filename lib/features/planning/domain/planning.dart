import 'geo.dart';
import 'resources.dart';

/// Une demande à collecter : magasin, position et nombre de colis.
class PlanningStop {
  const PlanningStop({
    required this.requestId,
    required this.ref,
    required this.storeId,
    required this.storeName,
    required this.lat,
    required this.lng,
    required this.parcels,
  });

  final String requestId;
  final String ref;
  final String storeId;
  final String storeName;
  final double lat;
  final double lng;
  final int parcels;

  GeoPoint get point => GeoPoint(lat, lng);
}

/// Données transmises au planificateur pour une zone (US13).
class PlanningInput {
  const PlanningInput({
    required this.zone,
    required this.depot,
    required this.stops,
    required this.vehicles,
    required this.drivers,
    required this.now,
    this.busyDriverIds = const {},
    this.busyVehicleIds = const {},
  });

  final String zone;
  final Depot depot;

  /// Demandes validées de la zone.
  final List<PlanningStop> stops;
  final List<Vehicle> vehicles;
  final List<DriverProfile> drivers;
  final DateTime now;

  /// Chauffeurs et véhicules déjà affectés à une collecte, par jour.
  final Map<DateTime, Set<String>> busyDriverIds;
  final Map<DateTime, Set<String>> busyVehicleIds;

  GeoPoint get depotPoint => GeoPoint(depot.lat, depot.lng);

  int get totalParcels => stops.fold(0, (s, r) => s + r.parcels);

  /// Véhicules actifs, du plus petit au plus grand.
  List<Vehicle> get usableVehicles => vehicles.where((v) => v.active).toList()
    ..sort((a, b) {
      final c = a.capacityParcels.compareTo(b.capacityParcels);
      return c != 0 ? c : a.plate.compareTo(b.plate);
    });

  /// Chauffeurs disponibles, par ordre alphabétique.
  List<DriverProfile> get usableDrivers =>
      drivers.where((d) => d.available).toList()..sort((a, b) => a.name.compareTo(b.name));

  bool driverFree(String driverId, DateTime day) =>
      !(busyDriverIds[dayOf(day)]?.contains(driverId) ?? false);

  bool vehicleFree(String vehicleId, DateTime day) =>
      !(busyVehicleIds[dayOf(day)]?.contains(vehicleId) ?? false);
}

/// Origine d'une proposition de planification.
enum PlanningSource {
  ai('Gemini 3.8 Flash'),
  heuristic('Heuristique locale'),
  manual('Modifiée par la logistique');

  const PlanningSource(this.label);
  final String label;

  static PlanningSource fromName(String? name) => PlanningSource.values
      .firstWhere((s) => s.name == name, orElse: () => PlanningSource.heuristic);
}

/// Heure de départ des tournées (minutes depuis minuit) : 08:00.
const tourStartMinutes = 8 * 60;

/// Proposition de collecte : date, chauffeur, véhicule et ordre des arrêts.
/// Distance, durée, horaires et taux de remplissage sont recalculés à
/// chaque modification.
class PlanningProposal {
  PlanningProposal({
    required this.zone,
    required this.depot,
    required DateTime date,
    required this.driver,
    required this.vehicle,
    required this.stops,
    this.deferred = const [],
    required this.source,
    this.rationale = '',
    this.warning,
  }) : date = dayOf(date) {
    final points = [for (final s in stops) s.point];
    final depotPoint = GeoPoint(depot.lat, depot.lng);
    distanceKm = tourDistanceKm(depotPoint, points);
    durationMin = estimateTourMinutes(distanceKm, stops.length);
    final times = <int>[];
    var clock = tourStartMinutes;
    var from = depotPoint;
    for (final p in points) {
      clock += drivingMinutes(haversineKm(from, p));
      times.add(clock);
      clock += stopDurationMin;
      from = p;
    }
    plannedMinutes = times;
  }

  final String zone;
  final Depot depot;
  final DateTime date;
  final DriverProfile driver;
  final Vehicle vehicle;

  /// Arrêts dans l'ordre de passage.
  final List<PlanningStop> stops;

  /// Demandes de la zone qui ne tiennent pas dans le véhicule : elles restent
  /// à planifier.
  final List<PlanningStop> deferred;
  final PlanningSource source;
  final String rationale;

  /// Message d'information (ex. IA indisponible, secours local utilisé).
  final String? warning;

  late final double distanceKm;
  late final int durationMin;

  /// Heure d'arrivée prévue à chaque arrêt (minutes depuis minuit).
  late final List<int> plannedMinutes;

  int get totalParcels => stops.fold(0, (s, r) => s + r.parcels);

  /// Taux de remplissage estimé du véhicule (0 à 1, ou plus si dépassement).
  double get fillRate =>
      vehicle.capacityParcels == 0 ? 0 : totalParcels / vehicle.capacityParcels;

  PlanningProposal copyWith({
    DateTime? date,
    DriverProfile? driver,
    Vehicle? vehicle,
    List<PlanningStop>? stops,
    PlanningSource? source,
    String? warning,
  }) =>
      PlanningProposal(
        zone: zone,
        depot: depot,
        date: date ?? this.date,
        driver: driver ?? this.driver,
        vehicle: vehicle ?? this.vehicle,
        stops: stops ?? this.stops,
        deferred: deferred,
        source: source ?? this.source,
        rationale: rationale,
        warning: warning ?? this.warning,
      );

  /// Règles vérifiées avant affichage et avant acceptation (US13, US15).
  List<String> validate({DateTime? now}) {
    final today = dayOf(now ?? DateTime.now());
    return [
      if (stops.isEmpty) 'La collecte doit comporter au moins un arrêt.',
      if (totalParcels > vehicle.capacityParcels)
        'Capacité dépassée : $totalParcels colis pour ${vehicle.capacityParcels} '
            'places dans le véhicule ${vehicle.plate}.',
      if (!vehicle.active) 'Le véhicule ${vehicle.plate} est inactif.',
      if (!driver.available) '${driver.name} est indisponible.',
      if (!date.isAfter(today)) 'La date de collecte doit être postérieure à aujourd\'hui.',
      if (!isWorkingDay(date)) 'Le dimanche n\'est pas un jour de collecte.',
      if (stops.map((s) => s.requestId).toSet().length != stops.length)
        'Une demande apparaît deux fois dans la tournée.',
    ];
  }
}

class PlanningException implements Exception {
  const PlanningException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Calcule une proposition de planification pour une zone (US13).
abstract class PlanningService {
  Future<PlanningProposal> propose(PlanningInput input);
}

/// Date sans l'heure.
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Jours de collecte : du lundi au samedi (repos hebdomadaire le dimanche).
bool isWorkingDay(DateTime d) => d.weekday != DateTime.sunday;

/// Premier jour de collecte après [now].
DateTime nextWorkingDay(DateTime now) {
  var d = DateTime(now.year, now.month, now.day + 1);
  while (!isWorkingDay(d)) {
    d = DateTime(d.year, d.month, d.day + 1);
  }
  return d;
}

/// « 08:30 »
String formatClock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
