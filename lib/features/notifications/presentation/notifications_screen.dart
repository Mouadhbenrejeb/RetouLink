import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/domain/app_user.dart';
import '../domain/app_notification.dart';

/// Écran ouvert par une notification, selon le rôle (`null` : aucun).
String? notificationTarget(UserRole role, AppNotification n) => switch (role) {
      UserRole.store when n.requestId != null => '/magasin/demande/${n.requestId}',
      UserRole.supplier when n.requestId != null => '/fournisseur/demande/${n.requestId}',
      UserRole.supplier when n.collectionId != null =>
        '/fournisseur/collectes/${n.collectionId}',
      UserRole.driver => '/chauffeur',
      _ => null,
    };

/// Cloche des espaces avec le nombre de notifications non lues (US18).
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final unread = ref.watch(unreadNotificationsProvider);
    return IconButton(
      key: const Key('notifications_bell'),
      tooltip: unread == 0
          ? 'Notifications'
          : 'Notifications, ${plural(unread, 'non lue', 'non lues')}',
      icon: Badge(
        key: const Key('notifications_badge'),
        isLabelVisible: unread > 0,
        label: Text(unreadBadgeLabel(unread)),
        backgroundColor: AppColors.danger,
        child: Icon(unread > 0 ? Icons.notifications : Icons.notifications_none),
      ),
      onPressed: user == null
          ? null
          : () => context.push('${user.role.homePath}/notifications'),
    );
  }
}

/// Centre de notifications (US18) : liste, ouverture, marquer comme lu.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final value = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    final repo = ref.read(notificationsRepositoryProvider);
    return Scaffold(
      appBar: DetailAppBar(
        overline: unread == 0 ? 'Tout est lu' : plural(unread, 'non lue', 'non lues'),
        title: 'Notifications',
        trailing: unread == 0 || user == null
            ? null
            : IconButton(
                key: const Key('notifications_read_all'),
                tooltip: 'Tout marquer comme lu',
                icon: const Icon(Icons.done_all),
                onPressed: () => repo.markAllRead(user.id),
              ),
      ),
      body: AsyncBody(
        value: value,
        data: (list) => list.isEmpty
            ? const Center(
                child: SingleChildScrollView(
                  child: EmptyState(
                    icon: Icons.notifications_none,
                    title: 'Aucune notification',
                    message: 'Les changements de statut de vos demandes et '
                        'collectes apparaîtront ici.',
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  for (final n in list) ...[
                    _NotificationTile(
                      n,
                      onTap: () {
                        if (!n.read) repo.markRead(n.id);
                        final target =
                            user == null ? null : notificationTarget(user.role, n);
                        if (target == null) return;
                        if (target == user!.role.homePath) {
                          context.pop();
                        } else {
                          context.push(target);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile(this.n, {required this.onTap});
  final AppNotification n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        color: n.read ? AppColors.surface : AppColors.primaryContainer,
        child: InkWell(
          key: Key('notification_${n.id}'),
          onTap: onTap,
          child: Semantics(
            label: n.read ? null : 'Non lue',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: n.read ? AppColors.surfaceVariant : AppColors.surface,
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(
                        n.collectionId != null && n.requestId == null
                            ? Icons.local_shipping_outlined
                            : Icons.inventory_2_outlined,
                        size: 20,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: n.read ? FontWeight.w500 : FontWeight.w700,
                                color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(n.body,
                            style: const TextStyle(fontSize: 13, color: AppColors.ink2)),
                        const SizedBox(height: 4),
                        Text(
                            '${formatRelativeDate(n.createdAt)} · '
                            '${formatDateTime(n.createdAt).split(' · ').last}',
                            style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                      ],
                    ),
                  ),
                  if (!n.read)
                    Container(
                      key: Key('unread_dot_${n.id}'),
                      margin: const EdgeInsets.only(top: 6, left: 8),
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                          color: AppColors.primary, shape: BoxShape.circle),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}
