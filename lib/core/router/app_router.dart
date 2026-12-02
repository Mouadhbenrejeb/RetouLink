import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_home_screen.dart';
import '../../features/admin/presentation/create_user_screen.dart';
import '../../features/admin/presentation/edit_user_screen.dart';
import '../../features/admin/presentation/fleet_screen.dart';
import '../../features/admin/presentation/store_form_screen.dart';
import '../../features/admin/presentation/stores_screen.dart';
import '../../features/admin/presentation/vehicle_form_screen.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/profile_screen.dart';
import '../../features/driver/presentation/driver_home_screen.dart';
import '../../features/driver/presentation/driver_planning_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/planning/presentation/collection_detail_screen.dart';
import '../../features/planning/presentation/planning_screen.dart';
import '../../features/planning/presentation/proposal_screen.dart';
import '../../features/returns/presentation/new_return_screen.dart';
import '../../features/returns/presentation/store_home_screen.dart';
import '../../features/returns/presentation/store_request_detail_screen.dart';
import '../../features/returns/presentation/store_tracking_screen.dart';
import '../../features/review/presentation/review_detail_screen.dart';
import '../../features/review/presentation/statistics_screen.dart';
import '../../features/review/presentation/supplier_home_screen.dart';
import '../providers.dart';

/// Suit l'utilisateur connecté et prévient le routeur à chaque changement.
class AuthStateListenable extends ChangeNotifier {
  AuthStateListenable(AuthRepository auth) : user = auth.currentUser {
    _sub = auth.authStateChanges().listen((u) {
      // Ne rafraîchir le routeur que si la session change vraiment :
      // un rafraîchissement inutile annulerait une navigation en cours.
      final same = u?.id == user?.id &&
          u?.role == user?.role &&
          u?.active == user?.active;
      user = u;
      if (!same) notifyListeners();
    });
  }

  AppUser? user;
  late final StreamSubscription<AppUser?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

/// Garde de rôle (US02) : renvoie la redirection à appliquer, ou `null`.
@visibleForTesting
String? roleRedirect(AppUser? user, String location) {
  const login = '/login';
  final onLoginPages = location == login || location.startsWith('$login/');
  if (user == null) return onLoginPages ? null : login;
  final home = user.role.homePath;
  if (onLoginPages) return home;
  final allowed = location == home || location.startsWith('$home/');
  return allowed ? null : home;
}

final routerProvider = Provider<GoRouter>((ref) {
  final auth = AuthStateListenable(ref.watch(authRepositoryProvider));
  ref.onDispose(auth.dispose);

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: auth,
    redirect: (context, state) => roleRedirect(auth.user, state.matchedLocation),
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
        routes: [
          GoRoute(
            path: 'mot-de-passe',
            builder: (_, state) =>
                ForgotPasswordScreen(initialEmail: state.extra as String?),
          ),
        ],
      ),
      GoRoute(
        path: UserRole.store.homePath,
        builder: (_, _) => const StoreHomeScreen(),
        routes: [
          GoRoute(path: 'nouvelle', builder: (_, _) => const NewReturnScreen()),
          GoRoute(path: 'notifications', builder: (_, _) => const NotificationsScreen()),
          GoRoute(path: 'suivi', builder: (_, _) => const StoreTrackingScreen()),
          GoRoute(path: 'profil', builder: (_, _) => const ProfileScreen()),
          GoRoute(
            path: 'demande/:id',
            builder: (_, state) =>
                StoreRequestDetailScreen(requestId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'corriger',
                builder: (_, state) =>
                    EditReturnScreen(requestId: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: UserRole.supplier.homePath,
        builder: (_, _) => const SupplierHomeScreen(),
        routes: [
          GoRoute(path: 'notifications', builder: (_, _) => const NotificationsScreen()),
          GoRoute(path: 'profil', builder: (_, _) => const ProfileScreen()),
          GoRoute(path: 'statistiques', builder: (_, _) => const StatisticsScreen()),
          GoRoute(
            path: 'demande/:id',
            builder: (_, state) =>
                ReviewDetailScreen(requestId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'collectes',
            builder: (_, _) => const PlanningScreen(),
            routes: [
              GoRoute(
                path: 'proposition',
                builder: (_, state) =>
                    ProposalScreen(zone: state.uri.queryParameters['zone'] ?? ''),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    CollectionDetailScreen(collectionId: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: UserRole.driver.homePath,
        builder: (_, state) => DriverHomeScreen(
            initialCollectionId: state.uri.queryParameters['collection']),
        routes: [
          GoRoute(path: 'notifications', builder: (_, _) => const NotificationsScreen()),
          GoRoute(path: 'planning', builder: (_, _) => const DriverPlanningScreen()),
          GoRoute(path: 'profil', builder: (_, _) => const ProfileScreen()),
        ],
      ),
      GoRoute(
        path: UserRole.admin.homePath,
        builder: (_, _) => const AdminHomeScreen(),
        routes: [
          GoRoute(path: 'nouveau', builder: (_, _) => const CreateUserScreen()),
          GoRoute(
            path: 'utilisateur/:id',
            builder: (_, state) =>
                EditUserScreen(userId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'flotte',
            builder: (_, _) => const FleetScreen(),
            routes: [
              GoRoute(
                path: 'vehicule/:id',
                builder: (_, state) {
                  final id = state.pathParameters['id']!;
                  return VehicleFormScreen(vehicleId: id == 'nouveau' ? null : id);
                },
              ),
            ],
          ),
          GoRoute(
            path: 'magasins',
            builder: (_, _) => const StoresScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => switch (state.pathParameters['id']!) {
                  'nouveau' => const StoreFormScreen(),
                  'depot' => const StoreFormScreen(depot: true),
                  final id => StoreFormScreen(storeId: id),
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
