import '../../../core/demo/demo_database.dart';
import '../../admin/domain/user_admin.dart';
import '../../auth/domain/app_user.dart';
import '../domain/resources.dart';

class DemoResourcesRepository implements ResourcesRepository {
  DemoResourcesRepository(this._db);
  final DemoDatabase _db;

  @override
  Stream<List<Vehicle>> watchVehicles() => _db.watch(() =>
      _db.vehicles.values.toList()..sort((a, b) => a.plate.compareTo(b.plate)));

  @override
  Future<Vehicle> saveVehicle(Vehicle vehicle) async {
    final errors = vehicle.validate();
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    final plate = vehicle.plate.trim().toUpperCase();
    if (_db.vehicles.values.any((v) => v.id != vehicle.id && v.plate == plate)) {
      throw const ResourceException('Un véhicule existe déjà avec cette immatriculation.');
    }
    final saved = Vehicle.fromMap(
        vehicle.id.isEmpty ? _db.nextId('veh') : vehicle.id, vehicle.toMap());
    _db.vehicles[saved.id] = saved;
    _db.notify();
    return saved;
  }

  @override
  Stream<List<DriverProfile>> watchDrivers() => _db.watch(() => [
        for (final a in _db.accounts.values)
          if (a.user.role == UserRole.driver && a.user.active)
            DriverProfile(
              id: a.user.id,
              name: a.user.name,
              phone: _db.driverDetails[a.user.id]?.phone ?? '',
              available: _db.driverDetails[a.user.id]?.available ?? true,
            ),
      ]..sort((a, b) => a.name.compareTo(b.name)));

  @override
  Future<void> saveDriver(DriverProfile driver) async {
    final errors = driver.validate();
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    _db.driverDetails[driver.id] =
        DriverDetails(phone: driver.phone.trim(), available: driver.available);
    _db.notify();
  }

  @override
  Stream<Depot> watchDepot() => _db.watch(() => _db.depot);

  @override
  Future<void> saveDepot(Depot depot) async {
    final errors = validateCoordinates(depot.lat, depot.lng);
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    _db.depot = depot;
    _db.notify();
  }

  @override
  Future<Store> saveStore(Store store) async {
    final errors = validateStore(store);
    if (errors.isNotEmpty) throw ResourceException(errors.join('\n'));
    final saved = Store.fromMap(
        store.id.isEmpty ? _db.nextId('store') : store.id, store.toMap());
    _db.stores[saved.id] = saved;
    _db.notify();
    return saved;
  }
}
