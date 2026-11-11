import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'app.dart';
import 'core/demo/demo_database.dart';
import 'core/providers.dart';
import 'firebase_options.dart';

/// `flutter run --dart-define=DEMO=true` force le mode démo.
const _forceDemo = bool.fromEnvironment('DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ProviderScope(overrides: await _resolveOverrides(), child: const RetouLinkApp()));
}

/// Firebase si `flutterfire configure` a été lancé, sinon mode démo.
Future<List<Override>> _resolveOverrides() async {
  if (!_forceDemo) {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options != null) {
        await Firebase.initializeApp(options: options);
        return firebaseOverrides();
      }
    } catch (e) {
      debugPrint('Firebase indisponible, passage en mode démo : $e');
    }
  }
  return demoOverrides(DemoDatabase.seeded());
}
