import '../../admin/domain/user_admin.dart';

/// Véhicule de collecte (`vehicles/{id}`) : la capacité est exprimée en colis.
class Vehicle {
  const Vehicle({
    required this.id,
    required this.plate,
    required this.label,
    required this.capacityParcels,
    this.active = true,
  });

  final String id;

  /// Immatriculation, ex. `214 TU 5871`.
  final String plate;

  /// Type de véhicule, ex. « Fourgon Renault Master ».
  final String label;
  final int capacityParcels;

  /// Un véhicule inactif (maintenance…) n'est pas proposé à la planification.
  final bool active;

  Vehicle copyWith({String? id}) => Vehicle(
        id: id ?? this.id,
        plate: plate,
        label: label,
        capacityParcels: capacityParcels,
        active: active,
      );

  /// Règles de saisie (US21) : immatriculation et capacité obligatoires.
  List<String> validate() => [
        if (plate.trim().isEmpty) "L'immatriculation est obligatoire.",
        if (capacityParcels <= 0) 'La capacité doit être d\'au moins 1 colis.',
      ];

  Map<String, dynamic> toMap() => {
        'plate': plate.trim().toUpperCase(),
        'label': label.trim(),
        'capacityParcels': capacityParcels,
        'active': active,
      };

  factory Vehicle.fromMap(String id, Map<String, dynamic> map) => Vehicle(
        id: id,
        plate: map['plate'] as String? ?? '',
        label: map['label'] as String? ?? '',
        capacityParcels: (map['capacityParcels'] as num?)?.toInt() ?? 0,
        active: map['active'] as bool? ?? true,
      );
}

/// Chauffeur : compte de rôle Chauffeur complété par ses informations de
/// planification (téléphone, disponibilité), stockées dans `users/{uid}`.
class DriverProfile {
  const DriverProfile({
    required this.id,
    required this.name,
    this.phone = '',
    this.available = true,
  });

  /// uid du compte chauffeur.
  final String id;
  final String name;
  final String phone;

  /// Un chauffeur indisponible (congé…) n'est pas proposé à la planification.
  final bool available;

  DriverProfile copyWith({String? phone, bool? available}) => DriverProfile(
        id: id,
        name: name,
        phone: phone ?? this.phone,
        available: available ?? this.available,
      );

  List<String> validate() => [
        if (phone.trim().isNotEmpty &&
            !RegExp(r'^\+?[0-9 ]{8,15}$').hasMatch(phone.trim()))
          'Le numéro de téléphone n\'est pas valide.',
      ];
}

/// Point de départ et d'arrivée des tournées (`settings/depot`).
class Depot {
  const Depot({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String address;
  final double lat;
  final double lng;

  Map<String, dynamic> toMap() =>
      {'name': name, 'address': address, 'lat': lat, 'lng': lng};

  factory Depot.fromMap(Map<String, dynamic> map) => Depot(
        name: map['name'] as String? ?? 'Dépôt',
        address: map['address'] as String? ?? '',
        lat: (map['lat'] as num?)?.toDouble() ?? defaultDepot.lat,
        lng: (map['lng'] as num?)?.toDouble() ?? defaultDepot.lng,
      );
}

/// Dépôt utilisé tant que l'administrateur n'en a pas enregistré.
const defaultDepot = Depot(
  name: 'Dépôt fournisseur',
  address: 'Zone industrielle, Gabès',
  lat: 33.9180,
  lng: 10.0950,
);

/// Règles de saisie d'une position GPS.
List<String> validateCoordinates(double? lat, double? lng) => [
      if (lat == null || lat < -90 || lat > 90)
        'La latitude doit être comprise entre -90 et 90.',
      if (lng == null || lng < -180 || lng > 180)
        'La longitude doit être comprise entre -180 et 180.',
    ];

/// Règles de saisie d'un magasin (US21) : nom, adresse, zone et GPS.
List<String> validateStore(Store s) => [
      if (s.name.trim().isEmpty) 'Le nom du magasin est obligatoire.',
      if (s.address.trim().isEmpty) "L'adresse est obligatoire.",
      if (s.zone.trim().isEmpty) 'La zone géographique est obligatoire.',
      ...validateCoordinates(s.lat, s.lng),
    ];

class ResourceException implements Exception {
  const ResourceException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Données de planification gérées par l'administrateur (US21).
abstract class ResourcesRepository {
  Stream<List<Vehicle>> watchVehicles();

  /// Crée le véhicule si [Vehicle.id] est vide, sinon le met à jour.
  Future<Vehicle> saveVehicle(Vehicle vehicle);

  /// Comptes actifs de rôle Chauffeur, avec téléphone et disponibilité.
  Stream<List<DriverProfile>> watchDrivers();

  Future<void> saveDriver(DriverProfile driver);

  Stream<Depot> watchDepot();

  Future<void> saveDepot(Depot depot);

  /// Crée le magasin si [Store.id] est vide, sinon le met à jour.
  Future<Store> saveStore(Store store);
}
