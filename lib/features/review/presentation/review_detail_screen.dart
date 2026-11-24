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
          ReturnItemsCard(r.items),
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
            StatusTimeline(r.history),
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
