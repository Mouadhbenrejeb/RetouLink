import '../../auth/domain/app_user.dart';

/// Magasin (`stores/{id}`). Les coordonnées serviront à la planification IA.
class Store {
  const Store({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;

  Map<String, dynamic> toMap() =>
      {'name': name, 'address': address, 'lat': lat, 'lng': lng};

  factory Store.fromMap(String id, Map<String, dynamic> map) => Store(
        id: id,
        name: map['name'] as String? ?? '',
        address: map['address'] as String? ?? '',
        lat: (map['lat'] as num?)?.toDouble() ?? 0,
        lng: (map['lng'] as num?)?.toDouble() ?? 0,
      );
}

/// Saisie du formulaire de création de compte (US19).
class NewUserInput {
  const NewUserInput({
    required this.name,
    required this.email,
    required this.password,
    required this.role,
    this.storeId,
  });

  final String name;
  final String email;
  final String password;
  final UserRole role;
  final String? storeId;

  List<String> validate() {
    final errors = <String>[];
    if (name.trim().isEmpty) errors.add('Le nom est obligatoire.');
    final mail = email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(mail)) {
      errors.add("L'adresse e-mail n'est pas valide.");
    }
    if (password.length < 6) {
      errors.add('Le mot de passe provisoire doit faire au moins 6 caractères.');
    }
    if (role == UserRole.store && (storeId == null || storeId!.isEmpty)) {
      errors.add('Un compte Magasin doit être lié à un magasin.');
    }
    return errors;
  }
}

class UserAdminException implements Exception {
  const UserAdminException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Gestion des comptes par l'administrateur.
abstract class UserAdminRepository {
  Stream<List<AppUser>> watchUsers();

  Stream<List<Store>> watchStores();

  /// Crée le compte d'authentification et le document `users/{uid}`.
  /// Lève [UserAdminException] en cas d'erreur (e-mail déjà utilisé…).
  Future<AppUser> createUser(NewUserInput input);
}
