import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../planning/domain/collection.dart';

/// Couleurs du badge d'un arrêt (contraste ≥ 4,5:1).
BadgeColors stopColors(StopStatus s) => switch (s) {
      StopStatus.toDo =>
        (background: AppColors.surfaceVariant, foreground: const Color(0xFF334155)),
      StopStatus.arrived =>
        (background: AppColors.infoContainer, foreground: AppColors.info),
      StopStatus.collected =>
        (background: const Color(0xFFDCFCE7), foreground: AppColors.success),
      StopStatus.problem =>
        (background: AppColors.dangerContainer, foreground: AppColors.danger),
    };

/// Badge de l'état d'un arrêt : À faire, Arrivé, Collecté, Problème.
class StopBadge extends StatelessWidget {
  const StopBadge(this.status, {super.key});
  final StopStatus status;

  @override
  Widget build(BuildContext context) => Pill(status.label, stopColors(status));
}

/// Numéro d'ordre de passage dans un rond (couleur selon l'état).
class StopNumber extends StatelessWidget {
  const StopNumber(this.stop, {super.key});
  final CollectionStop stop;

  @override
  Widget build(BuildContext context) {
    final color = switch (stop.status) {
      StopStatus.collected => AppColors.success,
      StopStatus.problem => AppColors.danger,
      _ => AppColors.primary,
    };
    return CircleAvatar(
      radius: 14,
      backgroundColor: color,
      child: stop.status == StopStatus.collected
          ? const Icon(Icons.check, size: 16, color: Colors.white)
          : Text('${stop.order}',
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}

/// Barre d'avancement « 2 / 4 arrêts terminés ».
class TourProgress extends StatelessWidget {
  const TourProgress(
      {super.key, required this.done, required this.total, this.onDark = false});
  final int done;
  final int total;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$done arrêts terminés sur $total',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$done / ${plural(total, 'arrêt')} terminés',
                key: const Key('tour_progress'),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: onDark ? Colors.white : AppColors.ink2)),
            const SizedBox(height: 6),
            AnimatedBar(
              value: total == 0 ? 0 : done / total,
              color: onDark ? AppColors.accent : AppColors.success,
              background: onDark
                  ? Colors.white.withValues(alpha: 0.2)
                  : AppColors.surfaceVariant,
            ),
          ],
        ),
      );
}

String _hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// « Arrivé à 08:31 », « Collecté à 08:42 », « Problème signalé à 09:10 ».
String? stopTimeLine(CollectionStop s) => switch (s.status) {
      StopStatus.arrived when s.arrivedAt != null => 'Arrivé à ${_hm(s.arrivedAt!)}',
      StopStatus.collected when s.doneAt != null => 'Collecté à ${_hm(s.doneAt!)}',
      StopStatus.problem when s.doneAt != null => 'Problème signalé à ${_hm(s.doneAt!)}',
      _ => null,
    };
