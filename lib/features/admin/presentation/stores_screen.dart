import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/user_admin.dart';
import 'admin_home_screen.dart';
import 'fleet_screen.dart';

/// Magasins et dépôt (US21) : adresse, zone et coordonnées GPS.
class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(storesProvider);
    final depot = ref.watch(depotProvider).value;
    return Scaffold(
      appBar: const BigAppBar(
        overline: 'Administration',
        title: 'Magasins',
        accent: 'le réseau.',
        photo: 'assets/images/store.jpg',
        actions: [LogoutButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_store'),
        onPressed: () => context.push('/admin/magasins/nouveau'),
        icon: const Icon(Icons.add_business_outlined),
        label: const Text('Nouveau magasin'),
      ),
      bottomNavigationBar: const AdminBottomNav(selectedIndex: 2),
      body: AsyncBody(
        value: stores,
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            const SectionTitle('Dépôt'),
            const SizedBox(height: 8),
            if (depot != null)
              ResourceRow(
                key: const Key('depot'),
                icon: Icons.warehouse_outlined,
                title: depot.name,
                subtitle:
                    '${depot.address} · ${formatCoordinates(depot.lat, depot.lng)}',
                onTap: () => context.push('/admin/magasins/depot'),
              ),
            const SizedBox(height: 16),
            SectionTitle('Magasins', trailing: plural(list.length, 'magasin')),
            const SizedBox(height: 8),
            for (final (motionIndex, s) in list.indexed) ...[
              FadeSlideIn(index: motionIndex, child: _StoreRow(s)),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _StoreRow extends StatelessWidget {
  const _StoreRow(this.s);
  final Store s;

  @override
  Widget build(BuildContext context) => ResourceRow(
    key: Key('store_${s.id}'),
    icon: Icons.storefront_outlined,
    title: s.name,
    subtitle: '${s.address} · ${formatCoordinates(s.lat, s.lng)}',
    trailing: s.zone.isEmpty
        ? null
        : Pill(s.zone, (
            background: const Color(0xFFDBEAFE),
            foreground: const Color(0xFF1E40AF),
          ), dot: false),
    onTap: () => context.push('/admin/magasins/${s.id}'),
  );
}
