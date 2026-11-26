import 'dart:convert';

import 'ai_planning.dart';
import 'geo.dart';
import 'planning.dart';

/// Envoi d'un prompt à Gemini et lecture de sa réponse JSON (injecté :
/// Firebase AI Logic en production, faux appel dans les tests).
typedef AiPromptCall = Future<Map<String, dynamic>> Function(String prompt);

double _round1(double v) => (v * 10).round() / 10;

/// Données transmises à Gemini : uniquement des identifiants techniques,
/// des positions, des nombres de colis et des capacités — aucun nom,
/// e-mail ni téléphone.
Map<String, dynamic> planningPromptData(PlanningInput input) {
  final busyDays = {...input.busyDriverIds.keys, ...input.busyVehicleIds.keys};
  return {
    'zone': input.zone,
    'earliestDate': formatIsoDate(nextWorkingDay(input.now)),
    'depot': {'lat': input.depot.lat, 'lng': input.depot.lng},
    'stops': [
      for (final s in input.stops)
        {
          'requestId': s.requestId,
          'lat': s.lat,
          'lng': s.lng,
          'parcels': s.parcels,
          'kmFromDepot': _round1(haversineKm(input.depotPoint, s.point)),
        }
    ],
    'vehicles': [
      for (final v in input.usableVehicles)
        {'id': v.id, 'capacityParcels': v.capacityParcels}
    ],
    'drivers': [
      for (final d in input.usableDrivers) {'id': d.id}
    ],
    'busy': {
      for (final day in busyDays)
        formatIsoDate(day): {
          'drivers': [...?input.busyDriverIds[day]],
          'vehicles': [...?input.busyVehicleIds[day]],
        }
    },
  };
}

/// Prompt de planification (même contenu que celui de la Cloud Function
/// `planCollection`, voir `functions/planning.js`).
String buildPlanningPrompt(PlanningInput input) => [
      'Tu es l\'assistant de planification des collectes de retours fournisseur',
      'd\'une entreprise de la région de Gabès (Tunisie).',
      'Propose UNE tournée de collecte pour les demandes ci-dessous, au départ',
      'et au retour du dépôt.',
      '',
      'Contraintes obligatoires :',
      '- date au format AAAA-MM-JJ, égale ou postérieure à earliestDate, jamais un dimanche ;',
      '- un seul chauffeur (driverId) et un seul véhicule (vehicleId) pris dans les listes ;',
      '- ni le chauffeur ni le véhicule ne doivent figurer dans busy pour cette date ;',
      '- la somme des colis des arrêts retenus ne dépasse pas capacityParcels du véhicule ;',
      '- chaque requestId apparaît au plus une fois ; inclure le plus de demandes possible ;',
      '- choisir le plus petit véhicule suffisant pour maximiser le taux de remplissage ;',
      '- ordonner les arrêts (order = 1, 2, …) pour minimiser la distance totale',
      '  dépôt → arrêts → dépôt ; départ à 08:00, environ 50 km/h et 15 min par arrêt.',
      'La justification (rationale) tient en deux phrases, en français.',
      'Réponds uniquement avec le JSON demandé.',
      '',
      'Données :',
      jsonEncode(planningPromptData(input)),
    ].join('\n');

/// Planification par Gemini 2.5 Flash via Firebase AI Logic : le prompt est
/// construit ici, la réponse (JSON imposé par un schéma) est revérifiée
/// avant d'être proposée au responsable logistique.
class GeminiPlanningService implements PlanningService {
  const GeminiPlanningService(this._call);
  final AiPromptCall _call;

  @override
  Future<PlanningProposal> propose(PlanningInput input) async {
    if (input.stops.isEmpty) {
      throw const PlanningException('Aucune demande validée à planifier dans cette zone.');
    }
    if (input.usableDrivers.isEmpty || input.usableVehicles.isEmpty) {
      throw const PlanningException('Aucun chauffeur ou véhicule disponible.');
    }
    final json = await _call(buildPlanningPrompt(input));
    final proposal = parseAiProposal(json, input);
    final errors = proposal.validate(now: input.now);
    if (errors.isNotEmpty) throw PlanningException(errors.first);
    return proposal;
  }
}
