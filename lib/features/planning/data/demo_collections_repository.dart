import 'package:flutter/foundation.dart';

import '../../../core/demo/demo_database.dart';
import '../../auth/domain/app_user.dart';
import '../../notifications/domain/app_notification.dart';
import '../../driver/domain/tour.dart';
import '../../returns/domain/return_request.dart';
import '../domain/collection.dart';
import '../domain/planning.dart';
import '../domain/resources.dart';

class DemoCollectionsRepository implements CollectionsRepository {
  DemoCollectionsRepository(this._db, {NotificationsRepository? notifications})
      : _notifications = notifications;
  final DemoDatabase _db;

  /// Notifications des changements de statut (US18).
  final NotificationsRepository? _notifications;

  Future<void> _notify(List<AppNotification> list) async {
    try {
      await _notifications?.send(list);
    } catch (e) {
      debugPrint('Notification non envoyée : $e');
    }
  }

  @override
  Stream<List<Collection>> watchCollections() => _db.watch(
      () => _db.collections.values.toList()..sort((a, b) => a.date.compareTo(b.date)));

  @override
  Stream<Collection?> watchCollection(String id) => _db.watch(() => _db.collections[id]);

  @override
  Stream<List<Collection>> watchDriverCollections(String driverId) => _db.watch(() =>
      _db.collections.values.where((c) => c.driverId == driverId).toList()
        ..sort((a, b) => a.date.compareTo(b.date)));

  @override
  Future<StopUpdate> updateStop(
      String collectionId, int order, StopAction action, AppUser driver,
      {String? comment}) async {
    final current = _db.collections[collectionId];
    if (current == null) throw TourException('Collecte introuvable : $collectionId');
    final update = decideStopUpdate(current, order, action, driver: driver, comment: comment);
    final change = update.requestChange;
    if (change != null) {
      final r = _db.requests[update.stop.requestId];
      if (r == null || !r.status.canBeCollected) {
        throw TourException('La demande ${update.stop.ref} n\'est pas « Planifiée ».');
      }
      _db.requests[r.id] = r.collected(change);
    }
    _db.collections[collectionId] = update.collection;
    _db.notify();
    await _notify(notificationsForStopUpdate(update, driver));
    return update;
  }

  @override
  Future<Collection> reassignDriver(String collectionId, DriverProfile driver, AppUser by) async {
    final current = _db.collections[collectionId];
    if (current == null) throw TourException('Collecte introuvable : $collectionId');
    final c = decideReassign(current, driver, by, all: _db.collections.values);
    _db.collections[collectionId] = c;
    _db.notify();
    await _notify(notificationsForReassign(c, by));
    return c;
  }

  @override
  Future<Collection> respondToMission(String collectionId, AppUser driver,
      {required bool accept, String? reason}) async {
    final current = _db.collections[collectionId];
    if (current == null) throw TourException('Collecte introuvable : $collectionId');
    final c = decideDriverResponse(current, driver, accept: accept, reason: reason);
    _db.collections[collectionId] = c;
    _db.notify();
    await _notify(notificationsForDriverResponse(c, driver));
    return c;
  }

  @override
  Future<Collection> acceptProposal(PlanningProposal proposal, AppUser by) async {
    checkCanAccept(proposal, by);
    final now = DateTime.now();
    final collection = Collection.fromProposal(proposal,
        id: _db.nextId('col'),
        by: by.name,
        byUid: by.id,
        at: now,
        authors: {
          for (final s in proposal.stops)
            if (_db.requests[s.requestId] != null)
              s.requestId: _db.requests[s.requestId]!.createdBy,
        });
    final busy = busyFrom(_db.collections.values);
    final day = dayOf(collection.date);
    if (busy.drivers[day]?.contains(collection.driverId) ?? false) {
      throw PlanningException('${collection.driverName} a déjà une collecte ce jour-là.');
    }
    if (busy.vehicles[day]?.contains(collection.vehicleId) ?? false) {
      throw PlanningException(
          'Le véhicule ${collection.vehiclePlate} est déjà pris ce jour-là.');
    }
    // Toutes les demandes sont vérifiées avant la moindre écriture.
    final updates = <String, ReturnRequest>{};
    for (final s in proposal.stops) {
      final r = _db.requests[s.requestId];
      if (r == null) throw PlanningException('Demande introuvable : ${s.ref}');
      updates[r.id] =
          r.planned(decidePlanning(r, collection, by: by.name, at: now), collection.id);
    }
    _db.collections[collection.id] = collection;
    _db.requests.addAll(updates);
    _db.notify();
    await _notify(notificationsForCollectionAccepted(collection, by, at: now));
    return collection;
  }
}
