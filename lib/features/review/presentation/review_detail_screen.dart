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
            : _body(r),
      ),
      bottomNavigationBar: r?.status.canBeReviewed == true ? _actions(r!) : null,
    );
  }

  Widget _body(ReturnRequest r) => ListView(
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
          const SizedBox(height: 12),
          _ItemsCard(r.items),
          if (r.comment != null) ...[
            const SizedBox(height: 12),
            InfoBox('Commentaire du magasin : ${r.comment}',
                tone: InfoBoxTone.neutral),
          ],
          const SizedBox(height: 16),
          if (r.status.canBeReviewed)
            LabeledField(
              label: 'Remarque au magasin',
              fieldKey: const Key('review_note'),
              controller: _note,
              hint: 'Obligatoire en cas de refus ou de correction',
              maxLines: 3,
              error: _error == null
                  ? null
                  : Text(_error!,
                      key: const Key('review_error'),
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.danger)),
            )
          else if (r.supplierNote != null)
            InfoBox('Remarque envoyée : ${r.supplierNote}'),
          if (r.history.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text('Historique',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 10),
            _Timeline(r.history),
          ],
        ],
      );

  Widget _actions(ReturnRequest r) => ActionBar(
        children: [
          AppButton(
            key: const Key('approve'),
            label: 'Valider la demande',
            icon: Icons.check,
            variant: AppButtonVariant.success,
            onPressed: _saving ? null : () => _decide(r, ReviewDecision.approve),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  key: const Key('request_correction'),
                  label: 'Correction',
                  variant: AppButtonVariant.outline,
                  onPressed: _saving
                      ? null
                      : () => _decide(r, ReviewDecision.requestCorrection),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  key: const Key('reject'),
                  label: 'Refuser',
                  variant: AppButtonVariant.danger,
                  onPressed: _saving ? null : () => _decide(r, ReviewDecision.reject),
                ),
              ),
            ],
          ),
        ],
      );
}

class _ItemsCard extends StatelessWidget {
  const _ItemsCard(this.items);
  final List<ReturnItem> items;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(
          children: [
            for (final (i, item) in items.indexed) ...[
              if (i > 0) const Divider(indent: 16, endIndent: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.productName,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink)),
                          const SizedBox(height: 2),
                          Text(
                            [
                              item.reason.label,
                              if (item.productRef.isNotEmpty) item.productRef,
                            ].join(' · '),
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.ink3),
                          ),
                        ],
                      ),
                    ),
                    Text('× ${item.quantity}',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink)),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
}

class _Timeline extends StatelessWidget {
  const _Timeline(this.history);
  final List<StatusChange> history;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final (i, h) in history.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 20,
                    child: Column(
                      children: [
                        const SizedBox(height: 5),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                              color: statusColors(h.status).foreground,
                              shape: BoxShape.circle),
                        ),
                        if (i < history.length - 1)
                          Expanded(
                            child: Container(width: 2, color: AppColors.divider),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(h.status.label,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink)),
                          Text('${h.by} · ${formatDateTime(h.at)}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.ink3)),
                          if (h.note != null) ...[
                            const SizedBox(height: 2),
                            Text(h.note!,
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.ink2)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
}
