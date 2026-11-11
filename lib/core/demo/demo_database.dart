import 'dart:async';

import '../../features/admin/domain/user_admin.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/returns/domain/return_request.dart';

/// Mot de passe de tous les comptes de démonstration.
const demoPassword = 'demo123';

class DemoAccount {
  DemoAccount(this.user, this.password);
  AppUser user;
  final String password;
}

/// Base de données en mémoire utilisée en mode démo (sans projet Firebase).
/// Chaque modification notifie les flux ouverts, comme Firestore en temps réel.
class DemoDatabase {
  DemoDatabase._();

  final Map<String, DemoAccount> accounts = {};
  final Map<String, Store> stores = {};
  final Map<String, ReturnRequest> requests = {};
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
          lng: 10.0982),
      Store(
          id: 'store-medenine',
          name: 'Magasin Médenine Nord',
          address: 'Route de Gabès, Médenine',
          lat: 33.3549,
          lng: 10.5055),
      Store(
          id: 'store-mareth',
          name: 'Magasin Mareth',
          address: 'Centre-ville, Mareth',
          lat: 33.6333,
          lng: 10.2967),
      Store(
          id: 'store-ghannouch',
          name: 'Magasin Ghannouch',
          address: 'Av. de la République, Ghannouch',
          lat: 33.9330,
          lng: 10.0670),
    ]) {
      db.stores[s.id] = s;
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
    ];
    for (final r in seeded) {
      db.requests[r.id] = r;
    }
    db.lastRefNumber = 148;
    return db;
  }
}
