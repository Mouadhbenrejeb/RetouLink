import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/features/planning/domain/ai_planning.dart';
import 'package:retoulink/features/planning/domain/gemini_planning.dart';
import 'package:retoulink/features/planning/domain/heuristic_planner.dart';
import 'package:retoulink/features/planning/domain/planning.dart';
import 'package:retoulink/features/planning/domain/resources.dart';

const _depot = Depot(name: 'Dépôt', address: 'Gabès', lat: 33.918, lng: 10.095);

const _stops = [
  PlanningStop(requestId: '1', ref: 'RET-0001', storeId: 's1', storeName: 'Magasin Mareth',
      lat: 33.6333, lng: 10.2967, parcels: 5),
  PlanningStop(requestId: '2', ref: 'RET-0002', storeId: 's2', storeName: 'Magasin Médenine Nord',
      lat: 33.3549, lng: 10.5055, parcels: 4),
];

const _vehicles = [
  Vehicle(id: 'small', plate: '1 TU 1', label: 'Fourgonnette', capacityParcels: 8),
  Vehicle(id: 'mid', plate: '2 TU 2', label: 'Fourgon', capacityParcels: 15),
  Vehicle(id: 'off', plate: '0 TU 0', label: 'En panne', capacityParcels: 50, active: false),
];

const _drivers = [
  DriverProfile(id: 'sami', name: 'Sami Trabelsi', phone: '+216 98 000 000'),
  DriverProfile(id: 'absent', name: 'Ali', available: false),
];

/// Mercredi 25 novembre 2026, 10 h.
final _now = DateTime(2026, 11, 25, 10);

PlanningInput _input({Map<DateTime, Set<String>> busyDrivers = const {}}) => PlanningInput(
      zone: 'Mareth – Médenine',
      depot: _depot,
      stops: _stops,
      vehicles: _vehicles,
      drivers: _drivers,
      now: _now,
      busyDriverIds: busyDrivers,
    );

Map<String, dynamic> _answer({String vehicle = 'mid'}) => {
      'date': '2026-11-27',
      'driverId': 'sami',
      'vehicleId': vehicle,
      'stops': [
        {'order': 1, 'requestId': '1', 'plannedTime': '08:45'},
        {'order': 2, 'requestId': '2', 'plannedTime': '09:50'},
      ],
      'estimatedFillRate': 0.6,
      'rationale': 'Mareth puis Médenine sur la même route.',
    };

void main() {
  group('Prompt Gemini (US13, Firebase AI Logic)', () {
    test('contient les demandes, la date minimale et les ressources utilisables', () {
      final data = planningPromptData(_input(busyDrivers: {DateTime(2026, 11, 27): {'sami'}}));
      expect(data['earliestDate'], '2026-11-26');
      expect([for (final s in data['stops'] as List) s['requestId']], ['1', '2']);
      expect([for (final v in data['vehicles'] as List) v['id']], ['small', 'mid']);
      expect([for (final d in data['drivers'] as List) d['id']], ['sami']);
      expect((data['busy'] as Map)['2026-11-27']['drivers'], ['sami']);
      expect((data['stops'] as List).first['kmFromDepot'], greaterThan(0));
    });

    test('ne transmet ni nom, ni téléphone, ni nom de magasin', () {
      final prompt = buildPlanningPrompt(_input());
      expect(prompt, contains('Réponds uniquement avec le JSON demandé.'));
      expect(prompt, isNot(contains('Sami Trabelsi')));
      expect(prompt, isNot(contains('+216')));
      expect(prompt, isNot(contains('Magasin')));
      expect(prompt, isNot(contains('RET-0001')));
      final json = jsonDecode(prompt.substring(prompt.indexOf('{'))) as Map;
      expect(json['zone'], 'Mareth – Médenine');
    });
  });

  group('Service Gemini', () {
    test('une réponse valide devient une proposition « Gemini »', () async {
      String? sent;
      final service = GeminiPlanningService((prompt) async {
        sent = prompt;
        return _answer();
      });
      final p = await service.propose(_input());
      expect(sent, isNotNull);
      expect(p.source, PlanningSource.ai);
      expect(p.vehicle.id, 'mid');
      expect(p.stops.map((s) => s.requestId), ['1', '2']);
      expect(p.rationale, contains('Mareth'));
    });

    test('réponse invalide ou erreur réseau : secours par l\'heuristique locale', () async {
      final invalid = FallbackPlanningService(
          GeminiPlanningService((_) async => _answer(vehicle: 'off')), const HeuristicPlanner());
      final p = await invalid.propose(_input());
      expect(p.source, PlanningSource.heuristic);
      expect(p.warning, contains('heuristique locale'));

      final offline = FallbackPlanningService(
          GeminiPlanningService((_) async => throw Exception('réseau')), const HeuristicPlanner());
      expect((await offline.propose(_input())).source, PlanningSource.heuristic);
    });

    test('aucune demande : erreur explicite, sans appel à Gemini', () async {
      var called = false;
      final service = GeminiPlanningService((_) async {
        called = true;
        return _answer();
      });
      final empty = PlanningInput(
          zone: 'Vide', depot: _depot, stops: const [], vehicles: _vehicles,
          drivers: _drivers, now: _now);
      expect(() => service.propose(empty), throwsA(isA<PlanningException>()));
      expect(called, isFalse);
    });
  });
}
