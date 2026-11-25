import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../planning/domain/resources.dart';

/// Création ou modification d'un véhicule (US21).
class VehicleFormScreen extends ConsumerWidget {
  const VehicleFormScreen({super.key, this.vehicleId});

  /// `null` pour un nouveau véhicule.
  final String? vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (vehicleId == null) return const _VehicleForm(null);
    final vehicles = ref.watch(vehiclesProvider);
    final v = vehicles.value?.where((v) => v.id == vehicleId).firstOrNull;
    if (v != null) return _VehicleForm(v, key: ValueKey(v.id));
    return Scaffold(
      appBar: const DetailAppBar(title: 'Véhicule'),
      body: AsyncBody(
          value: vehicles,
          data: (_) => const Center(child: Text('Véhicule introuvable.'))),
    );
  }
}

class _VehicleForm extends ConsumerStatefulWidget {
  const _VehicleForm(this.initial, {super.key});
  final Vehicle? initial;

  @override
  ConsumerState<_VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends ConsumerState<_VehicleForm> {
  late final _plate = TextEditingController(text: widget.initial?.plate ?? '');
  late final _label = TextEditingController(text: widget.initial?.label ?? '');
  late final _capacity =
      TextEditingController(text: '${widget.initial?.capacityParcels ?? ''}');
  late bool _active = widget.initial?.active ?? true;
  List<String> _errors = const [];
  bool _saving = false;

  @override
  void dispose() {
    _plate.dispose();
    _label.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final vehicle = Vehicle(
      id: widget.initial?.id ?? '',
      plate: _plate.text,
      label: _label.text,
      capacityParcels: int.tryParse(_capacity.text.trim()) ?? 0,
      active: _active,
    );
    final errors = vehicle.validate();
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    setState(() => _saving = true);
    try {
      final saved = await ref.read(resourcesRepositoryProvider).saveVehicle(vehicle);
      if (!mounted) return;
      showMessage(context, 'Véhicule ${saved.plate} enregistré.');
      context.pop();
    } on ResourceException catch (e) {
      setState(() => _errors = [e.message]);
    } catch (e) {
      setState(() => _errors = ['Enregistrement impossible : $e']);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: DetailAppBar(
          overline: 'Flotte',
          title: widget.initial == null ? 'Nouveau véhicule' : widget.initial!.plate,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            LabeledField(
              label: 'Immatriculation',
              fieldKey: const Key('vehicle_plate'),
              controller: _plate,
              hint: 'Ex. 214 TU 5871',
              icon: Icons.pin_outlined,
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: 'Type de véhicule',
              fieldKey: const Key('vehicle_label'),
              controller: _label,
              hint: 'Ex. Fourgon Renault Master',
              icon: Icons.local_shipping_outlined,
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: 'Capacité (colis)',
              fieldKey: const Key('vehicle_capacity'),
              controller: _capacity,
              hint: 'Ex. 15',
              icon: Icons.inventory_2_outlined,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            Card(
              child: SwitchListTile(
                key: const Key('vehicle_active'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
                title: const Text('Disponible pour les collectes',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                subtitle: const Text(
                    'Désactivez un véhicule en maintenance : il ne sera plus proposé.',
                    style: TextStyle(fontSize: 13, color: AppColors.ink2)),
              ),
            ),
            if (_errors.isNotEmpty) ...[
              const SizedBox(height: 16),
              ErrorList(_errors),
            ],
          ],
        ),
        bottomNavigationBar: ActionBar(
          children: [
            AppButton(
              key: const Key('save_vehicle'),
              label: 'Enregistrer',
              icon: Icons.check,
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      );
}
