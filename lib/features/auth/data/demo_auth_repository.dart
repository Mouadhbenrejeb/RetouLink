import '../../../core/demo/demo_database.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._db);
  final DemoDatabase _db;

  @override
  AppUser? get currentUser => _db.sessionUser;

  @override
  Stream<AppUser?> authStateChanges() => _db.watch(() => _db.sessionUser);

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    final mail = email.trim().toLowerCase();
    final match = _db.accounts.values
        .where((a) => a.user.email.toLowerCase() == mail)
        .firstOrNull;
    if (match == null || match.password != password) {
      throw const AuthException('E-mail ou mot de passe incorrect.');
    }
    if (!match.user.active) {
      throw const AuthException(
          "Ce compte est désactivé. Contactez l'administrateur.");
    }
    _db.sessionUser = match.user;
    _db.notify();
    return match.user;
  }

  /// Mode démo : aucun e-mail n'est envoyé, la réponse est simulée.
  @override
  Future<void> sendPasswordReset(String email) async {
    if (!isValidEmail(email)) {
      throw const AuthException("L'adresse e-mail n'est pas valide.");
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<void> signOut() async {
    _db.sessionUser = null;
    _db.notify();
  }
}
