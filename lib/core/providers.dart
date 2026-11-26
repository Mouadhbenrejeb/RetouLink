import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../features/admin/data/demo_user_admin_repository.dart';
import '../features/admin/data/firebase_user_admin_repository.dart';
import '../features/admin/domain/user_admin.dart';
import '../features/auth/data/demo_auth_repository.dart';
import '../features/auth/data/firebase_auth_repository.dart';
import '../features/auth/domain/app_user.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/notifications/data/demo_notifications_repository.dart';
import '../features/notifications/data/firebase_notifications_repository.dart';
import '../features/notifications/domain/app_notification.dart';
import '../features/planning/data/demo_collections_repository.dart';
import '../features/planning/data/demo_resources_repository.dart';
import '../features/planning/data/firebase_collections_repository.dart';
import '../features/planning/data/firebase_ai_call.dart';
import '../features/planning/data/firebase_ai_logic_call.dart';
import '../features/planning/data/firebase_resources_repository.dart';
import '../features/planning/domain/ai_planning.dart';
import '../features/planning/domain/collection.dart';
import '../features/planning/domain/gemini_planning.dart';
import '../features/planning/domain/heuristic_planner.dart';
import '../features/planning/domain/planning.dart';
import '../features/planning/domain/resources.dart';
import '../features/planning/domain/zone_groups.dart';
import '../features/returns/data/demo_returns_repository.dart';
import '../features/returns/data/firebase_returns_repository.dart';
import '../features/returns/domain/return_request.dart';
import '../features/returns/domain/returns_repository.dart';
import '../features/review/data/review_service.dart';
import 'demo/demo_database.dart';

enum AppMode { demo, firebase }

/// Mode de fonctionnement, fixé au démarrage (voir `main.dart`).
final appModeProvider = Provider<AppMode>((ref) => AppMode.demo);

final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => throw UnimplementedError('authRepositoryProvider non configuré'));
final returnsRepositoryProvider = Provider<ReturnsRepository>(
    (ref) => throw UnimplementedError('returnsRepositoryProvider non configuré'));
final userAdminRepositoryProvider = Provider<UserAdminRepository>(
    (ref) => throw UnimplementedError('userAdminRepositoryProvider non configuré'));

final resourcesRepositoryProvider = Provider<ResourcesRepository>(
    (ref) => throw UnimplementedError('resourcesRepositoryProvider non configuré'));

final collectionsRepositoryProvider = Provider<CollectionsRepository>(
    (ref) => throw UnimplementedError('collectionsRepositoryProvider non configuré'));

/// Planification (US13) : heuristique locale en mode démo ; en mode
/// Firebase, Gemini via la Cloud Function avec l'heuristique en secours.
final planningServiceProvider =
    Provider<PlanningService>((ref) => const HeuristicPlanner());

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
    (ref) => throw UnimplementedError('notificationsRepositoryProvider non configuré'));

final reviewServiceProvider = Provider<ReviewService>((ref) => ReviewService(
    ref.watch(returnsRepositoryProvider),
    notifications: ref.watch(notificationsRepositoryProvider)));

/// Branche les dépôts en mémoire (mode démo, tests).
List<Override> demoOverrides(DemoDatabase db) {
  final notifications = DemoNotificationsRepository(db);
  return [
    appModeProvider.overrideWithValue(AppMode.demo),
    notificationsRepositoryProvider.overrideWithValue(notifications),
    authRepositoryProvider.overrideWithValue(DemoAuthRepository(db)),
    returnsRepositoryProvider.overrideWithValue(DemoReturnsRepository(db)),
    userAdminRepositoryProvider.overrideWithValue(DemoUserAdminRepository(db)),
    resourcesRepositoryProvider.overrideWithValue(DemoResourcesRepository(db)),
    collectionsRepositoryProvider.overrideWithValue(
        DemoCollectionsRepository(db, notifications: notifications)),
  ];
}

/// IA de planification : Gemini 3.8 Flash via Firebase AI Logic (par défaut,
/// sans Cloud Function) ou via la Cloud Function `planCollection`
/// (`--dart-define=AI_CLOUD_FUNCTION=true`, plan Blaze). Dans les deux cas,
/// l'heuristique locale prend le relais si l'IA ne répond pas.
const _useCloudFunction = bool.fromEnvironment('AI_CLOUD_FUNCTION');

/// Branche les dépôts Firebase (Firebase.initializeApp déjà appelé).
List<Override> firebaseOverrides() {
  final db = FirebaseFirestore.instance;
  final notifications = FirebaseNotificationsRepository(db);
  return [
    appModeProvider.overrideWithValue(AppMode.firebase),
    notificationsRepositoryProvider.overrideWithValue(notifications),
    authRepositoryProvider
        .overrideWithValue(FirebaseAuthRepository(FirebaseAuth.instance, db)),
    returnsRepositoryProvider.overrideWithValue(FirebaseReturnsRepository(db)),
    userAdminRepositoryProvider.overrideWithValue(FirebaseUserAdminRepository(db)),
    resourcesRepositoryProvider.overrideWithValue(FirebaseResourcesRepository(db)),
    collectionsRepositoryProvider.overrideWithValue(
        FirebaseCollectionsRepository(db, notifications: notifications)),
    planningServiceProvider.overrideWithValue(FallbackPlanningService(
      _useCloudFunction
          ? AiPlanningService(firebasePlanCollectionCall(
              FirebaseFunctions.instanceFor(region: functionsRegion)))
          : GeminiPlanningService(firebaseAiLogicCall()),
      const HeuristicPlanner(),
    )),
  ];
}

// --- Données exposées à l'interface -------------------------------------

final currentUserProvider = StreamProvider<AppUser?>(
    (ref) => ref.watch(authRepositoryProvider).authStateChanges());

final storeRequestsProvider = StreamProvider<List<ReturnRequest>>((ref) {
  final storeId = ref.watch(currentUserProvider).value?.storeId;
  if (storeId == null) return Stream.value(const []);
  return ref.watch(returnsRepositoryProvider).watchStoreRequests(storeId);
});

final allRequestsProvider = StreamProvider<List<ReturnRequest>>(
    (ref) => ref.watch(returnsRepositoryProvider).watchAllRequests());

final requestProvider = StreamProvider.family<ReturnRequest?, String>(
    (ref, id) => ref.watch(returnsRepositoryProvider).watchRequest(id));

final usersProvider = StreamProvider<List<AppUser>>(
    (ref) => ref.watch(userAdminRepositoryProvider).watchUsers());

final storesProvider = StreamProvider<List<Store>>(
    (ref) => ref.watch(userAdminRepositoryProvider).watchStores());

final vehiclesProvider = StreamProvider<List<Vehicle>>(
    (ref) => ref.watch(resourcesRepositoryProvider).watchVehicles());

final driversProvider = StreamProvider<List<DriverProfile>>(
    (ref) => ref.watch(resourcesRepositoryProvider).watchDrivers());

final depotProvider = StreamProvider<Depot>(
    (ref) => ref.watch(resourcesRepositoryProvider).watchDepot());

/// Demandes validées non planifiées, regroupées par zone (US12).
final zoneGroupsProvider = Provider<AsyncValue<List<ZoneGroup>>>((ref) {
  final requests = ref.watch(allRequestsProvider);
  final stores = ref.watch(storesProvider);
  if (requests.hasError) return AsyncValue.error(requests.error!, requests.stackTrace!);
  if (stores.hasError) return AsyncValue.error(stores.error!, stores.stackTrace!);
  final r = requests.value;
  final s = stores.value;
  if (r == null || s == null) return const AsyncValue.loading();
  return AsyncValue.data(groupByZone(r, {for (final store in s) store.id: store}));
});

final collectionsProvider = StreamProvider<List<Collection>>(
    (ref) => ref.watch(collectionsRepositoryProvider).watchCollections());

/// Collectes attribuées au chauffeur connecté (US16).
final driverCollectionsProvider = StreamProvider<List<Collection>>((ref) {
  final uid = ref.watch(currentUserProvider).value?.id;
  if (uid == null) return Stream.value(const []);
  return ref.watch(collectionsRepositoryProvider).watchDriverCollections(uid);
});

final collectionProvider = StreamProvider.family<Collection?, String>(
    (ref, id) => ref.watch(collectionsRepositoryProvider).watchCollection(id));

/// Notifications de l'utilisateur connecté (US18), la plus récente d'abord.
final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final uid = ref.watch(currentUserProvider).value?.id;
  if (uid == null) return Stream.value(const []);
  return ref.watch(notificationsRepositoryProvider).watchForUser(uid);
});

/// Nombre de notifications non lues (pastille de la cloche).
final unreadNotificationsProvider = Provider<int>(
    (ref) => unreadCount(ref.watch(notificationsProvider).value ?? const []));
