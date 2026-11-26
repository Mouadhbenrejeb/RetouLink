import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../domain/gemini_planning.dart';

/// Modèles Gemini essayés dans l'ordre : si le premier est indisponible
/// (surcharge, quota), le suivant prend le relais, puis l'heuristique locale.
const geminiModels = ['gemini-3.8-flash', 'gemini-3.5-flash-lite'];

/// Schéma JSON imposé à Gemini (sortie structurée), identique à celui de la
/// Cloud Function `planCollection`.
final planningResponseSchema = Schema.object(
  properties: {
    'date': Schema.string(description: 'Date de collecte au format AAAA-MM-JJ'),
    'startTime': Schema.string(description: 'Heure de départ du dépôt, HH:MM'),
    'driverId': Schema.string(),
    'vehicleId': Schema.string(),
    'stops': Schema.array(
      items: Schema.object(
        properties: {
          'order': Schema.integer(),
          'requestId': Schema.string(),
          'plannedTime': Schema.string(description: 'Heure prévue, HH:MM'),
        },
        optionalProperties: ['plannedTime'],
      ),
    ),
    'estimatedFillRate':
        Schema.number(description: 'Colis / capacité, entre 0 et 1'),
    'rationale': Schema.string(description: 'Justification courte en français'),
  },
  optionalProperties: ['startTime', 'estimatedFillRate'],
);

Map<String, dynamic> decodeGeminiJson(String? text) {
  if (text == null || text.trim().isEmpty) {
    throw StateError('Réponse vide de Gemini');
  }
  final decoded = jsonDecode(text);
  if (decoded is! Map) throw StateError('Réponse de Gemini non JSON');
  return Map<String, dynamic>.from(decoded);
}

/// Appel de Gemini via Firebase AI Logic (Gemini Developer API). Aucune clé
/// d'API n'est présente dans l'application : l'accès passe par le projet
/// Firebase, où le service « AI Logic » est activé.
AiPromptCall firebaseAiLogicCall({List<String> models = geminiModels}) {
  final generativeModels = [
    for (final name in models)
      FirebaseAI.googleAI().generativeModel(
        model: name,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: planningResponseSchema,
          temperature: 0.2,
        ),
      ),
  ];
  return (prompt) async {
    Object? lastError;
    for (final model in generativeModels) {
      try {
        final response = await model.generateContent([Content.text(prompt)]);
        return decodeGeminiJson(response.text);
      } catch (e) {
        lastError = e;
      }
    }
    throw StateError('Gemini indisponible : $lastError');
  };
}
