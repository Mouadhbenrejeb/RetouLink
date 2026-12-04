import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../planning/domain/collection.dart';
import '../../returns/domain/return_request.dart';
import '../domain/return_stats.dart';
import 'supplier_home_screen.dart';

/// Couleur de barre de chaque motif de retour.
const _reasonColors = {
  ReturnReason.shortDate: Color(0xFFB45309),
  ReturnReason.damaged: Color(0xFFB91C1C),
  ReturnReason.deliveryError: Color(0xFF1E40AF),
  ReturnReason.unsold: Color(0xFF15803D),
};

/// Nombre de magasins affichés dans « Retours par magasin ».
const _topStores = 5;

/// Tableau de bord statistique des retours (US22) : volumes, motifs,
/// magasins et taux de remplissage des collectes, sur une période.
class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  StatsPeriod _period = StatsPeriod.days30;

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(allRequestsProvider);
    final collections = ref.watch(collectionsProvider);
    final AsyncValue<(List<ReturnRequest>, List<Collection>)> data =
        switch ((requests, collections)) {
      (AsyncData(value: final r), AsyncData(value: final c)) => AsyncData((r, c)),
      (AsyncError(:final error, :final stackTrace), _) ||
      (_, AsyncError(:final error, :final stackTrace)) =>
        AsyncError(error, stackTrace),
      _ => const AsyncLoading(),
    };
    return Scaffold(
      appBar: const BigAppBar(
        overline: 'Responsable logistique',
        title: 'Statistiques',
        actions: [NotificationBell(), LogoutButton()],
      ),
      bottomNavigationBar: const SupplierBottomNav(selectedIndex: 2),
      body: AsyncBody(
        value: data,
        data: (d) {
          final now = DateTime.now();
          final stats = computeReturnStats(d.$1, d.$2, period: _period, now: now);
          final start = _period.startFrom(now);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              FilterChips<StatsPeriod>(
                options: [
                  for (final p in StatsPeriod.values)
                    ChipOption(p, p.label, key: Key('stats_period_${p.name}')),
                ],
                selected: _period,
                onSelected: (p) => setState(() => _period = p),
              ),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  start == null
                      ? 'Tout l\'historique des demandes'
                      : 'Demandes créées depuis le ${formatShortDate(start)}',
                  key: const Key('stats_period_caption'),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink2),
                ),
              ),
              const SizedBox(height: 12),
              if (stats.isEmpty)
                const EmptyState(
                  key: Key('stats_empty'),
                  icon: Icons.insights_outlined,
                  title: 'Aucune donnée sur la période',
                  message: 'Choisissez une période plus longue ou revenez quand '
                      'des demandes auront été reçues.',
                )
              else ...[
                _Kpis(stats),
                const SizedBox(height: 16),
                _StatusSection(stats),
                const SizedBox(height: 12),
                _ReasonSection(stats),
                const SizedBox(height: 12),
                _StoreSection(stats),
                const SizedBox(height: 12),
                _CollectionSection(stats.collections),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Kpis extends StatelessWidget {
  const _Kpis(this.stats);
  final ReturnStats stats;

  @override
  Widget build(BuildContext context) {
    final delay = stats.averageDecisionDelay;
    final rate = stats.validationRate;
    return _TileGrid(tiles: [
      _Kpi('kpi_requests', 'Demandes reçues', '${stats.requests}'),
      _Kpi('kpi_parcels', 'Colis retournés', '${stats.parcels}'),
      _Kpi('kpi_validation', 'Taux de validation',
          rate == null ? '—' : formatPercent(rate)),
      _Kpi('kpi_delay', 'Délai moyen de décision',
          delay == null ? '—' : formatDelay(delay)),
    ]);
  }
}

class _Kpi {
  const _Kpi(this.key, this.label, this.value);
  final String key;
  final String label;
  final String value;
}

/// Tuiles valeur + libellé, deux par ligne.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.tiles});
  final List<_Kpi> tiles;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < tiles.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _tile(tiles[i])),
                  const SizedBox(width: 10),
                  Expanded(
                      child: i + 1 < tiles.length
                          ? _tile(tiles[i + 1])
                          : const SizedBox.shrink()),
                ],
              ),
            ),
          ],
        ],
      );

  Widget _tile(_Kpi k) => Semantics(
        label: '${k.label} : ${k.value}',
        excludeSemantics: true,
        child: Container(
          key: Key(k.key),
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.divider),
              borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(k.value,
                  key: Key('${k.key}_value'),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text(k.label,
                  style: const TextStyle(fontSize: 12, color: AppColors.ink2)),
            ],
          ),
        ),
      );
}

/// Carte de section : titre (en-tête accessible) puis contenu.
class _Section extends StatelessWidget {
  const _Section(
      {required this.id, required this.title, this.subtitle, required this.children});
  final String id;
  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        key: Key('stats_section_$id'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!,
                    style: const TextStyle(fontSize: 12, color: AppColors.ink3)),
              ],
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      );
}

/// Barre horizontale : libellé et valeur en texte, longueur proportionnelle.
class _BarRow extends StatelessWidget {
  const _BarRow({
    super.key,
    required this.label,
    required this.value,
    required this.share,
    required this.color,
  });

  final String label;

  /// Valeur affichée en texte, ex. « 12 · 40 % ».
  final String value;

  /// Longueur de la barre, entre 0 et 1.
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label : $value',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(label,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink)),
                  ),
                  const SizedBox(width: 8),
                  Text(value,
                      style: const TextStyle(fontSize: 13, color: AppColors.ink2)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 10,
                  color: AppColors.surfaceVariant,
                  alignment: Alignment.centerLeft,
                  // La barre se remplit à l'apparition.
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: share.clamp(0.0, 1.0)),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, w, _) => FractionallySizedBox(
                      widthFactor: w,
                      heightFactor: 1,
                      child: ColoredBox(color: color),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _StatusSection extends StatelessWidget {
  const _StatusSection(this.stats);
  final ReturnStats stats;

  @override
  Widget build(BuildContext context) => _Section(
        id: 'status',
        title: 'Demandes par statut',
        subtitle: plural(stats.requests, 'demande'),
        children: [
          for (final b in stats.byStatus)
            _BarRow(
              key: Key('stats_status_${b.key.name}'),
              label: b.label,
              value: '${b.value} · ${b.percent}',
              share: b.share,
              color: statusColors(b.key).foreground,
            ),
        ],
      );
}

class _ReasonSection extends StatelessWidget {
  const _ReasonSection(this.stats);
  final ReturnStats stats;

  @override
  Widget build(BuildContext context) => _Section(
        id: 'reasons',
        title: 'Motifs de retour',
        subtitle: '${plural(stats.totalUnits, 'unité')} déclarées',
        children: [
          for (final b in stats.byReason)
            _BarRow(
              key: Key('stats_reason_${b.key.name}'),
              label: b.label,
              value: '${plural(b.value, 'unité')} · ${b.percent}',
              share: b.share,
              color: _reasonColors[b.key]!,
            ),
        ],
      );
}

class _StoreSection extends StatelessWidget {
  const _StoreSection(this.stats);
  final ReturnStats stats;

  @override
  Widget build(BuildContext context) {
    final top = stats.byStore.take(_topStores).toList();
    final max = top.isEmpty ? 0 : top.first.requests;
    return _Section(
      id: 'stores',
      title: 'Retours par magasin',
      subtitle: stats.byStore.length > _topStores
          ? '$_topStores premiers sur ${stats.byStore.length} magasins'
          : plural(stats.byStore.length, 'magasin'),
      children: [
        if (top.isEmpty)
          const Text('Aucune demande sur la période.',
              style: TextStyle(fontSize: 14, color: AppColors.ink2)),
        for (final s in top)
          _BarRow(
            key: Key('stats_store_${s.storeId}'),
            label: s.storeName,
            value: '${plural(s.requests, 'demande')} · ${plural(s.parcels, 'colis', 'colis')}',
            share: max == 0 ? 0 : s.requests / max,
            color: AppColors.primary,
          ),
      ],
    );
  }
}

class _CollectionSection extends StatelessWidget {
  const _CollectionSection(this.c);
  final CollectionStats c;

  @override
  Widget build(BuildContext context) {
    final fill = c.averageFillRate;
    return _Section(
      id: 'collections',
      title: 'Collectes',
      subtitle: 'Collectes prévues ou réalisées sur la période',
      children: [
        _TileGrid(tiles: [
          _Kpi('collections_count', 'Collectes', '${c.count}'),
          _Kpi('collections_fill', 'Remplissage moyen',
              fill == null ? '—' : formatPercent(fill)),
          _Kpi('collections_parcels', 'Colis collectés', '${c.parcelsCollected}'),
          _Kpi('collections_problems', 'Arrêts en problème', '${c.problemStops}'),
        ]),
      ],
    );
  }
}
