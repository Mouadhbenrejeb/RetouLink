import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/return_draft.dart';
import '../domain/return_request.dart';

/// Création d'une demande de retour par le magasin (US05).
class NewReturnScreen extends ConsumerStatefulWidget {
  const NewReturnScreen({super.key});

  @override
  ConsumerState<NewReturnScreen> createState() => _NewReturnScreenState();
}

class _ItemFields {
  final name = TextEditingController();
  final ref = TextEditingController();
  int quantity = 1;
  ReturnReason? reason;

  void dispose() {
    name.dispose();
    ref.dispose();
  }
}

class _NewReturnScreenState extends ConsumerState<NewReturnScreen> {
  final _items = <_ItemFields>[_ItemFields()];
  final _parcels = TextEditingController(text: '1');
  final _comment = TextEditingController();
  List<String> _errors = const [];
  bool _saving = false;

  @override
  void dispose() {
    for (final i in _items) {
      i.dispose();
    }
    _parcels.dispose();
    _comment.dispose();
    super.dispose();
  }

  ReturnDraft _draft() => ReturnDraft(
        items: [
          for (final i in _items)
            ReturnItemDraft(
              productName: i.name.text,
              productRef: i.ref.text,
              quantity: i.quantity,
              reason: i.reason,
            ),
        ],
        parcels: int.tryParse(_parcels.text.trim()) ?? 0,
        comment: _comment.text,
      );

  Future<void> _submit() async {
    final draft = _draft();
    final errors = draft.validate();
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      final created =
          await ref.read(returnsRepositoryProvider).createRequest(draft, user);
      if (!mounted) return;
      showMessage(context, 'Demande ${created.ref} envoyée (« En attente »).');
      context.pop();
    } on ReturnValidationException catch (e) {
      setState(() => _errors = e.errors);
    } catch (e) {
      setState(() => _errors = ['Envoi impossible : $e']);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final draft = _draft();
    final units = draft.items.fold<int>(0, (s, i) => s + i.quantity);
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle demande')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Row(
            children: [
              Expanded(child: _InfoTile('Magasin', user?.name ?? '')),
              const SizedBox(width: 10),
              Expanded(
                  child: _InfoTile('Date de création', dateFormat.format(DateTime.now()))),
            ],
          ),
          const SizedBox(height: 18),
          const Text('PRODUITS À RETOURNER',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: AppColors.muted)),
          const SizedBox(height: 10),
          for (final (index, item) in _items.indexed) ...[
            _ItemCard(
              index: index,
              item: item,
              canRemove: _items.length > 1,
              onChanged: () => setState(() {}),
              onRemove: () => setState(() => _items.removeAt(index).dispose()),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            key: const Key('add_item'),
            onPressed: () => setState(() => _items.add(_ItemFields())),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un produit'),
          ),
          const SizedBox(height: 18),
          TextField(
            key: const Key('parcels'),
            controller: _parcels,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Nombre de colis estimé',
              helperText: 'Aide à remplir au mieux les véhicules de collecte.',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('comment'),
            controller: _comment,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Commentaire (optionnel)'),
          ),
          if (_errors.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              key: const Key('form_errors'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final e in _errors)
                    Text('• $e', style: const TextStyle(color: Color(0xFF991B1B))),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${_items.length} produit${_items.length > 1 ? 's' : ''} · $units unités · statut initial « En attente »',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('submit_request'),
                onPressed: _saving ? null : _submit,
                child: const Text('Envoyer la demande'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.index,
    required this.item,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final _ItemFields item;
  final bool canRemove;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final n = index + 1;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Produit $n',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                if (canRemove)
                  IconButton(
                    tooltip: 'Supprimer le produit $n',
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: onRemove,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            TextField(
              key: Key('item_name_$index'),
              controller: item.name,
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(labelText: 'Nom du produit'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: Key('item_ref_$index'),
              controller: item.ref,
              decoration:
                  const InputDecoration(labelText: 'Référence / lot (optionnel)'),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _QuantityStepper(
                  index: index,
                  value: item.quantity,
                  onChanged: (q) {
                    item.quantity = q;
                    onChanged();
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<ReturnReason>(
                    key: Key('item_reason_$index'),
                    initialValue: item.reason,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Motif'),
                    items: [
                      for (final r in ReturnReason.values)
                        DropdownMenuItem(value: r, child: Text(r.label)),
                    ],
                    onChanged: (r) {
                      item.reason = r;
                      onChanged();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper(
      {required this.index, required this.value, required this.onChanged});
  final int index;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quantité', style: TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          Container(
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppColors.fieldBorder),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Diminuer la quantité',
                  icon: const Icon(Icons.remove),
                  onPressed: value > 1 ? () => onChanged(value - 1) : null,
                ),
                SizedBox(
                  width: 32,
                  child: Text('$value',
                      key: Key('item_qty_$index'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                IconButton(
                  key: Key('item_qty_plus_$index'),
                  tooltip: 'Augmenter la quantité',
                  icon: const Icon(Icons.add),
                  onPressed: () => onChanged(value + 1),
                ),
              ],
            ),
          ),
        ],
      );
}
