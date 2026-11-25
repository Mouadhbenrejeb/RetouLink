import 'package:cloud_firestore/cloud_firestore.dart';

import '../../admin/domain/user_admin.dart';
import '../domain/resources.dart';

/// Véhicules (`vehicles`), chauffeurs (`users` de rôle driver), dépôt
/// (`settings/depot`) et magasins (`stores`) dans Cloud Firestore.
class FirebaseResourcesRepository implements ResourcesRepository {
  FirebaseResourcesRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _vehicles =>
      _db.collection('vehicles');

  DocumentReference<Map<String, dynamic>> get _depot =>
      _db.collection('settings').doc('depot');

  @override
  Stream<List<Vehicle>> watchVehicles() => _vehicles.snapshots().map((s) =>
      s.docs.map((d) => Vehicle.fromMap(d.id, d.data())).toList()
        ..sort((a, b) => a.plate.compareTo(b.plate)));

  @override
  Future<Vehicle> saveVehicle(Vehicle vehicle) async {
    final errors = vehicle.validate();
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    final doc = vehicle.id.isEmpty ? _vehicles.doc() : _vehicles.doc(vehicle.id);
    final plate = vehicle.plate.trim().toUpperCase();
    final same = await _vehicles.where('plate', isEqualTo: plate).get();
    if (same.docs.any((d) => d.id != doc.id)) {
      throw const ResourceException('Un véhicule existe déjà avec cette immatriculation.');
    }
    await doc.set(vehicle.toMap());
    return Vehicle.fromMap(doc.id, vehicle.toMap());
  }

  /// La requête filtre sur le rôle : c'est ce que vérifient les règles
  /// pour autoriser le fournisseur à lire les comptes chauffeurs.
  @override
  Stream<List<DriverProfile>> watchDrivers() => _db
      .collection('users')
      .where('role', isEqualTo: 'driver')
      .snapshots()
      .map((s) => [
            for (final d in s.docs)
              if (d.data()['active'] as bool? ?? true)
                DriverProfile(
                  id: d.id,
                  name: d.data()['name'] as String? ?? '',
                  phone: d.data()['phone'] as String? ?? '',
                  available: d.data()['available'] as bool? ?? true,
                ),
          ]..sort((a, b) => a.name.compareTo(b.name)));

  @override
  Future<void> saveDriver(DriverProfile driver) async {
    final errors = driver.validate();
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    await _db.collection('users').doc(driver.id).update(
        {'phone': driver.phone.trim(), 'available': driver.available});
  }

  @override
  Stream<Depot> watchDepot() => _depot.snapshots().map((d) {
        final data = d.data();
        return data == null ? defaultDepot : Depot.fromMap(data);
      });

  @override
  Future<void> saveDepot(Depot depot) async {
    final errors = validateCoordinates(depot.lat, depot.lng);
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    await _depot.set(depot.toMap());
  }

  @override
  Future<Store> saveStore(Store store) async {
    final errors = validateStore(store);
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    final stores = _db.collection('stores');
    final doc = store.id.isEmpty ? stores.doc() : stores.doc(store.id);
    await doc.set(store.toMap(), SetOptions(merge: true));
    return Store.fromMap(doc.id, store.toMap());
  }
}
