import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/return_request.dart';

/// Espace Magasin : mes demandes et leur statut, en temps réel (US06).
class StoreHomeScreen extends ConsumerWidget {
  const StoreHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final requests = ref.watch(storeRequestsProvider);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user?.name ?? '',
                style: const TextStyle(fontSize: 14, color: AppColors.muted,
                    fontWeight: FontWeight.w400)),
            const Text('Mes retours'),
          ],
        ),
        actions: const [LogoutButton(), SizedBox(width: 8)],
      ),
      body: AsyncBody(
        value: requests,
        data: (list) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            _Counters(list),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('new_request'),
              onPressed: () => context.push('/magasin/nouvelle'),
              icon: const Icon(Icons.add),
              label: const Text('Nouvelle demande de retour'),
            ),
            const SizedBox(height: 20),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text("Vous n'avez encore aucune demande de retour.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted)),
              ),
            for (final r in list) ...[
              _RequestCard(r),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _Counters extends StatelessWidget {
  const _Counters(this.list);
  final List<ReturnRequest> list;

  int _count(ReturnStatus s) => list.where((r) => r.status == s).length;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('En attente', _count(ReturnStatus.pending)),
      ('À corriger', _count(ReturnStatus.correction)),
      ('Validées', _count(ReturnStatus.approved) + _count(ReturnStatus.planned)),
    ];
    return Row(
      children: [
        for (final (i, (label, n)) in tiles.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$n',
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w700)),
                    Text(label,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard(this.r);
  final ReturnRequest r;

  @override
  Widget build(BuildContext context) {
    final showNote = r.supplierNote != null &&
        (r.status == ReturnStatus.correction || r.status == ReturnStatus.rejected);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(r.ref,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                ),
                StatusBadge(r.status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${r.items.length} produit${r.items.length > 1 ? 's' : ''} · '
              '${r.totalUnits} unités · créée le ${dateFormat.format(r.createdAt)}',
              style: const TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            if (showNote) ...[
              const SizedBox(height: 8),
              NoteBox('Fournisseur : ${r.supplierNote}'),
            ],
          ],
        ),
      ),
    );
  }
}
