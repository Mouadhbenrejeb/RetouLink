import 'dart:async';

import 'planning.dart';

/// Données envoyées à la Cloud Function `planCollection`. Elle relit
/// elle-même les demandes, magasins, véhicules et chauffeurs dans Firestore :
/// seuls des identifiants transitent, jamais de données personnelles.
Map<String, dynamic> aiRequestPayload(PlanningInput input) => {
      'zone': input.zone,
      'requestIds': [for (final s in input.stops) s.requestId],
      'earliestDate': formatIsoDate(nextWorkingDay(input.now)),
    };

/// Transforme la réponse JSON de l'IA en proposition, après vérification :
/// date valide (jour de collecte après aujourd'hui), chauffeur disponible et
/// libre, véhicule actif et libre, arrêts connus et sans doublon, capacité
/// respectée. Lève [PlanningException] si la réponse est inutilisable.
PlanningProposal parseAiProposal(Map<String, dynamic> json, PlanningInput input) {
  Never invalid(String why) => throw PlanningException('Réponse de l\'IA invalide : $why.');

  final date = DateTime.tryParse('${json['date']}');
  if (date == null) invalid('date absente ou mal formée');
  final day = dayOf(date);
  if (!day.isAfter(dayOf(input.now)) || !isWorkingDay(day)) {
    invalid('date ${json['date']} hors des jours de collecte');
  }

  final driver = input.usableDrivers.where((d) => d.id == json['driverId']).firstOrNull;
  if (driver == null) invalid('chauffeur inconnu ou indisponible');
  if (!input.driverFree(driver.id, day)) invalid('chauffeur déjà affecté ce jour-là');

  final vehicle = input.usableVehicles.where((v) => v.id == json['vehicleId']).firstOrNull;
  if (vehicle == null) invalid('véhicule inconnu ou inactif');
  if (!input.vehicleFree(vehicle.id, day)) invalid('véhicule déjà affecté ce jour-là');

  final rawStops = json['stops'];
  if (rawStops is! List || rawStops.isEmpty) invalid('aucun arrêt');
  final entries = <(int, String)>[];
  for (final s in rawStops) {
    if (s is! Map || s['requestId'] is! String || s['order'] is! num) {
      invalid('arrêt mal formé');
    }
    entries.add(((s['order'] as num).toInt(), s['requestId'] as String));
  }
  entries.sort((a, b) => a.$1.compareTo(b.$1));
  final byId = {for (final s in input.stops) s.requestId: s};
  final stops = <PlanningStop>[];
  for (final (_, id) in entries) {
    final stop = byId[id];
    if (stop == null) invalid('demande inconnue ($id)');
    if (stops.contains(stop)) invalid('demande en double ($id)');
    stops.add(stop);
  }
  final load = stops.fold<int>(0, (s, r) => s + r.parcels);
  if (load > vehicle.capacityParcels) {
    invalid('capacité dépassée ($load colis pour ${vehicle.capacityParcels})');
  }

  final rationale = json['rationale'];
  return PlanningProposal(
    zone: input.zone,
    depot: input.depot,
    date: day,
    driver: driver,
    vehicle: vehicle,
    stops: stops,
    deferred: [for (final s in input.stops) if (!stops.contains(s)) s],
    source: PlanningSource.ai,
    rationale: rationale is String ? rationale.trim() : '',
  );
}

/// Appel de la Cloud Function (injecté : Firebase en production, faux appel
/// dans les tests).
typedef AiCall = Future<Map<String, dynamic>> Function(Map<String, dynamic> payload);

/// Planification par Gemini 3.8 Flash via la Cloud Function `planCollection`.
/// La clé de l'API reste côté serveur ; la réponse est revérifiée ici.
class AiPlanningService implements PlanningService {
  const AiPlanningService(this._call);
  final AiCall _call;

  @override
  Future<PlanningProposal> propose(PlanningInput input) async {
    if (input.stops.isEmpty) {
      throw const PlanningException('Aucune demande validée à planifier dans cette zone.');
    }
    final json = await _call(aiRequestPayload(input));
    final proposal = parseAiProposal(json, input);
    final errors = proposal.validate(now: input.now);
    if (errors.isNotEmpty) throw PlanningException(errors.first);
    return proposal;
  }
}

/// Essaie [primary] (IA) puis, en cas d'échec ou de délai dépassé, calcule la
/// proposition avec [fallback] (heuristique locale) en le signalant.
class FallbackPlanningService implements PlanningService {
  const FallbackPlanningService(this.primary, this.fallback,
      {this.timeout = const Duration(seconds: 25)});

  final PlanningService primary;
  final PlanningService fallback;
  final Duration timeout;

  @override
  Future<PlanningProposal> propose(PlanningInput input) async {
    try {
      return await primary.propose(input).timeout(timeout);
    } catch (e) {
      final reason = switch (e) {
        TimeoutException() => 'délai dépassé',
        PlanningException(:final message) => message,
        _ => 'service indisponible',
      };
      final p = await fallback.propose(input);
      return p.copyWith(
          warning: 'Gemini n\'a pas pu proposer de planification ($reason) : '
              'proposition calculée par l\'heuristique locale.');
    }
  }
}

/// « 2026-11-27 »
String formatIsoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
