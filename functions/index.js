'use strict';

/**
 * Cloud Functions RetouLink.
 *
 * planCollection (callable, US13) : propose une collecte (date, chauffeur,
 * véhicule, ordre des arrêts) pour des demandes validées, avec Gemini 2.5
 * Flash. La clé de l'API Gemini est un secret Secret Manager
 * (GEMINI_API_KEY) : elle n'est jamais présente dans l'application.
 *
 * sendPushOnNotification (Firestore, US18) : pour chaque nouveau document
 * notifications/{id}, envoie un push FCM aux appareils du destinataire
 * (users/{uid}.fcmTokens) et retire les jetons invalides.
 *
 * Déploiement : voir le README et docs/08-installation.md (plan Blaze requis
 * pour les Cloud Functions ; le centre de notifications de l'application
 * fonctionne sans elles).
 */

const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {defineSecret} = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const {initializeApp} = require('firebase-admin/app');
const {getFirestore, FieldValue} = require('firebase-admin/firestore');
const {getMessaging} = require('firebase-admin/messaging');

const {
  responseSchema,
  buildPrompt,
  validateProposal,
  sanitizeProposal,
} = require('./planning');
const {buildPushMessage, staleTokens} = require('./notifications');

initializeApp();

const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');
const MODEL = 'gemini-2.5-flash';
const GEMINI_URL = `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`;
const DEFAULT_DEPOT = {lat: 33.918, lng: 10.095};

exports.planCollection = onCall(
  {
    region: 'europe-west1',
    secrets: [GEMINI_API_KEY],
    timeoutSeconds: 60,
    memory: '256MiB',
    maxInstances: 5,
  },
  async (request) => {
    // 1. Seul un responsable logistique (rôle supplier) actif peut planifier.
    if (!request.auth) {
      throw new HttpsError('unauthenticated', 'Connexion requise.');
    }
    const db = getFirestore();
    const profile = (await db.doc(`users/${request.auth.uid}`).get()).data();
    if (!profile || profile.active !== true || profile.role !== 'supplier') {
      throw new HttpsError('permission-denied', 'Réservé au responsable logistique.');
    }

    // 2. Paramètres : uniquement des identifiants.
    const {requestIds, zone, earliestDate} = request.data || {};
    if (
      !Array.isArray(requestIds) ||
      requestIds.length === 0 ||
      requestIds.length > 50 ||
      !requestIds.every((id) => typeof id === 'string' && /^[\w-]{1,128}$/.test(id))
    ) {
      throw new HttpsError('invalid-argument', 'requestIds invalide.');
    }
    if (typeof earliestDate !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(earliestDate)) {
      throw new HttpsError('invalid-argument', 'earliestDate invalide.');
    }

    // 3. Données de planification relues dans Firestore (source de vérité).
    const requestDocs = await db.getAll(
      ...requestIds.map((id) => db.doc(`returnRequests/${id}`)),
    );
    const requests = requestDocs
      .filter((d) => d.exists && d.get('status') === 'approved')
      .map((d) => ({id: d.id, storeId: d.get('storeId'), parcels: d.get('parcels')}));
    if (requests.length === 0) {
      throw new HttpsError('failed-precondition', 'Aucune demande validée à planifier.');
    }
    const storeIds = [...new Set(requests.map((r) => r.storeId))];
    const storeDocs = await db.getAll(...storeIds.map((id) => db.doc(`stores/${id}`)));
    const stores = new Map(storeDocs.filter((d) => d.exists).map((d) => [d.id, d.data()]));

    const [vehicleSnap, driverSnap, depotDoc, busySnap] = await Promise.all([
      db.collection('vehicles').where('active', '==', true).get(),
      db.collection('users').where('role', '==', 'driver').get(),
      db.doc('settings/depot').get(),
      db.collection('collections')
        .where('status', '==', 'accepted')
        .where('day', '>=', earliestDate)
        .get(),
    ]);

    const busy = {};
    for (const c of busySnap.docs) {
      const day = c.get('day');
      busy[day] = busy[day] || {drivers: [], vehicles: []};
      busy[day].drivers.push(c.get('driverId'));
      busy[day].vehicles.push(c.get('vehicleId'));
    }
    const depot = depotDoc.exists
      ? {lat: depotDoc.get('lat'), lng: depotDoc.get('lng')}
      : DEFAULT_DEPOT;

    const input = {
      zone: typeof zone === 'string' ? zone.slice(0, 80) : '',
      earliestDate,
      depot,
      stops: requests
        .filter((r) => stores.has(r.storeId))
        .map((r) => ({
          requestId: r.id,
          lat: stores.get(r.storeId).lat,
          lng: stores.get(r.storeId).lng,
          parcels: r.parcels,
        })),
      vehicles: vehicleSnap.docs.map((d) => ({
        id: d.id,
        capacityParcels: d.get('capacityParcels'),
      })),
      drivers: driverSnap.docs
        .filter((d) => d.get('active') !== false && d.get('available') !== false)
        .map((d) => ({id: d.id})),
      busy,
    };
    if (input.vehicles.length === 0 || input.drivers.length === 0) {
      throw new HttpsError('failed-precondition', 'Aucun véhicule ou chauffeur disponible.');
    }

    // 4. Appel de Gemini avec sortie JSON structurée.
    let response;
    try {
      response = await fetch(GEMINI_URL, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': GEMINI_API_KEY.value(),
        },
        body: JSON.stringify({
          contents: [{role: 'user', parts: [{text: buildPrompt(input)}]}],
          generationConfig: {
            responseMimeType: 'application/json',
            responseSchema,
            temperature: 0.2,
          },
        }),
        signal: AbortSignal.timeout(20000),
      });
    } catch (e) {
      logger.warn('Gemini injoignable', e);
      throw new HttpsError('unavailable', 'Gemini injoignable ou délai dépassé.');
    }
    if (!response.ok) {
      logger.warn('Gemini a répondu', response.status);
      throw new HttpsError('unavailable', `Gemini indisponible (${response.status}).`);
    }
    const body = await response.json();
    const text = (body.candidates?.[0]?.content?.parts || [])
      .map((p) => p.text || '')
      .join('');

    // 5. Validation côté serveur avant de renvoyer la proposition.
    let proposal;
    try {
      proposal = JSON.parse(text);
    } catch {
      throw new HttpsError('failed-precondition', 'Réponse de Gemini non JSON.');
    }
    const errors = validateProposal(proposal, input);
    if (errors.length > 0) {
      logger.warn('Proposition rejetée', errors);
      throw new HttpsError(
        'failed-precondition',
        `Proposition de Gemini invalide : ${errors.join(' ; ')}.`,
      );
    }
    return sanitizeProposal(proposal);
  },
);

exports.sendPushOnNotification = onDocumentCreated(
  {document: 'notifications/{notificationId}', region: 'europe-west1', maxInstances: 5},
  async (event) => {
    const data = event.data?.data();
    if (!data || typeof data.userId !== 'string') return;
    const db = getFirestore();
    const userRef = db.doc(`users/${data.userId}`);
    const user = (await userRef.get()).data();
    if (!user || user.active === false) return;
    const message = buildPushMessage(event.params.notificationId, data, user.fcmTokens);
    if (!message) return; // aucun appareil enregistré : centre in-app uniquement
    const result = await getMessaging().sendEachForMulticast(message);
    const stale = staleTokens(message.tokens, result.responses);
    if (stale.length > 0) {
      await userRef.update({fcmTokens: FieldValue.arrayRemove(...stale)});
    }
    logger.info('Push envoyé', {
      notificationId: event.params.notificationId,
      success: result.successCount,
      failure: result.failureCount,
    });
  },
);
