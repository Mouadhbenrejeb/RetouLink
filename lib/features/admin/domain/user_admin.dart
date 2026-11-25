import '../../auth/domain/app_user.dart';
import '../../auth/domain/auth_repository.dart';

/// Magasin (`stores/{id}`). La zone et les coordonnées GPS servent au
/// regroupement et à la planification des collectes (US12, US13).
class Store {
  const Store({
    required this.id,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    this.zone = '',
  });

  final String id;
  final String name;
  final String address;
  final double lat;
  final double lng;

  /// Zone géographique, ex. « Gabès Nord ».
  final String zone;

  Store copyWith({String? id}) => Store(
      id: id ?? this.id, name: name, address: address, lat: lat, lng: lng, zone: zone);

  Map<String, dynamic> toMap() => {
        'name': name.trim(),
        'address': address.trim(),
        'lat': lat,
        'lng': lng,
        'zone': zone.trim(),
      };

  factory Store.fromMap(String id, Map<String, dynamic> map) => Store(
        id: id,
        name: map['name'] as String? ?? '',
        address: map['address'] as String? ?? '',
        lat: (map['lat'] as num?)?.toDouble() ?? 0,
        lng: (map['lng'] as num?)?.toDouble() ?? 0,
        zone: map['zone'] as String? ?? '',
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
    if (!isValidEmail(email)) {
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

/// Modification d'un compte par l'administrateur (US20) : rôle, magasin
/// rattaché et activation.
class UserUpdate {
  const UserUpdate({required this.role, this.storeId, required this.active});

  final UserRole role;
  final String? storeId;
  final bool active;

  /// Règles : l'administrateur ne peut ni se désactiver ni changer son
  /// propre rôle ; un compte Magasin reste lié à un magasin.
  List<String> validate({required AppUser target, required AppUser admin}) {
    final errors = <String>[];
    if (admin.role != UserRole.admin) {
      errors.add("Seul l'administrateur peut modifier un compte.");
    }
    if (target.id == admin.id) {
      if (!active) errors.add('Vous ne pouvez pas désactiver votre propre compte.');
      if (role != target.role) {
        errors.add('Vous ne pouvez pas modifier votre propre rôle.');
      }
    }
    if (role == UserRole.store && (storeId == null || storeId!.isEmpty)) {
      errors.add('Un compte Magasin doit être lié à un magasin.');
    }
    return errors;
  }

  /// Compte mis à jour (le magasin n'est conservé que pour le rôle Magasin).
  AppUser applyTo(AppUser user) => AppUser(
        id: user.id,
        name: user.name,
        email: user.email,
        role: role,
        storeId: role == UserRole.store ? storeId : null,
        active: active,
      );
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

  /// Modifie le rôle, le magasin ou l'activation d'un compte (US20).
  /// Lève [UserAdminException] si une règle n'est pas respectée.
  Future<AppUser> updateUser(String userId, UserUpdate update, {required AppUser by});
}
