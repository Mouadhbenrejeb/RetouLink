import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../review/presentation/supplier_home_screen.dart';
import '../domain/zone_groups.dart';

/// Collectes à planifier : demandes validées regroupées par zone (US12).
class PlanningScreen extends ConsumerWidget {
  const PlanningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(zoneGroupsProvider);
    return Scaffold(
      appBar: const BigAppBar(
        overline: 'Responsable logistique',
        title: 'Collectes',
        actions: [LogoutButton()],
      ),
      bottomNavigationBar: const SupplierBottomNav(selectedIndex: 1),
      body: AsyncBody(
        value: groups,
        data: (list) {
          final requests = list.fold<int>(0, (s, g) => s + g.requests.length);
          final parcels = list.fold<int>(0, (s, g) => s + g.totalParcels);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(child: StatTile(label: 'À planifier', value: '$requests')),
                  const SizedBox(width: 8),
                  Expanded(child: StatTile(label: 'Colis', value: '$parcels')),
                  const SizedBox(width: 8),
                  Expanded(child: StatTile(label: 'Zones', value: '${list.length}')),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Demandes validées par zone',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
              const SizedBox(height: 10),
              if (list.isEmpty)
                const EmptyState(
                  icon: Icons.route_outlined,
                  title: 'Rien à planifier',
                  message: 'Les demandes validées et pas encore planifiées '
                      'apparaîtront ici, regroupées par zone.',
                ),
              for (final g in list) ...[
                ZoneGroupCard(
                  g,
                  action: AppButton(
                    key: Key('plan_${g.zone}'),
                    label: 'Proposer une planification',
                    icon: Icons.auto_awesome_outlined,
                    variant: AppButtonVariant.outline,
                    onPressed: () => context.push(
                        '/fournisseur/collectes/proposition?zone=${Uri.encodeQueryComponent(g.zone)}'),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Carte d'un groupe : zone, total de colis et demandes du groupe.
class ZoneGroupCard extends StatelessWidget {
  const ZoneGroupCard(this.group, {super.key, this.action});
  final ZoneGroup group;

  /// Bouton affiché sous la liste (ex. « Proposer une planification »).
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
        key: Key('zone_${group.zone}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.map_outlined,
                        size: 20, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(group.zone,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(
                            '${plural(group.requests.length, 'demande')} · '
                            '${plural(group.storeCount, 'magasin')}',
                            style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                      ],
                    ),
                  ),
                  Pill('${group.totalParcels} colis',
                      key: Key('zone_parcels_${group.zone}'),
                      (background: AppColors.primaryContainer, foreground: AppColors.primary),
                      dot: false),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(),
              for (final r in group.requests)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(r.storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, color: AppColors.ink)),
                      ),
                      Text('${r.ref} · ${r.parcels} colis',
                          style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
                    ],
                  ),
                ),
              if (action != null) ...[
                const SizedBox(height: 12),
                action!,
              ],
            ],
          ),
        ),
      );
}
