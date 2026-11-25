import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/return_draft.dart';
import '../domain/return_request.dart';

/// Création d'une demande de retour par le magasin (US05), ou correction
/// d'une demande « À corriger » quand [initial] est fourni (US07).
class NewReturnScreen extends ConsumerStatefulWidget {
  const NewReturnScreen({super.key, this.initial});

  /// Demande à corriger ; `null` pour une nouvelle demande.
  final ReturnRequest? initial;

  @override
  ConsumerState<NewReturnScreen> createState() => _NewReturnScreenState();
}

class _ItemFields {
  _ItemFields();

  _ItemFields.from(ReturnItem item)
      : quantity = item.quantity,
        reason = item.reason {
    name.text = item.productName;
    ref.text = item.productRef;
  }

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
  late final _items = <_ItemFields>[
    if (widget.initial case final r?)
      for (final i in r.items) _ItemFields.from(i)
    else
      _ItemFields(),
  ];
  late final _parcels =
      TextEditingController(text: '${widget.initial?.parcels ?? 1}');
  late final _comment = TextEditingController(text: widget.initial?.comment ?? '');

  bool get _editing => widget.initial != null;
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
      final repo = ref.read(returnsRepositoryProvider);
      final String message;
      if (widget.initial case final r?) {
        await repo.resubmitRequest(r.id, draft, user);
        message = 'Demande ${r.ref} corrigée et renvoyée (« En attente »).';
      } else {
        final created = await repo.createRequest(draft, user);
        message = 'Demande ${created.ref} envoyée (« En attente »).';
      }
      if (!mounted) return;
      showMessage(context, message);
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
    final products = plural(_items.length, 'produit');
    return Scaffold(
      appBar: DetailAppBar(
        overline: _editing ? 'Correction demandée' : null,
        title: _editing ? 'Corriger ${widget.initial!.ref}' : 'Nouvelle demande',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (widget.initial?.supplierNote case final note? when _editing) ...[
            InfoBox('Fournisseur : $note', key: const Key('correction_note')),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: InfoTile(
                    icon: Icons.storefront_outlined,
                    label: 'Magasin',
                    value: (user?.name ?? '').replaceFirst(RegExp(r'^Magasin\s+'), '')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InfoTile(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: formatShortDate(
                        widget.initial?.createdAt ?? DateTime.now())),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text('Produits à retourner',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink)),
              ),
              Text(products,
                  style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
            ],
          ),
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
          DashedButton(
            key: const Key('add_item'),
            label: 'Ajouter un produit',
            onPressed: () => setState(() => _items.add(_ItemFields())),
          ),
          const SizedBox(height: 20),
          LabeledField(
            label: 'Nombre de colis estimé',
            fieldKey: const Key('parcels'),
            controller: _parcels,
            icon: Icons.inventory_2_outlined,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Commentaire (optionnel)',
            fieldKey: const Key('comment'),
            controller: _comment,
            hint: 'Ex. disponible le matin uniquement',
            maxLines: 3,
          ),
          if (_errors.isNotEmpty) ...[
            const SizedBox(height: 16),
            ErrorList(_errors, key: const Key('form_errors')),
          ],
        ],
      ),
      bottomNavigationBar: ActionBar(
        children: [
          Text(
            _editing
                ? '$products · ${plural(units, 'unité')} · repasse « En attente »'
                : '$products · ${plural(units, 'unité')} · statut initial « En attente »',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.ink2),
          ),
          const SizedBox(height: 10),
          AppButton(
            key: const Key('submit_request'),
            label: _editing ? 'Renvoyer la demande' : 'Envoyer la demande',
            icon: Icons.send_outlined,
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// Correction d'une demande (US07) : charge la demande puis ouvre le
/// formulaire prérempli. Seules les demandes « À corriger » sont modifiables.
class EditReturnScreen extends ConsumerStatefulWidget {
  const EditReturnScreen({super.key, required this.requestId});
  final String requestId;

  @override
  ConsumerState<EditReturnScreen> createState() => _EditReturnScreenState();
}

class _EditReturnScreenState extends ConsumerState<EditReturnScreen> {
  /// Demande chargée à l'ouverture : le formulaire n'est pas reconstruit
  /// quand le statut change après le renvoi.
  ReturnRequest? _initial;

  @override
  Widget build(BuildContext context) {
    if (_initial case final r?) return NewReturnScreen(initial: r);
    final value = ref.watch(requestProvider(widget.requestId));
    final r = value.value;
    if (r != null && r.status.canBeEdited) {
      _initial = r;
      return NewReturnScreen(initial: r);
    }
    return Scaffold(
      appBar: const DetailAppBar(title: 'Corriger la demande'),
      body: AsyncBody(
        value: value,
        data: (r) => EmptyState(
          icon: Icons.lock_outline,
          title: r == null ? 'Demande introuvable' : 'Demande non modifiable',
          message: r == null
              ? "Cette demande n'existe pas ou n'est plus accessible."
              : 'Cette demande est « ${r.status.label} » : seules les demandes '
                  '« À corriger » peuvent être modifiées.',
        ),
      ),
    );
  }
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

  /// Champ intégré à la carte : sans cadre, souligné au focus.
  static InputDecoration _inline(String hint, double size) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: size, color: AppColors.ink3),
        filled: false,
        isDense: true,
        constraints: const BoxConstraints(),
        contentPadding: const EdgeInsets.symmetric(vertical: 4),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.primary, width: 2)),
      );

  @override
  Widget build(BuildContext context) {
    final n = index + 1;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          key: Key('item_name_$index'),
                          controller: item.name,
                          onChanged: (_) => onChanged(),
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink),
                          decoration: _inline('Nom du produit $n', 15),
                        ),
                        TextField(
                          key: Key('item_ref_$index'),
                          controller: item.ref,
                          style: const TextStyle(fontSize: 13, color: AppColors.ink3),
                          decoration: _inline('Référence / lot (optionnel)', 13),
                        ),
                      ],
                    ),
                  ),
                ),
                if (canRemove)
                  IconButton(
                    tooltip: 'Supprimer le produit $n',
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: onRemove,
                  )
                else
                  const SizedBox(width: 12),
              ],
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Labeled(
                    label: 'Quantité',
                    stretch: false,
                    child: _QuantityStepper(
                      index: index,
                      value: item.quantity,
                      onChanged: (q) {
                        item.quantity = q;
                        onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Labeled(
                      label: 'Motif',
                      child: DropdownButtonFormField<ReturnReason>(
                        key: Key('item_reason_$index'),
                        initialValue: item.reason,
                        isExpanded: true,
                        hint: const Text('Choisir',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, color: AppColors.ink3)),
                        borderRadius: BorderRadius.circular(12),
                        decoration: const InputDecoration(
                            contentPadding: EdgeInsets.fromLTRB(14, 14, 8, 14)),
                        items: [
                          for (final r in ReturnReason.values)
                            DropdownMenuItem(
                                value: r,
                                child: Text(r.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 15))),
                        ],
                        onChanged: (r) {
                          item.reason = r;
                          onChanged();
                        },
                      ),
                    ),
                  ),
                ],
              ),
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
  Widget build(BuildContext context) => Container(
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.outline),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Diminuer la quantité',
              icon: const Icon(Icons.remove, size: 20),
              color: AppColors.ink,
              onPressed: value > 1 ? () => onChanged(value - 1) : null,
            ),
            SizedBox(
              width: 28,
              child: Text('$value',
                  key: Key('item_qty_$index'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
            ),
            IconButton(
              key: Key('item_qty_plus_$index'),
              tooltip: 'Augmenter la quantité',
              icon: const Icon(Icons.add, size: 20),
              color: AppColors.ink,
              onPressed: () => onChanged(value + 1),
            ),
          ],
        ),
      );
}
