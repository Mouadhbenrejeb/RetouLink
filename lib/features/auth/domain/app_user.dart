/// Rôles de l'application (cahier des charges §2).
enum UserRole {
  store('Magasin', '/magasin'),
  supplier('Fournisseur', '/fournisseur'),
  driver('Chauffeur', '/chauffeur'),
  admin('Administrateur', '/admin');

  const UserRole(this.label, this.homePath);

  /// Libellé affiché en français.
  final String label;

  /// Page d'accueil de l'espace du rôle (et préfixe des routes autorisées).
  final String homePath;

  static UserRole fromName(String? name) => UserRole.values.firstWhere(
        (r) => r.name == name,
        orElse: () => throw FormatException('Rôle inconnu : $name'),
      );
}

/// Utilisateur connecté, tel que stocké dans `users/{uid}`.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.storeId,
    this.active = true,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;

  /// Magasin rattaché (uniquement pour le rôle [UserRole.store]).
  final String? storeId;
  final bool active;

  AppUser copyWith({bool? active, UserRole? role, String? storeId}) => AppUser(
        id: id,
        name: name,
        email: email,
        role: role ?? this.role,
        storeId: storeId ?? this.storeId,
        active: active ?? this.active,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'role': role.name,
        if (storeId != null) 'storeId': storeId,
        'active': active,
      };

  factory AppUser.fromMap(String id, Map<String, dynamic> map) => AppUser(
        id: id,
        name: map['name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        role: UserRole.fromName(map['role'] as String?),
        storeId: map['storeId'] as String?,
        active: map['active'] as bool? ?? true,
      );
}
