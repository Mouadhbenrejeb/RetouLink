import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Authentification Firebase ; le rôle est lu dans `users/{uid}`.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> authStateChanges() =>
      _auth.authStateChanges().asyncMap((user) async {
        _current = user == null ? null : await _loadActiveProfile(user.uid);
        return _current;
      });

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    final UserCredential cred;
    try {
      cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
    final profile = await _loadActiveProfile(cred.user!.uid);
    if (profile == null) {
      await _auth.signOut();
      throw const AuthException(
          "Ce compte est désactivé ou n'a pas de rôle. Contactez l'administrateur.");
    }
    _current = profile;
    return profile;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    await _auth.signOut();
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    if (!isValidEmail(email)) {
      throw const AuthException("L'adresse e-mail n'est pas valide.");
    }
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // « user-not-found » est ignoré : la réponse reste la même que le
      // compte existe ou non.
      if (e.code == 'invalid-email' ||
          e.code == 'network-request-failed' ||
          e.code == 'too-many-requests') {
        throw AuthException(_message(e.code));
      }
    }
  }

  Future<AppUser?> _loadActiveProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data();
    if (data == null) return null;
    final user = AppUser.fromMap(doc.id, data);
    return user.active ? user : null;
  }

  static String _message(String code) => switch (code) {
        'invalid-email' => "L'adresse e-mail n'est pas valide.",
        'user-disabled' =>
          "Ce compte est désactivé. Contactez l'administrateur.",
        'too-many-requests' =>
          'Trop de tentatives. Réessayez dans quelques minutes.',
        'network-request-failed' =>
          'Pas de connexion internet. Vérifiez votre réseau.',
        _ => 'E-mail ou mot de passe incorrect.',
      };
}
