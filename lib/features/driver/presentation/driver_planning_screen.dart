import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/domain/app_user.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../planning/domain/ai_planning.dart' show formatIsoDate;
import '../../planning/domain/collection.dart';
import '../domain/tour.dart';
import 'driver_home_screen.dart';

/// Espace Chauffeur › Planning : collectes à venir jour par jour, puis
/// celles terminées des 7 derniers jours. Une ligne ouvre « Ma tournée »
/// sur la collecte choisie.
class DriverPlanningScreen extends ConsumerWidget {
  const DriverPlanningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final collections = ref.watch(driverCollectionsProvider);
    return Scaffold(
      appBar: BigAppBar(
        overline: user == null ? 'Chauffeur' : 'Chauffeur · ${user.name}',
        title: 'Planning',
        actions: const [NotificationBell(), LogoutButton()],
      ),
      bottomNavigationBar:
          const RoleBottomNav(role: UserRole.driver, selectedIndex: 1),
      body: AsyncBody(
        value: collections,
        data: (all) {
          final now = DateTime.now();
          final plan = driverPlanning(all, user?.id ?? '', now: now);
          if (plan.upcoming.isEmpty && plan.recent.isEmpty) {
            return const Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  key: Key('planning_empty'),
                  icon: Icons.calendar_month_outlined,
                  title: 'Aucune collecte planifiée',
                  message: 'Vos prochaines collectes apparaîtront ici dès que le '
                      'responsable logistique les aura planifiées.',
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                      child: StatTile(
                          label: 'À venir', value: '${plan.upcoming.length}')),
                  const SizedBox(width: 8),
                  Expanded(
                      child: StatTile(
                          label: 'Colis à collecter',
                          value:
                              '${plan.upcoming.fold<int>(0, (s, c) => s + c.totalParcels)}')),
                  const SizedBox(width: 8),
                  Expanded(
                      child: StatTile(
                          label: 'Terminées (7 j)', value: '${plan.recent.length}')),
                ],
              ),
              const SizedBox(height: 20),
              const _SectionTitle('À venir'),
              const SizedBox(height: 10),
              if (plan.upcoming.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: InfoBox('Aucune collecte à venir pour le moment.',
                      tone: InfoBoxTone.neutral),
                ),
              ..._byDay(plan.upcoming, now),
              if (plan.recent.isNotEmpty) ...[
                const SizedBox(height: 10),
                const _SectionTitle('7 derniers jours'),
                const SizedBox(height: 10),
                ..._byDay(plan.recent, now),
              ],
            ],
          );
        },
      ),
    );
  }

  /// En-tête par jour puis les collectes de ce jour.
  List<Widget> _byDay(List<Collection> list, DateTime now) {
    final widgets = <Widget>[];
    DateTime? day;
    for (final c in list) {
      final d = DateTime(c.date.year, c.date.month, c.date.day);
      if (d != day) {
        day = d;
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 6, top: 2),
          child: Text(_dayLabel(d, now),
              key: Key('planning_day_${formatIsoDate(d)}'),
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary)),
        ));
      }
      widgets
        ..add(_PlanningRow(c))
        ..add(const SizedBox(height: 10));
    }
    return widgets;
  }

  static String _dayLabel(DateTime d, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final diff = d.difference(today).inDays;
    final long = formatLongDate(d);
    final capitalized = long.isEmpty ? long : long[0].toUpperCase() + long.substring(1);
    return switch (diff) {
      0 => "Aujourd'hui · $long",
      1 => 'Demain · $long',
      -1 => 'Hier · $long',
      _ => capitalized,
    };
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink));
}

class _PlanningRow extends StatelessWidget {
  const _PlanningRow(this.c);
  final Collection c;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('planning_${c.id}'),
          onTap: () => context.go(Uri(
              path: UserRole.driver.homePath,
              queryParameters: {'collection': c.id}).toString()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(c.zone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink)),
                          ),
                          const SizedBox(width: 8),
                          CollectionStatusPill(c.status, response: c.driverResponse),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                          '${formatShortDate(c.date)}'
                          '${c.stops.isEmpty ? '' : ' · départ ${c.stops.first.plannedTime}'}'
                          ' · ${c.vehiclePlate}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: AppColors.ink2)),
                      const SizedBox(height: 2),
                      Text(
                          '${plural(c.stops.length, 'arrêt')} · '
                          '${c.totalParcels} colis',
                          key: Key('planning_counts_${c.id}'),
                          style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.ink3),
              ],
            ),
          ),
        ),
      );
}
