import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../returns/domain/return_request.dart';
import '../domain/review_decision.dart';

/// Examen d'une demande : valider, demander correction ou refuser (US10).
class ReviewDetailScreen extends ConsumerStatefulWidget {
  const ReviewDetailScreen({super.key, required this.requestId});
  final String requestId;

  @override
  ConsumerState<ReviewDetailScreen> createState() => _ReviewDetailScreenState();
}

class _ReviewDetailScreenState extends ConsumerState<ReviewDetailScreen> {
  final _note = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _decide(ReturnRequest request, ReviewDecision decision) async {
    final reviewer = ref.read(authRepositoryProvider).currentUser;
    if (reviewer == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final change = await ref
          .read(reviewServiceProvider)
          .review(request, decision, reviewer: reviewer, note: _note.text);
      if (!mounted) return;
      showMessage(context, '${request.ref} : ${change.status.label}.');
      context.pop();
    } on ReviewException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Enregistrement impossible : $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(requestProvider(widget.requestId));
    return Scaffold(
      appBar: AppBar(title: Text(value.value?.ref ?? 'Demande')),
      body: AsyncBody(
        value: value,
        data: (r) => r == null
            ? const Center(child: Text('Demande introuvable.'))
            : _body(r),
      ),
      bottomNavigationBar: value.value?.status.canBeReviewed == true
          ? _actions(value.value!)
          : null,
    );
  }

  Widget _body(ReturnRequest r) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(r.storeName,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      StatusBadge(r.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Créée le ${dateTimeFormat.format(r.createdAt)}',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Stat('Produits', '${r.items.length}'),
                      const SizedBox(width: 8),
                      _Stat('Unités', '${r.totalUnits}'),
                      const SizedBox(width: 8),
                      _Stat('Colis', '${r.parcels}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                for (final i in r.items)
                  ListTile(
                    title: Text(i.productName,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text([
                      i.reason.label,
                      if (i.productRef.isNotEmpty) i.productRef,
                    ].join(' · ')),
                    trailing: Text('× ${i.quantity}',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
          if (r.comment != null) ...[
            const SizedBox(height: 12),
            NoteBox('Commentaire du magasin : ${r.comment}'),
          ],
          const SizedBox(height: 16),
          if (r.status.canBeReviewed) ...[
            TextField(
              key: const Key('review_note'),
              controller: _note,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Remarque au magasin',
                hintText: 'Obligatoire en cas de refus ou de correction',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  key: const Key('review_error'),
                  style: const TextStyle(color: AppColors.danger)),
            ],
          ] else
            NoteBox(
              'Décision déjà prise : ${r.status.label}'
              '${r.supplierNote != null ? ' — ${r.supplierNote}' : ''}',
            ),
          const SizedBox(height: 16),
          const Text('Historique',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (final h in r.history)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                '${dateTimeFormat.format(h.at)} · ${h.status.label} · ${h.by}'
                '${h.note != null ? ' — ${h.note}' : ''}',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ),
        ],
      );

  Widget _actions(ReturnRequest r) => SafeArea(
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
              FilledButton.icon(
                key: const Key('approve'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                onPressed: _saving ? null : () => _decide(r, ReviewDecision.approve),
                icon: const Icon(Icons.check),
                label: const Text('Valider la demande'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('request_correction'),
                      onPressed: _saving
                          ? null
                          : () => _decide(r, ReviewDecision.requestCorrection),
                      child: const Text('Demander correction'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      onPressed: _saving ? null : () => _decide(r, ReviewDecision.reject),
                      child: const Text('Refuser'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: AppColors.background, borderRadius: BorderRadius.circular(10)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              Text(value,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
}
