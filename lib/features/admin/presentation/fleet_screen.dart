import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../planning/domain/resources.dart';
import 'admin_home_screen.dart';

/// Flotte (US21) : véhicules (capacité en colis) et chauffeurs.
class FleetScreen extends ConsumerWidget {
  const FleetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehiclesProvider);
    final drivers = ref.watch(driversProvider).value ?? const <DriverProfile>[];
    return Scaffold(
      appBar: const BigAppBar(
        overline: 'Administration',
        title: 'Flotte',
        accent: 'camions et chauffeurs.',
        photo: 'assets/images/fleet.jpg',
        actions: [LogoutButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new_vehicle'),
        onPressed: () => context.push('/admin/flotte/vehicule/nouveau'),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau véhicule'),
      ),
      bottomNavigationBar: const AdminBottomNav(selectedIndex: 1),
      body: AsyncBody(
        value: vehicles,
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            SectionTitle(
              'Véhicules',
              trailing: plural(list.length, 'véhicule'),
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              const EmptyState(
                icon: Icons.local_shipping_outlined,
                title: 'Aucun véhicule',
                message:
                    'Ajoutez les véhicules de collecte et leur capacité en colis.',
              ),
            for (final (motionIndex, v) in list.indexed) ...[
              FadeSlideIn(index: motionIndex, child: _VehicleRow(v)),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 16),
            SectionTitle(
              'Chauffeurs',
              trailing: plural(drivers.length, 'chauffeur'),
            ),
            const SizedBox(height: 4),
            const Text(
              'Les comptes Chauffeur sont créés dans « Utilisateurs ». '
              'Un chauffeur indisponible n\'est pas proposé à la planification.',
              style: TextStyle(fontSize: 13, color: AppColors.ink3),
            ),
            const SizedBox(height: 8),
            for (final (motionIndex, d) in drivers.indexed) ...[
              FadeSlideIn(index: motionIndex, child: _DriverRow(d)),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

/// Titre de section avec un complément à droite.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ),
      if (trailing != null)
        Text(
          trailing!,
          style: const TextStyle(fontSize: 13, color: AppColors.ink3),
        ),
    ],
  );
}

/// Ligne blanche cliquable : icône, titre, sous-titre et élément à droite.
class ResourceRow extends StatelessWidget {
  const ResourceRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.divider),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: muted
                    ? AppColors.surfaceVariant
                    : AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: muted ? AppColors.ink3 : AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: muted ? AppColors.ink3 : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.ink3),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    ),
  );
}

class _VehicleRow extends StatelessWidget {
  const _VehicleRow(this.v);
  final Vehicle v;

  @override
  Widget build(BuildContext context) => ResourceRow(
    key: Key('vehicle_${v.plate}'),
    icon: Icons.local_shipping_outlined,
    title: v.plate,
    subtitle: [
      if (v.label.isNotEmpty) v.label,
      if (!v.active) 'inactif',
    ].join(' · '),
    muted: !v.active,
    trailing: Pill('${v.capacityParcels} colis', (
      background: AppColors.surfaceVariant,
      foreground: AppColors.ink2,
    ), dot: false),
    onTap: () => context.push('/admin/flotte/vehicule/${v.id}'),
  );
}

class _DriverRow extends ConsumerWidget {
  const _DriverRow(this.d);
  final DriverProfile d;

  Future<void> _editPhone(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: d.phone);
    final phone = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(d.name),
        content: LabeledField(
          label: 'Téléphone',
          fieldKey: const Key('driver_phone'),
          controller: controller,
          hint: '+216 98 123 456',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            key: const Key('driver_phone_save'),
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (phone == null || !context.mounted) return;
    await _save(context, ref, d.copyWith(phone: phone));
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    DriverProfile updated,
  ) async {
    try {
      await ref.read(resourcesRepositoryProvider).saveDriver(updated);
    } on ResourceException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ResourceRow(
    key: Key('driver_${d.id}'),
    icon: Icons.badge_outlined,
    title: d.name,
    subtitle: [
      d.phone.isEmpty ? 'Téléphone non renseigné' : d.phone,
      d.available ? 'disponible' : 'indisponible',
    ].join(' · '),
    muted: !d.available,
    trailing: Switch(
      key: Key('driver_available_${d.id}'),
      value: d.available,
      onChanged: (v) => _save(context, ref, d.copyWith(available: v)),
    ),
    onTap: () => _editPhone(context, ref),
  );
}
