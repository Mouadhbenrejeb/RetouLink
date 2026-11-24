import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../auth/domain/app_user.dart';
import '../domain/user_admin.dart';

/// Gestion des comptes avec Firebase.
///
/// Le compte est créé via une instance Firebase secondaire : ainsi
/// l'administrateur reste connecté sur l'instance principale.
class FirebaseUserAdminRepository implements UserAdminRepository {
  FirebaseUserAdminRepository(this._db);
  final FirebaseFirestore _db;

  @override
  Stream<List<AppUser>> watchUsers() =>
      _db.collection('users').snapshots().map((s) => s.docs
          .map((d) => AppUser.fromMap(d.id, d.data()))
          .toList()
        ..sort((a, b) {
          final byRole = a.role.index.compareTo(b.role.index);
          return byRole != 0 ? byRole : a.name.compareTo(b.name);
        }));

  @override
  Stream<List<Store>> watchStores() => _db.collection('stores').snapshots().map(
      (s) => s.docs.map((d) => Store.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.name.compareTo(b.name)));

  @override
  Future<AppUser> createUser(NewUserInput input) async {
    final errors = input.validate();
    if (errors.isNotEmpty) throw UserAdminException(errors.join('\n'));

    final secondary = await Firebase.initializeApp(
      name: 'admin-create-${DateTime.now().microsecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    try {
      final auth = FirebaseAuth.instanceFor(app: secondary);
      final UserCredential cred;
      try {
        cred = await auth.createUserWithEmailAndPassword(
            email: input.email.trim(), password: input.password);
      } on FirebaseAuthException catch (e) {
        throw UserAdminException(switch (e.code) {
          'email-already-in-use' => 'Un compte existe déjà avec cet e-mail.',
          'invalid-email' => "L'adresse e-mail n'est pas valide.",
          'weak-password' => 'Le mot de passe provisoire est trop faible.',
          _ => 'Création du compte impossible (${e.code}).',
        });
      }
      final user = AppUser(
        id: cred.user!.uid,
        name: input.name.trim(),
        email: input.email.trim().toLowerCase(),
        role: input.role,
        storeId: input.role == UserRole.store ? input.storeId : null,
      );
      // Écrit avec l'instance principale (l'administrateur), autorisée par les règles.
      await _db.collection('users').doc(user.id).set(user.toMap());
      await auth.signOut();
      return user;
    } finally {
      await secondary.delete();
    }
  }

  @override
  Future<AppUser> updateUser(String userId, UserUpdate update,
      {required AppUser by}) async {
    final ref = _db.collection('users').doc(userId);
    final doc = await ref.get();
    final data = doc.data();
    if (data == null) throw const UserAdminException('Compte introuvable.');
    final target = AppUser.fromMap(doc.id, data);
    final errors = update.validate(target: target, admin: by);
    if (errors.isNotEmpty) throw UserAdminException(errors.join('\n'));
    final updated = update.applyTo(target);
    await ref.update({
      'role': updated.role.name,
      'storeId': updated.storeId ?? FieldValue.delete(),
      'active': updated.active,
    });
    return updated;
  }
}
