import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/return_request.dart';

/// Détail d'une demande côté magasin, avec son historique (US08).
class StoreRequestDetailScreen extends ConsumerWidget {
  const StoreRequestDetailScreen({super.key, required this.requestId});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(requestProvider(requestId));
    final r = value.value;
    return Scaffold(
      appBar: DetailAppBar(
        overline: r?.storeName,
        title: r?.ref ?? 'Demande',
        trailing: r == null ? null : StatusBadge(r.status),
      ),
      body: AsyncBody(
        value: value,
        data: (r) => r == null
            ? const Center(child: Text('Demande introuvable.'))
            : _Body(r),
      ),
      bottomNavigationBar: r != null && r.status.canBeEdited
          ? ActionBar(
              children: [
                AppButton(
                  key: const Key('edit_request'),
                  label: 'Corriger et renvoyer',
                  icon: Icons.edit_outlined,
                  onPressed: () =>
                      context.push('/magasin/demande/${r.id}/corriger'),
                ),
              ],
            )
          : null,
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.r);
  final ReturnRequest r;

  @override
  Widget build(BuildContext context) {
    final note = r.supplierNote;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            Expanded(child: StatTile(label: 'Produits', value: '${r.items.length}')),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: 'Unités', value: '${r.totalUnits}')),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: 'Colis', value: '${r.parcels}')),
          ],
        ),
        const SizedBox(height: 8),
        Text('Créée le ${formatDateTime(r.createdAt)}',
            style: const TextStyle(fontSize: 13, color: AppColors.ink3)),
        if (note != null && r.status == ReturnStatus.correction) ...[
          const SizedBox(height: 12),
          InfoBox('Correction demandée : $note', key: const Key('supplier_note')),
        ] else if (note != null && r.status == ReturnStatus.rejected) ...[
          const SizedBox(height: 12),
          InfoBox('Motif du refus : $note',
              key: const Key('supplier_note'), tone: InfoBoxTone.danger),
        ],
        const SizedBox(height: 12),
        ReturnItemsCard(r.items),
        if (r.comment != null) ...[
          const SizedBox(height: 12),
          InfoBox('Votre commentaire : ${r.comment}', tone: InfoBoxTone.neutral),
        ],
        const SizedBox(height: 20),
        const Text('Historique',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
        const SizedBox(height: 10),
        if (r.history.isEmpty)
          const Text('Aucun changement de statut enregistré.',
              style: TextStyle(fontSize: 13, color: AppColors.ink3))
        else
          StatusTimeline(r.history),
      ],
    );
  }
}
