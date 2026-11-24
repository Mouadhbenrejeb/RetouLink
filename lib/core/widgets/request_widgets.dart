import 'package:flutter/material.dart';

import '../../features/returns/domain/return_request.dart';
import '../theme/app_theme.dart';
import 'formatters.dart';

/// Produits d'une demande : nom, motif, référence et quantité.
class ReturnItemsCard extends StatelessWidget {
  const ReturnItemsCard(this.items, {super.key});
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

/// Historique d'une demande (US08) : statut, auteur, date et remarque.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline(this.history, {super.key});
  final List<StatusChange> history;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final (i, h) in history.indexed)
            IntrinsicHeight(
              key: Key('history_$i'),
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
