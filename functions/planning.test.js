'use strict';

// Tests de la validation côté serveur : node --test (sans dépendance).
const test = require('node:test');
const assert = require('node:assert/strict');
const {buildPrompt, validateProposal, sanitizeProposal, isWorkingDay} = require('./planning');

const input = {
  zone: 'Gabès Nord',
  earliestDate: '2026-11-25',
  depot: {lat: 33.918, lng: 10.095},
  stops: [
    {requestId: 'req-135', lat: 33.933, lng: 10.067, parcels: 4},
    {requestId: 'req-137', lat: 33.96, lng: 10.0, parcels: 2},
  ],
  vehicles: [
    {id: 'veh-partner', capacityParcels: 8},
    {id: 'veh-mini', capacityParcels: 3},
  ],
  drivers: [{id: 'u-driver'}, {id: 'u-driver2'}],
  busy: {'2026-11-25': {drivers: ['u-driver'], vehicles: []}},
};

const valid = {
  date: '2026-11-26',
  driverId: 'u-driver',
  vehicleId: 'veh-partner',
  stops: [
    {order: 2, requestId: 'req-137'},
    {order: 1, requestId: 'req-135'},
  ],
  rationale: 'Deux magasins proches au nord du dépôt.',
};

test('une proposition correcte est acceptée', () => {
  assert.deepEqual(validateProposal(valid, input), []);
  const clean = sanitizeProposal(valid);
  assert.deepEqual(clean.stops.map((s) => s.requestId), ['req-135', 'req-137']);
});

test('capacité dépassée refusée', () => {
  const errors = validateProposal({...valid, vehicleId: 'veh-mini'}, input);
  assert.ok(errors.some((e) => e.includes('capacité')));
});

test('chauffeur déjà affecté ce jour-là refusé', () => {
  const errors = validateProposal({...valid, date: '2026-11-25'}, input);
  assert.ok(errors.some((e) => e.includes('chauffeur')));
});

test('dimanche, identifiants inconnus et doublons refusés', () => {
  assert.equal(isWorkingDay('2026-11-29'), false);
  const errors = validateProposal(
    {
      ...valid,
      date: '2026-11-29',
      driverId: 'inconnu',
      stops: [
        {order: 1, requestId: 'req-135'},
        {order: 2, requestId: 'req-135'},
        {order: 3, requestId: 'req-999'},
      ],
    },
    input,
  );
  assert.equal(errors.length, 4);
});

test('le prompt ne contient que des identifiants et des nombres', () => {
  const prompt = buildPrompt(input);
  assert.ok(prompt.includes('req-135'));
  assert.ok(!/@|Magasin|Karim/.test(prompt));
});
