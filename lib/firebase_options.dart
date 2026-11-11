// Fichier provisoire : Firebase n'est pas encore configuré.
//
// Tant que ce fichier renvoie `null`, l'application démarre en MODE DÉMO
// (données en mémoire). Pour connecter un vrai projet Firebase :
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project=<id-du-projet>
//
// La commande remplace ce fichier par la configuration générée
// (`DefaultFirebaseOptions.currentPlatform`). Voir README.md.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions? get currentPlatform => null;
}
