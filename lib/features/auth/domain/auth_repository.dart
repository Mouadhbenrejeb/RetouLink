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

  /// Envoie un lien de réinitialisation du mot de passe (US04).
  ///
  /// Ne révèle jamais si un compte existe pour cette adresse : seules une
  /// adresse mal formée ou une erreur réseau lèvent [AuthException].
  Future<void> sendPasswordReset(String email);
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Vérifie le format d'une adresse e-mail.
bool isValidEmail(String email) => _emailPattern.hasMatch(email.trim());

/// Message affiché après une demande de réinitialisation, que le compte
/// existe ou non.
const passwordResetConfirmation =
    'Si un compte est associé à cette adresse, un e-mail contenant un lien de '
    'réinitialisation vient de lui être envoyé. Pensez à vérifier vos courriers indésirables.';
