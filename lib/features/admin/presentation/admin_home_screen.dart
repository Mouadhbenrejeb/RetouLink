import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';

/// Espace Administrateur : liste des comptes et de leurs rôles.
class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(usersProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Utilisateurs'),
        actions: const [LogoutButton(), SizedBox(width: 8)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_user'),
        onPressed: () => context.push('/admin/nouveau'),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Nouveau compte'),
      ),
      body: AsyncBody(
        value: users,
        data: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final u = list[i];
            final initials = u.name
                .split(RegExp(r'\s+'))
                .where((w) => w.isNotEmpty)
                .take(2)
                .map((w) => w[0].toUpperCase())
                .join();
            return Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: CircleAvatar(
                  backgroundColor: AppColors.border,
                  foregroundColor: AppColors.ink,
                  child: Text(initials,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                title: Text(u.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(u.active ? u.email : '${u.email} · désactivé',
                    overflow: TextOverflow.ellipsis),
                trailing: RoleBadge(u.role),
              ),
            );
          },
        ),
      ),
    );
  }
}
