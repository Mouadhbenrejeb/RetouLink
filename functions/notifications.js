'use strict';

/**
 * Notifications push (US18) : construction du message FCM à partir d'un
 * document `notifications/{id}` et repérage des jetons invalides.
 * Sans dépendance : testé avec `node --test`.
 */

const MAX_TITLE = 120;
const MAX_BODY = 500;

/** Codes d'erreur FCM d'un jeton à supprimer de users/{uid}.fcmTokens. */
const STALE_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

/** Jetons valides, sans doublon (au plus 500 : limite d'un envoi multicast). */
function cleanTokens(tokens) {
  if (!Array.isArray(tokens)) return [];
  return [...new Set(tokens.filter((t) => typeof t === 'string' && t.length > 0))].slice(0, 500);
}

/**
 * Message multicast pour la notification, ou `null` s'il n'y a rien à
 * envoyer (aucun jeton, notification déjà lue ou incomplète).
 */
function buildPushMessage(notificationId, data, tokens) {
  const list = cleanTokens(tokens);
  if (!data || list.length === 0 || data.read === true) return null;
  if (typeof data.title !== 'string' || data.title.length === 0) return null;
  const payload = {notificationId: String(notificationId)};
  if (typeof data.requestId === 'string') payload.requestId = data.requestId;
  if (typeof data.collectionId === 'string') payload.collectionId = data.collectionId;
  return {
    tokens: list,
    notification: {
      title: data.title.slice(0, MAX_TITLE),
      body: typeof data.body === 'string' ? data.body.slice(0, MAX_BODY) : '',
    },
    data: payload,
    android: {priority: 'high', notification: {channelId: 'retoulink_status'}},
    webpush: {fcmOptions: {link: '/'}},
  };
}

/** Jetons refusés par FCM (réponse de sendEachForMulticast). */
function staleTokens(tokens, responses) {
  if (!Array.isArray(responses)) return [];
  return responses
    .map((r, i) => (!r.success && r.error && STALE_TOKEN_CODES.has(r.error.code) ? tokens[i] : null))
    .filter((t) => t !== null && t !== undefined);
}

module.exports = {buildPushMessage, staleTokens, cleanTokens};
