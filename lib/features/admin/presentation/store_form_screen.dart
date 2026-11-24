import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../planning/domain/resources.dart';
import '../domain/user_admin.dart';

/// Création ou modification d'un magasin, ou du dépôt (US21).
class StoreFormScreen extends ConsumerWidget {
  const StoreFormScreen({super.key, this.storeId, this.depot = false});

  /// `null` pour un nouveau magasin.
  final String? storeId;

  /// Modifie le dépôt (pas de zone) au lieu d'un magasin.
  final bool depot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (depot) {
      final value = ref.watch(depotProvider);
      final d = value.value;
      if (d != null) {
        return _PlaceForm(
          title: 'Dépôt',
          initial: Store(
              id: 'depot', name: d.name, address: d.address, lat: d.lat, lng: d.lng),
          depot: true,
        );
      }
      return Scaffold(
          appBar: const DetailAppBar(title: 'Dépôt'),
          body: AsyncBody(value: value, data: (_) => const SizedBox.shrink()));
    }
    if (storeId == null) return const _PlaceForm(title: 'Nouveau magasin');
    final stores = ref.watch(storesProvider);
    final s = stores.value?.where((s) => s.id == storeId).firstOrNull;
    if (s != null) return _PlaceForm(title: s.name, initial: s, key: ValueKey(s.id));
    return Scaffold(
      appBar: const DetailAppBar(title: 'Magasin'),
      body: AsyncBody(
          value: stores, data: (_) => const Center(child: Text('Magasin introuvable.'))),
    );
  }
}

class _PlaceForm extends ConsumerStatefulWidget {
  const _PlaceForm({super.key, required this.title, this.initial, this.depot = false});
  final String title;
  final Store? initial;
  final bool depot;

  @override
  ConsumerState<_PlaceForm> createState() => _PlaceFormState();
}

class _PlaceFormState extends ConsumerState<_PlaceForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _address = TextEditingController(text: widget.initial?.address ?? '');
  late final _zone = TextEditingController(text: widget.initial?.zone ?? '');
  late final _lat = TextEditingController(text: _coord(widget.initial?.lat));
  late final _lng = TextEditingController(text: _coord(widget.initial?.lng));
  List<String> _errors = const [];
  bool _saving = false;

  static String _coord(double? v) => v == null ? '' : v.toStringAsFixed(4);

  static double? _parse(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  @override
  void dispose() {
    for (final c in [_name, _address, _zone, _lat, _lng]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final lat = _parse(_lat.text);
    final lng = _parse(_lng.text);
    final repo = ref.read(resourcesRepositoryProvider);
    final List<String> errors;
    if (widget.depot) {
      errors = [
        if (_name.text.trim().isEmpty) 'Le nom du dépôt est obligatoire.',
        ...validateCoordinates(lat, lng),
      ];
    } else {
      errors = validateStore(Store(
        id: widget.initial?.id ?? '',
        name: _name.text,
        address: _address.text,
        zone: _zone.text,
        lat: lat ?? double.nan,
        lng: lng ?? double.nan,
      ));
      if (lat == null || lng == null) errors.add('Saisissez des coordonnées GPS valides.');
    }
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    setState(() => _saving = true);
    try {
      if (widget.depot) {
        await repo.saveDepot(Depot(
            name: _name.text.trim(), address: _address.text.trim(), lat: lat!, lng: lng!));
      } else {
        await repo.saveStore(Store(
          id: widget.initial?.id ?? '',
          name: _name.text,
          address: _address.text,
          zone: _zone.text,
          lat: lat!,
          lng: lng!,
        ));
      }
      if (!mounted) return;
      showMessage(context, '${_name.text.trim()} enregistré.');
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
  Widget build(BuildContext context) {
    final zones = {
      for (final s in ref.watch(storesProvider).value ?? const <Store>[])
        if (s.zone.isNotEmpty) s.zone,
    }.toList()
      ..sort();
    return Scaffold(
      appBar: DetailAppBar(
          overline: widget.depot ? 'Point de départ des tournées' : 'Magasins',
          title: widget.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          LabeledField(
            label: widget.depot ? 'Nom du dépôt' : 'Nom du magasin',
            fieldKey: const Key('place_name'),
            controller: _name,
            hint: widget.depot ? 'Ex. Dépôt fournisseur' : 'Ex. Magasin Gabès Centre',
            icon: widget.depot ? Icons.warehouse_outlined : Icons.storefront_outlined,
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Adresse',
            fieldKey: const Key('place_address'),
            controller: _address,
            hint: 'Ex. Av. Habib Bourguiba, Gabès',
            icon: Icons.place_outlined,
          ),
          if (!widget.depot) ...[
            const SizedBox(height: 16),
            LabeledField(
              label: 'Zone géographique',
              fieldKey: const Key('place_zone'),
              controller: _zone,
              hint: 'Ex. Gabès Nord',
              icon: Icons.map_outlined,
              onChanged: (_) => setState(() {}),
            ),
            if (zones.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final z in zones)
                    ActionChip(
                      label: Text(z),
                      backgroundColor: _zone.text.trim() == z
                          ? AppColors.primaryContainer
                          : AppColors.surface,
                      side: const BorderSide(color: AppColors.outline),
                      labelStyle: const TextStyle(fontSize: 13, color: AppColors.ink),
                      onPressed: () => setState(() => _zone.text = z),
                    ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Latitude',
                  fieldKey: const Key('place_lat'),
                  controller: _lat,
                  hint: '33.8815',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true, signed: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LabeledField(
                  label: 'Longitude',
                  fieldKey: const Key('place_lng'),
                  controller: _lng,
                  hint: '10.0982',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true, signed: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const InfoBox(
            'Coordonnées en degrés décimaux (ex. Google Maps ou OpenStreetMap : '
            'clic droit sur le lieu). Elles servent au calcul des tournées.',
            tone: InfoBoxTone.neutral,
            icon: Icons.info_outline,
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
            key: const Key('save_place'),
            label: 'Enregistrer',
            icon: Icons.check,
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
