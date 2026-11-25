import 'package:cloud_functions/cloud_functions.dart';

import '../domain/ai_planning.dart';

/// Région de déploiement de la Cloud Function (la plus proche de la Tunisie).
const functionsRegion = 'europe-west1';

/// Appel de la Cloud Function callable `planCollection` (voir `functions/`).
/// Le jeton Firebase de l'utilisateur est joint automatiquement : la fonction
/// vérifie le rôle avant d'interroger Gemini.
AiCall firebasePlanCollectionCall(FirebaseFunctions functions) => (payload) async {
      final callable = functions.httpsCallable(
        'planCollection',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 30)),
      );
      final result = await callable.call<Object?>(payload);
      final data = result.data;
      if (data is! Map) throw StateError('Réponse inattendue de planCollection');
      return Map<String, dynamic>.from(data);
    };
