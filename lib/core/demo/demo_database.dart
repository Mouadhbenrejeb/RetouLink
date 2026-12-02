import 'dart:async';

import '../../features/admin/domain/user_admin.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/notifications/domain/app_notification.dart';
import '../../features/planning/domain/collection.dart';
import '../../features/planning/domain/geo.dart';
import '../../features/planning/domain/planning.dart';
import '../../features/planning/domain/resources.dart';
import '../../features/returns/domain/return_request.dart';

/// Collecte du jour de la démo, attribuée à chauffeur@retoulink.tn (US16).
const demoTourId = 'col-today';

/// Mot de passe de tous les comptes de démonstration.
const demoPassword = 'demo123';

class DemoAccount {
  DemoAccount(this.user, this.password);
  AppUser user;
  final String password;
}

/// Zones géographiques des magasins de démonstration.
const zoneGabesVille = 'Gabès Ville';
const zoneGabesNord = 'Gabès Nord';
const zoneElHamma = 'El Hamma';
const zoneSud = 'Mareth – Médenine';

/// Informations de planification d'un chauffeur (mode démo).
class DriverDetails {
  const DriverDetails({this.phone = '', this.available = true});
  final String phone;
  final bool available;
}

/// Base de données en mémoire utilisée en mode démo (sans projet Firebase).
/// Chaque modification notifie les flux ouverts, comme Firestore en temps réel.
class DemoDatabase {
  DemoDatabase._();

  final Map<String, DemoAccount> accounts = {};
  final Map<String, Store> stores = {};
  final Map<String, ReturnRequest> requests = {};
  final Map<String, Vehicle> vehicles = {};
  final Map<String, Collection> collections = {};
  final Map<String, AppNotification> notifications = {};

  /// Téléphone et disponibilité des chauffeurs (par uid).
  final Map<String, DriverDetails> driverDetails = {};
  Depot depot = defaultDepot;
  int lastRefNumber = 0;
  AppUser? sessionUser;

  final _changes = StreamController<void>.broadcast();
  int _ids = 0;

  String nextId(String prefix) => '$prefix-${++_ids}';

  void notify() => _changes.add(null);

  /// Émet la valeur courante puis la nouvelle valeur à chaque modification.
  Stream<T> watch<T>(T Function() read) {
    StreamSubscription<void>? sub;
    late final StreamController<T> controller;
    controller = StreamController<T>(
      onListen: () {
        controller.add(read());
        sub = _changes.stream.listen((_) => controller.add(read()));
      },
      onPause: () => sub?.pause(),
      onResume: () => sub?.resume(),
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  void dispose() => _changes.close();

  /// Jeu de données de démonstration (magasins de la région de Gabès).
  factory DemoDatabase.seeded({DateTime? now}) {
    final db = DemoDatabase._();
    final today = now ?? DateTime.now();
    DateTime daysAgo(int d, [int h = 9]) =>
        DateTime(today.year, today.month, today.day - d, h, 30);

    for (final s in const [
      Store(
          id: 'store-gabes',
          name: 'Magasin Gabès Centre',
          address: 'Av. Habib Bourguiba, Gabès',
          lat: 33.8815,
          lng: 10.0982,
          zone: zoneGabesVille),
      Store(
          id: 'store-chenini',
          name: 'Magasin Chenini',
          address: 'Route de Chenini, Gabès',
          lat: 33.8735,
          lng: 10.0640,
          zone: zoneGabesVille),
      Store(
          id: 'store-ghannouch',
          name: 'Magasin Ghannouch',
          address: 'Av. de la République, Ghannouch',
          lat: 33.9330,
          lng: 10.0670,
          zone: zoneGabesNord),
      Store(
          id: 'store-metouia',
          name: 'Magasin Métouia',
          address: 'Av. Habib Bourguiba, Métouia',
          lat: 33.9600,
          lng: 10.0000,
          zone: zoneGabesNord),
      Store(
          id: 'store-elhamma',
          name: 'Magasin El Hamma',
          address: 'Av. de la Liberté, El Hamma',
          lat: 33.8890,
          lng: 9.7960,
          zone: zoneElHamma),
      Store(
          id: 'store-mareth',
          name: 'Magasin Mareth',
          address: 'Centre-ville, Mareth',
          lat: 33.6333,
          lng: 10.2967,
          zone: zoneSud),
      Store(
          id: 'store-medenine',
          name: 'Magasin Médenine Nord',
          address: 'Route de Gabès, Médenine',
          lat: 33.3549,
          lng: 10.5055,
          zone: zoneSud),
    ]) {
      db.stores[s.id] = s;
    }

    for (final v in const [
      Vehicle(
          id: 'veh-partner',
          plate: '214 TU 5871',
          label: 'Fourgonnette Peugeot Partner',
          capacityParcels: 8),
      Vehicle(
          id: 'veh-master',
          plate: '198 TU 3302',
          label: 'Fourgon Renault Master',
          capacityParcels: 15),
      Vehicle(
          id: 'veh-isuzu',
          plate: '225 TU 1046',
          label: 'Camion Isuzu 3,5 t',
          capacityParcels: 30),
      Vehicle(
          id: 'veh-daily',
          plate: '176 TU 9420',
          label: 'Fourgon Iveco Daily (maintenance)',
          capacityParcels: 20,
          active: false),
    ]) {
      db.vehicles[v.id] = v;
    }

    void account(AppUser u) => db.accounts[u.id] = DemoAccount(u, demoPassword);
    account(const AppUser(
        id: 'u-store',
        name: 'Magasin Gabès Centre',
        email: 'magasin@retoulink.tn',
        role: UserRole.store,
        storeId: 'store-gabes'));
    account(const AppUser(
        id: 'u-store2',
        name: 'Magasin Médenine Nord',
        email: 'medenine@retoulink.tn',
        role: UserRole.store,
        storeId: 'store-medenine'));
    account(const AppUser(
        id: 'u-supplier',
        name: 'Responsable logistique',
        email: 'fournisseur@retoulink.tn',
        role: UserRole.supplier));
    account(const AppUser(
        id: 'u-driver',
        name: 'Karim B.',
        email: 'chauffeur@retoulink.tn',
        role: UserRole.driver));
    account(const AppUser(
        id: 'u-driver2',
        name: 'Sami Trabelsi',
        email: 'chauffeur2@retoulink.tn',
        role: UserRole.driver));
    account(const AppUser(
        id: 'u-driver3',
        name: 'Hichem Mansouri',
        email: 'chauffeur3@retoulink.tn',
        role: UserRole.driver));
    db.driverDetails['u-driver'] =
        const DriverDetails(phone: '+216 98 123 456', available: true);
    db.driverDetails['u-driver2'] =
        const DriverDetails(phone: '+216 97 654 321', available: true);
    // En congé : n'est pas proposé à la planification.
    db.driverDetails['u-driver3'] =
        const DriverDetails(phone: '+216 55 908 117', available: false);
    account(const AppUser(
        id: 'u-admin',
        name: 'Administrateur',
        email: 'admin@retoulink.tn',
        role: UserRole.admin));

    ReturnRequest req({
      required int number,
      required String storeId,
      required String createdBy,
      required DateTime at,
      required List<ReturnItem> items,
      required int parcels,
      List<StatusChange> later = const [],
      String? comment,
    }) {
      var r = ReturnRequest(
        id: 'req-$number',
        ref: formatReturnRef(number),
        storeId: storeId,
        storeName: db.stores[storeId]!.name,
        createdBy: createdBy,
        createdAt: at,
        status: ReturnStatus.pending,
        items: items,
        parcels: parcels,
        comment: comment,
        history: [
          StatusChange(status: ReturnStatus.pending, by: db.stores[storeId]!.name, at: at),
        ],
      );
      for (final c in later) {
        r = r.applying(c);
      }
      return r;
    }

    const supplier = 'Responsable logistique';
    final seeded = [
      req(
        number: 132,
        storeId: 'store-gabes',
        createdBy: 'u-store',
        at: daysAgo(12),
        parcels: 2,
        items: const [
          ReturnItem(
              productName: 'Jus d\'orange 1 L',
              productRef: 'JO-100',
              quantity: 12,
              reason: ReturnReason.damaged),
        ],
        later: [
          StatusChange(
              status: ReturnStatus.rejected,
              by: supplier,
              at: daysAgo(11),
              note: 'Produit hors garantie de retour (plus de 30 jours).'),
        ],
      ),
      req(
        number: 141,
        storeId: 'store-gabes',
        createdBy: 'u-store',
        at: daysAgo(6),
        parcels: 3,
        items: const [
          ReturnItem(
              productName: 'Fromage frais 200 g',
              productRef: 'FF-200',
              quantity: 10,
              reason: ReturnReason.shortDate),
          ReturnItem(
              productName: 'Beurre doux 250 g',
              productRef: 'BD-250',
              quantity: 4,
              reason: ReturnReason.unsold),
        ],
        later: [
          StatusChange(status: ReturnStatus.approved, by: supplier, at: daysAgo(5)),
        ],
      ),
      req(
        number: 145,
        storeId: 'store-medenine',
        createdBy: 'u-store2',
        at: daysAgo(3),
        parcels: 1,
        items: const [
          ReturnItem(
              productName: 'Eau minérale 1,5 L (pack de 6)',
              productRef: 'EM-156',
              quantity: 8,
              reason: ReturnReason.deliveryError),
        ],
      ),
      req(
        number: 146,
        storeId: 'store-gabes',
        createdBy: 'u-store',
        at: daysAgo(3, 11),
        parcels: 1,
        items: const [
          ReturnItem(
              productName: 'Yaourt nature 500 g',
              productRef: 'YN-500',
              quantity: 6,
              reason: ReturnReason.shortDate),
        ],
        later: [
          StatusChange(
              status: ReturnStatus.correction,
              by: supplier,
              at: daysAgo(2),
              note: 'Merci de préciser le numéro de lot du yaourt nature 500 g.'),
        ],
      ),
      req(
        number: 148,
        storeId: 'store-gabes',
        createdBy: 'u-store',
        at: daysAgo(1),
        parcels: 3,
        comment: 'Disponible le matin uniquement.',
        items: const [
          ReturnItem(
              productName: 'Yaourt nature 500 g',
              productRef: 'YN-500',
              quantity: 8,
              reason: ReturnReason.shortDate),
          ReturnItem(
              productName: 'Lait demi-écrémé 1 L',
              productRef: 'LD-1000',
              quantity: 6,
              reason: ReturnReason.damaged),
          ReturnItem(
              productName: 'Fromage frais 200 g',
              productRef: 'FF-200',
              quantity: 3,
              reason: ReturnReason.deliveryError),
          ReturnItem(
              productName: 'Beurre doux 250 g',
              productRef: 'BD-250',
              quantity: 1,
              reason: ReturnReason.unsold),
        ],
      ),
      // Demandes validées à planifier (US12), une par magasin de la région.
      for (final (number, storeId, days, parcels, product, ref, qty) in const [
        (135, 'store-ghannouch', 4, 4, 'Lait demi-écrémé 1 L', 'LD-1000', 24),
        (137, 'store-metouia', 4, 2, 'Jus d\'orange 1 L', 'JO-100', 10),
        (138, 'store-elhamma', 5, 3, 'Fromage frais 200 g', 'FF-200', 15),
        (139, 'store-mareth', 5, 5, 'Eau minérale 1,5 L (pack de 6)', 'EM-156', 20),
        (142, 'store-medenine', 4, 4, 'Yaourt nature 500 g', 'YN-500', 18),
        (143, 'store-chenini', 3, 2, 'Beurre doux 250 g', 'BD-250', 8),
      ])
        req(
          number: number,
          storeId: storeId,
          createdBy: storeId == 'store-medenine' ? 'u-store2' : 'u-$storeId',
          at: daysAgo(days, 10),
          parcels: parcels,
          items: [
            ReturnItem(
                productName: product,
                productRef: ref,
                quantity: qty,
                reason: ReturnReason.unsold),
          ],
          later: [
            StatusChange(
                status: ReturnStatus.approved, by: supplier, at: daysAgo(days - 1)),
          ],
        ),
      // Historique (US22) : demandes déjà collectées ou refusées, sur
      // plusieurs mois, pour le tableau de bord statistique.
      for (final (number, storeId, days, parcels, items, collected, delayH) in const [
        (101, 'store-elhamma', 120, 3,
            [('Lait demi-écrémé 1 L', 'LD-1000', 12, ReturnReason.unsold)], true, 6),
        (104, 'store-chenini', 150, 2,
            [('Fromage frais 200 g', 'FF-200', 10, ReturnReason.shortDate)], true, 30),
        (106, 'store-ghannouch', 200, 4,
            [('Eau minérale 1,5 L (pack de 6)', 'EM-156', 20, ReturnReason.deliveryError)],
            false, 48),
        (110, 'store-medenine', 40, 4,
            [('Fromage frais 200 g', 'FF-200', 16, ReturnReason.shortDate)], true, 4),
        (112, 'store-ghannouch', 52, 3, [
          ('Beurre doux 250 g', 'BD-250', 10, ReturnReason.unsold),
          ('Lait demi-écrémé 1 L', 'LD-1000', 8, ReturnReason.damaged),
        ], true, 26),
        (114, 'store-metouia', 60, 2,
            [('Yaourt nature 500 g', 'YN-500', 9, ReturnReason.shortDate)], false, 3),
        (116, 'store-mareth', 75, 5,
            [('Eau minérale 1,5 L (pack de 6)', 'EM-156', 24, ReturnReason.deliveryError)],
            true, 20),
        (118, 'store-medenine', 85, 2,
            [('Jus d\'orange 1 L', 'JO-100', 8, ReturnReason.damaged)], true, 7),
        (120, 'store-chenini', 24, 3, [
          ('Lait demi-écrémé 1 L', 'LD-1000', 14, ReturnReason.damaged),
          ('Yaourt nature 500 g', 'YN-500', 6, ReturnReason.shortDate),
        ], true, 5),
        (122, 'store-mareth', 18, 2,
            [('Eau minérale 1,5 L (pack de 6)', 'EM-156', 12, ReturnReason.deliveryError)],
            true, 22),
        (123, 'store-elhamma', 15, 1,
            [('Jus d\'orange 1 L', 'JO-100', 6, ReturnReason.damaged)], false, 20),
      ])
        req(
          number: number,
          storeId: storeId,
          createdBy: storeId == 'store-medenine' ? 'u-store2' : 'u-$storeId',
          at: daysAgo(days, 9),
          parcels: parcels,
          items: [
            for (final (product, ref, qty, reason) in items)
              ReturnItem(
                  productName: product, productRef: ref, quantity: qty, reason: reason),
          ],
          later: collected
              ? [
                  StatusChange(
                      status: ReturnStatus.approved,
                      by: supplier,
                      at: daysAgo(days, 9).add(Duration(hours: delayH))),
                  StatusChange(
                      status: ReturnStatus.planned,
                      by: supplier,
                      at: daysAgo(days - 2, 16),
                      note: 'Collecte du ${frenchDate(daysAgo(days - 3))} · '
                          'Hichem Mansouri · 225 TU 1046'),
                  StatusChange(
                      status: ReturnStatus.collected,
                      by: 'Hichem Mansouri',
                      at: daysAgo(days - 3, 10)),
                ]
              : [
                  StatusChange(
                      status: ReturnStatus.rejected,
                      by: supplier,
                      at: daysAgo(days, 9).add(Duration(hours: delayH)),
                      note: 'Retour hors délai contractuel.'),
                ],
        ),
    ];
    for (final r in seeded) {
      db.requests[r.id] = r;
    }
    db.lastRefNumber = 148;
    db._seedDriverTour(today, daysAgo);
    db._seedNotifications(daysAgo);
    return db;
  }

  /// Notifications de démonstration (US18) : une lue, deux non lues.
  void _seedNotifications(DateTime Function(int d, [int h]) daysAgo) {
    for (final n in [
      AppNotification(
          userId: 'u-store',
          title: 'RET-0141 : Validée',
          body: 'Votre demande a été validée par Responsable logistique.',
          requestId: 'req-141',
          createdAt: daysAgo(5),
          read: true,
          createdBy: 'u-supplier'),
      AppNotification(
          userId: 'u-store',
          title: 'RET-0146 : À corriger',
          body: 'Correction demandée : Merci de préciser le numéro de lot du '
              'yaourt nature 500 g.',
          requestId: 'req-146',
          createdAt: daysAgo(2),
          createdBy: 'u-supplier'),
      AppNotification(
          userId: 'u-driver',
          title: 'Nouvelle collecte attribuée',
          body: "Aujourd'hui · 4 arrêts · 8 colis · 214 TU 5871",
          collectionId: demoTourId,
          createdAt: daysAgo(1, 16),
          createdBy: 'u-supplier'),
    ]) {
      final id = nextId('notif');
      notifications[id] = n.copyWith(id: id);
    }
  }

  /// Tournée du jour de Karim B. (US16, US17) : 4 magasins de Gabès,
  /// demandes « Planifiées » rattachées à la collecte.
  void _seedDriverTour(DateTime today, DateTime Function(int d, [int h]) daysAgo) {
    const supplier = 'Responsable logistique';
    const collectionId = demoTourId;
    final day = DateTime(today.year, today.month, today.day);
    final accepted = daysAgo(1, 16);
    final stopsData = const [
      (125, 'store-gabes', 'u-store', 2, 'Lait demi-écrémé 1 L', 'LD-1000', 12, '08:30'),
      (126, 'store-chenini', 'u-store-chenini', 1, 'Beurre doux 250 g', 'BD-250', 6, '09:05'),
      (127, 'store-ghannouch', 'u-store-ghannouch', 3, 'Jus d\'orange 1 L', 'JO-100', 18, '09:45'),
      (128, 'store-metouia', 'u-store-metouia', 2, 'Yaourt nature 500 g', 'YN-500', 10, '10:25'),
    ];
    final stops = <CollectionStop>[];
    for (final (i, (number, storeId, author, parcels, product, ref, qty, time))
        in stopsData.indexed) {
      final store = stores[storeId]!;
      final created = daysAgo(4, 9);
      final id = 'req-$number';
      requests[id] = ReturnRequest(
        id: id,
        ref: formatReturnRef(number),
        storeId: storeId,
        storeName: store.name,
        createdBy: author,
        createdAt: created,
        status: ReturnStatus.planned,
        items: [
          ReturnItem(
              productName: product,
              productRef: ref,
              quantity: qty,
              reason: ReturnReason.unsold),
        ],
        parcels: parcels,
        collectionId: collectionId,
        history: [
          StatusChange(status: ReturnStatus.pending, by: store.name, at: created),
          StatusChange(status: ReturnStatus.approved, by: supplier, at: daysAgo(3)),
          StatusChange(
              status: ReturnStatus.planned,
              by: supplier,
              at: accepted,
              note: "Collecte d'aujourd'hui · Karim B. · 214 TU 5871"),
        ],
      );
      stops.add(CollectionStop(
        order: i + 1,
        requestId: id,
        ref: formatReturnRef(number),
        storeId: storeId,
        storeName: store.name,
        lat: store.lat,
        lng: store.lng,
        parcels: parcels,
        plannedTime: time,
        requestedBy: author,
      ));
    }
    final km = tourDistanceKm(GeoPoint(depot.lat, depot.lng),
        [for (final s in stops) GeoPoint(s.lat, s.lng)]);
    collections[collectionId] = Collection(
      id: collectionId,
      zone: '$zoneGabesVille / $zoneGabesNord',
      date: day,
      driverId: 'u-driver',
      driverName: 'Karim B.',
      vehicleId: 'veh-partner',
      vehiclePlate: '214 TU 5871',
      vehicleCapacity: 8,
      status: CollectionStatus.accepted,
      stops: stops,
      distanceKm: km,
      durationMin: estimateTourMinutes(km, stops.length),
      source: PlanningSource.heuristic,
      depot: depot,
      createdBy: supplier,
      createdByUid: 'u-supplier',
      createdAt: accepted,
    );
  }
}
