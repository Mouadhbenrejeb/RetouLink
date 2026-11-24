'use strict';

/**
 * Logique pure de la planification par IA (sans dépendance Firebase) :
 * construction du prompt, schéma de réponse attendu de Gemini et
 * validation de la proposition avant de la renvoyer à l'application.
 */

/** Schéma JSON imposé à Gemini (sortie structurée). */
const responseSchema = {
  type: 'OBJECT',
  properties: {
    date: {type: 'STRING', description: 'Date de collecte au format AAAA-MM-JJ'},
    startTime: {type: 'STRING', description: 'Heure de départ du dépôt, HH:MM'},
    driverId: {type: 'STRING'},
    vehicleId: {type: 'STRING'},
    stops: {
      type: 'ARRAY',
      items: {
        type: 'OBJECT',
        properties: {
          order: {type: 'INTEGER'},
          requestId: {type: 'STRING'},
          plannedTime: {type: 'STRING', description: 'Heure prévue, HH:MM'},
        },
        required: ['order', 'requestId'],
      },
    },
    estimatedFillRate: {type: 'NUMBER', description: 'Colis / capacité, entre 0 et 1'},
    rationale: {type: 'STRING', description: 'Justification courte en français'},
  },
  required: ['date', 'driverId', 'vehicleId', 'stops', 'rationale'],
};

const DATE_RE = /^\d{4}-\d{2}-\d{2}$/;

/** Dimanche = repos hebdomadaire, pas de collecte. */
function isWorkingDay(isoDate) {
  return new Date(`${isoDate}T12:00:00Z`).getUTCDay() !== 0;
}

/** Distance à vol d'oiseau (haversine), en km. */
function haversineKm(a, b) {
  const rad = (d) => (d * Math.PI) / 180;
  const dLat = rad(b.lat - a.lat);
  const dLng = rad(b.lng - a.lng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(a.lat)) * Math.cos(rad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return 2 * 6371 * Math.asin(Math.min(1, Math.sqrt(h)));
}

/**
 * Prompt envoyé à Gemini. Il ne contient que des identifiants techniques,
 * des positions, des nombres de colis et des capacités : aucun nom,
 * e-mail ni téléphone.
 *
 * @param {object} input { zone, earliestDate, depot, stops, vehicles, drivers, busy }
 */
function buildPrompt(input) {
  const data = {
    zone: input.zone,
    earliestDate: input.earliestDate,
    depot: input.depot,
    stops: input.stops.map((s) => ({
      requestId: s.requestId,
      lat: s.lat,
      lng: s.lng,
      parcels: s.parcels,
      kmFromDepot: Math.round(haversineKm(input.depot, s) * 10) / 10,
    })),
    vehicles: input.vehicles,
    drivers: input.drivers,
    busy: input.busy,
  };
  return [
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
    JSON.stringify(data),
  ].join('\n');
}

/**
 * Vérifie la proposition de Gemini. Renvoie la liste des erreurs (vide si
 * la proposition est utilisable).
 */
function validateProposal(p, input) {
  const errors = [];
  if (!p || typeof p !== 'object') return ['réponse vide ou non JSON'];
  if (typeof p.date !== 'string' || !DATE_RE.test(p.date)) {
    errors.push('date mal formée');
  } else {
    if (p.date < input.earliestDate) errors.push('date antérieure à la date minimale');
    if (!isWorkingDay(p.date)) errors.push('la date tombe un dimanche');
  }
  const busy = (input.busy && input.busy[p.date]) || {drivers: [], vehicles: []};
  if (!input.drivers.some((d) => d.id === p.driverId)) {
    errors.push('chauffeur inconnu ou indisponible');
  } else if ((busy.drivers || []).includes(p.driverId)) {
    errors.push('chauffeur déjà affecté ce jour-là');
  }
  const vehicle = input.vehicles.find((v) => v.id === p.vehicleId);
  if (!vehicle) {
    errors.push('véhicule inconnu ou inactif');
  } else if ((busy.vehicles || []).includes(p.vehicleId)) {
    errors.push('véhicule déjà affecté ce jour-là');
  }
  if (!Array.isArray(p.stops) || p.stops.length === 0) {
    errors.push('aucun arrêt');
    return errors;
  }
  const byId = new Map(input.stops.map((s) => [s.requestId, s]));
  const seen = new Set();
  let load = 0;
  for (const s of p.stops) {
    if (!s || typeof s.requestId !== 'string' || !Number.isInteger(s.order)) {
      errors.push('arrêt mal formé');
      continue;
    }
    const stop = byId.get(s.requestId);
    if (!stop) {
      errors.push(`demande inconnue (${s.requestId})`);
      continue;
    }
    if (seen.has(s.requestId)) errors.push(`demande en double (${s.requestId})`);
    seen.add(s.requestId);
    load += stop.parcels;
  }
  if (vehicle && load > vehicle.capacityParcels) {
    errors.push(`capacité dépassée (${load} colis pour ${vehicle.capacityParcels})`);
  }
  return errors;
}

/** Ne garde que les champs attendus par l'application. */
function sanitizeProposal(p) {
  return {
    date: p.date,
    startTime: typeof p.startTime === 'string' ? p.startTime : '08:00',
    driverId: p.driverId,
    vehicleId: p.vehicleId,
    stops: [...p.stops]
      .sort((a, b) => a.order - b.order)
      .map((s, i) => ({
        order: i + 1,
        requestId: s.requestId,
        plannedTime: typeof s.plannedTime === 'string' ? s.plannedTime : null,
      })),
    estimatedFillRate:
      typeof p.estimatedFillRate === 'number' ? p.estimatedFillRate : null,
    rationale: typeof p.rationale === 'string' ? p.rationale.slice(0, 600) : '',
  };
}

module.exports = {
  responseSchema,
  buildPrompt,
  validateProposal,
  sanitizeProposal,
  haversineKm,
  isWorkingDay,
};
