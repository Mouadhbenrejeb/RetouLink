'use strict';

// Tests du message push (US18) : node --test (sans dépendance).
const test = require('node:test');
const assert = require('node:assert/strict');
const {buildPushMessage, staleTokens, cleanTokens} = require('./notifications');

const notification = {
  userId: 'u-store',
  title: 'RET-0125 : Collectée',
  body: '2 colis collectés par Karim B. à 08:42.',
  requestId: 'req-125',
  collectionId: 'col-today',
  read: false,
  createdBy: 'u-driver',
};

test('message multicast : titre, texte et liens vers la demande', () => {
  const m = buildPushMessage('n1', notification, ['t1', 't2']);
  assert.deepEqual(m.tokens, ['t1', 't2']);
  assert.equal(m.notification.title, 'RET-0125 : Collectée');
  assert.equal(m.notification.body, notification.body);
  assert.deepEqual(m.data, {notificationId: 'n1', requestId: 'req-125', collectionId: 'col-today'});
  assert.equal(m.android.priority, 'high');
  assert.equal(m.webpush, undefined);
});

test('rien à envoyer sans jeton, si déjà lue ou sans titre', () => {
  assert.equal(buildPushMessage('n1', notification, []), null);
  assert.equal(buildPushMessage('n1', notification, undefined), null);
  assert.equal(buildPushMessage('n1', {...notification, read: true}, ['t1']), null);
  assert.equal(buildPushMessage('n1', {...notification, title: ''}, ['t1']), null);
  assert.equal(buildPushMessage('n1', null, ['t1']), null);
});

test('textes tronqués, jetons nettoyés et dédoublonnés', () => {
  const m = buildPushMessage('n1', {...notification, title: 'x'.repeat(300), body: 42}, [
    't1', 't1', '', null, 't2',
  ]);
  assert.equal(m.notification.title.length, 120);
  assert.equal(m.notification.body, '');
  assert.deepEqual(m.tokens, ['t1', 't2']);
  assert.deepEqual(cleanTokens('pas une liste'), []);
});

test('jetons invalides repérés pour suppression', () => {
  const responses = [
    {success: true},
    {success: false, error: {code: 'messaging/registration-token-not-registered'}},
    {success: false, error: {code: 'messaging/internal-error'}},
    {success: false, error: {code: 'messaging/invalid-registration-token'}},
  ];
  assert.deepEqual(staleTokens(['a', 'b', 'c', 'd'], responses), ['b', 'd']);
  assert.deepEqual(staleTokens(['a'], undefined), []);
});
