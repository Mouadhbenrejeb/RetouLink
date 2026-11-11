// Configuration Firebase du projet « retoulink » (console Firebase).
//
// Android et Web sont enregistrés. Sur une autre plateforme (iOS…),
// `currentPlatform` renvoie `null` et l'application démarre en MODE DÉMO.
// Pour forcer le mode démo : flutter run --dart-define=DEMO=true
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    return null;
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAJpBdnOiZpQT36DQwh1Y2pBrR5_VMlJCQ',
    appId: '1:155187597153:web:cddcb4a8e588f10c9f7f20',
    messagingSenderId: '155187597153',
    projectId: 'retoulink',
    authDomain: 'retoulink.firebaseapp.com',
    storageBucket: 'retoulink.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAJpBdnOiZpQT36DQwh1Y2pBrR5_VMlJCQ',
    appId: '1:155187597153:android:0d93347bf6d7f74e9f7f20',
    messagingSenderId: '155187597153',
    projectId: 'retoulink',
    storageBucket: 'retoulink.firebasestorage.app',
  );
}
