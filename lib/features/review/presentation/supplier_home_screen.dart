import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../returns/domain/return_request.dart';

/// Espace Fournisseur : demandes à examiner, en attente d'abord (US09).
class SupplierHomeScreen extends ConsumerWidget {
  const SupplierHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requests = ref.watch(allRequestsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Demandes de retour'),
        actions: const [LogoutButton(), SizedBox(width: 8)],
      ),
      body: AsyncBody(
        value: requests,
        data: (list) {
          final pending = list.where((r) => r.status == ReturnStatus.pending).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(
                pending == 0
                    ? 'Aucune demande à examiner.'
                    : '$pending demande${pending > 1 ? 's' : ''} à examiner',
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              for (final r in list) ...[
                _RequestTile(r),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile(this.r);
  final ReturnRequest r;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('request_${r.ref}'),
          onTap: () => context.push('/fournisseur/demande/${r.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('${r.ref} · ${r.storeName}',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                    StatusBadge(r.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${r.items.length} produit${r.items.length > 1 ? 's' : ''} · '
                  '${r.totalUnits} unités · ${r.parcels} colis · ${dateFormat.format(r.createdAt)}',
                  style: const TextStyle(fontSize: 14, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      );
}
