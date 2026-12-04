import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/domain/app_user.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../domain/return_request.dart';
import '../domain/tracking.dart';

/// Espace Magasin › Suivi : avancement des demandes en cours (créée,
/// examinée, planifiée, collectée) et collectes récentes, en temps réel.
class StoreTrackingScreen extends ConsumerWidget {
  const StoreTrackingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final requests = ref.watch(storeRequestsProvider);
    return Scaffold(
      appBar: BigAppBar(
        overline: user?.name ?? '',
        title: 'Suivi',
        actions: const [NotificationBell(), LogoutButton()],
      ),
      bottomNavigationBar: const RoleBottomNav(
        role: UserRole.store,
        selectedIndex: 1,
      ),
      body: AsyncBody(
        value: requests,
        data: (list) {
          final ongoing = inProgressRequests(list);
          final collected = recentlyCollected(list, now: DateTime.now());
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'En cours',
                      value: '${ongoing.length}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'Planifiées',
                      value:
                          '${ongoing.where((r) => r.status == ReturnStatus.planned).length}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'Collectées (14 j)',
                      value: '${collected.length}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const _SectionTitle('Demandes en cours'),
              const SizedBox(height: 10),
              if (ongoing.isEmpty)
                const EmptyState(
                  key: Key('tracking_empty'),
                  icon: Icons.local_shipping_outlined,
                  title: 'Aucune demande en cours',
                  message:
                      'Vos demandes en attente, validées ou planifiées '
                      'apparaîtront ici jusqu’à leur collecte.',
                ),
              for (final (motionIndex, r) in ongoing.indexed) ...[
                FadeSlideIn(index: motionIndex, child: _TrackingCard(r)),
                const SizedBox(height: 10),
              ],
              if (collected.isNotEmpty) ...[
                const SizedBox(height: 10),
                const _SectionTitle('Récemment collectées'),
                const SizedBox(height: 10),
                for (final (motionIndex, r) in collected.indexed) ...[
                  FadeSlideIn(index: motionIndex, child: _TrackingCard(r)),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
    ),
  );
}

class _TrackingCard extends StatelessWidget {
  const _TrackingCard(this.r);
  final ReturnRequest r;

  @override
  Widget build(BuildContext context) {
    final last = r.history.isEmpty ? null : r.history.last;
    final collection = r.status == ReturnStatus.planned
        ? plannedCollectionInfo(r)
        : null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('tracking_${r.ref}'),
        onTap: () => context.push('/magasin/demande/${r.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      r.ref,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  StatusBadge(r.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                requestSummary(r),
                style: const TextStyle(fontSize: 13, color: AppColors.ink2),
              ),
              const SizedBox(height: 14),
              StepTracker(r.status, key: Key('tracker_${r.ref}')),
              if (last != null) ...[
                const SizedBox(height: 12),
                Text(
                  '${formatDateTime(last.at)} · ${last.by}',
                  key: Key('tracking_last_${r.ref}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.ink3),
                ),
                if (last.note != null && collection == null) ...[
                  const SizedBox(height: 2),
                  Text(
                    last.note!,
                    style: const TextStyle(fontSize: 13, color: AppColors.ink2),
                  ),
                ],
              ],
              if (collection != null) ...[
                const SizedBox(height: 10),
                InfoBox(
                  collection,
                  key: Key('tracking_collection_${r.ref}'),
                  icon: Icons.event_outlined,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Suivi horizontal « Créée → Examinée → Planifiée → Collectée », étape
/// courante mise en avant ; une demande à corriger ou refusée est signalée
/// sur l'étape « Examinée ».
class StepTracker extends StatelessWidget {
  const StepTracker(this.status, {super.key});
  final ReturnStatus status;

  @override
  Widget build(BuildContext context) {
    final current = trackingStepOf(status);
    final alert =
        status == ReturnStatus.correction || status == ReturnStatus.rejected;
    final alertColor = statusColors(status).foreground;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final step in TrackingStep.values) ...[
          if (step.index > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Container(
                  height: 2,
                  color: step.index <= current.index
                      ? AppColors.primary
                      : AppColors.divider,
                ),
              ),
            ),
          _Step(
            step: step,
            label: step == current && alert ? status.label : step.label,
            done:
                step.index < current.index ||
                (step == current && status == ReturnStatus.collected),
            current: step == current,
            color: step == current && alert ? alertColor : AppColors.primary,
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.step,
    required this.label,
    required this.done,
    required this.current,
    required this.color,
  });
  final TrackingStep step;
  final String label;
  final bool done;
  final bool current;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reached = done || current;
    return SizedBox(
      width: 64,
      child: Column(
        children: [
          Container(
            key: current ? Key('step_current_${step.name}') : null,
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: reached ? color : AppColors.surface,
              border: Border.all(
                color: reached ? color : AppColors.outline,
                width: 2,
              ),
              boxShadow: current && !done
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.25),
                        spreadRadius: 3,
                      ),
                    ]
                  : null,
            ),
            child: done
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : current
                ? Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: current ? FontWeight.w700 : FontWeight.w500,
              color: current
                  ? color
                  : (reached ? AppColors.ink2 : AppColors.ink3),
            ),
          ),
        ],
      ),
    );
  }
}
