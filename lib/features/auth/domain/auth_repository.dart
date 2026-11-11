import 'app_user.dart';

/// Erreur d'authentification avec un message prêt à afficher.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Accès à l'authentification (Firebase Auth ou démo).
abstract class AuthRepository {
  /// Émet l'utilisateur connecté (ou `null`) puis chaque changement.
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  /// Lève [AuthException] si les identifiants sont invalides ou le compte désactivé.
  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();
}
