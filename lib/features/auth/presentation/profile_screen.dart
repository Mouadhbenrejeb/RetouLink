import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_info.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Initiales d'un nom : « Karim B. » → « KB ».
String initialsOf(String name) => name
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w[0].toUpperCase())
    .join();

/// Profil de l'utilisateur connecté (tous les rôles) : identité, rôle,
/// magasin rattaché, version, changement de mot de passe et déconnexion.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _sending = false;

  /// Adresse à laquelle le lien a été envoyé.
  String? _sentTo;

  Future<void> _resetPassword(String email) async {
    setState(() => _sending = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(email);
      if (!mounted) return;
      setState(() => _sentTo = email);
      showMessage(context, 'Lien de réinitialisation envoyé.');
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Envoi impossible : $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final items = navItemsFor(user.role);
    final tab = items.indexWhere((i) => i.path == profilePath(user.role));
    final storeName = user.storeId == null
        ? null
        : (ref.watch(storesProvider).value ?? const [])
            .where((s) => s.id == user.storeId)
            .map((s) => s.name)
            .firstOrNull;
    return Scaffold(
      appBar: BigAppBar(
        overline: user.role == UserRole.supplier
            ? 'Responsable logistique'
            : user.role.label,
        title: 'Profil',
        actions: const [NotificationBell(), LogoutButton()],
      ),
      bottomNavigationBar:
          tab < 0 ? null : RoleBottomNav(role: user.role, selectedIndex: tab),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: AppColors.primaryContainer, shape: BoxShape.circle),
                    child: Text(initialsOf(user.name),
                        key: const Key('profile_initials'),
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ),
                  const SizedBox(height: 12),
                  Text(user.name,
                      key: const Key('profile_name'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Text(user.email,
                      key: const Key('profile_email'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: AppColors.ink2)),
                  const SizedBox(height: 10),
                  RoleBadge(user.role, key: const Key('profile_role')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (user.role == UserRole.store) ...[
            InfoTile(
                key: const Key('profile_store'),
                icon: Icons.storefront_outlined,
                label: 'Magasin',
                value: storeName ?? user.storeId ?? '—'),
            const SizedBox(height: 8),
          ],
          const InfoTile(
              key: Key('profile_version'),
              icon: Icons.info_outline,
              label: 'Version de l’application',
              value: 'RetouLink $appVersion'),
          const SizedBox(height: 20),
          if (_sentTo != null) ...[
            InfoBox(
              'Un lien de réinitialisation a été envoyé à $_sentTo. '
              'Pensez à vérifier vos courriers indésirables.',
              key: const Key('profile_reset_done'),
              icon: Icons.mark_email_read_outlined,
            ),
            const SizedBox(height: 12),
          ],
          AppButton(
            key: const Key('profile_reset'),
            label: 'Changer mon mot de passe',
            icon: Icons.lock_reset,
            variant: AppButtonVariant.secondary,
            loading: _sending,
            onPressed: () => _resetPassword(user.email),
          ),
          const SizedBox(height: 10),
          AppButton(
            key: const Key('profile_logout'),
            label: 'Se déconnecter',
            icon: Icons.logout,
            variant: AppButtonVariant.danger,
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
    );
  }
}
