import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../planning/domain/collection.dart';
import '../../planning/presentation/route_map.dart';

/// Mission « À confirmer » : carte nuit du trajet, chiffres clés, glisser
/// pour accepter, ou refuser avec un motif.
class MissionOffer extends StatelessWidget {
  const MissionOffer({
    super.key,
    required this.collection,
    required this.onAccept,
    required this.onRefuse,
    this.busy = false,
  });

  final Collection collection;
  final VoidCallback onAccept;
  final VoidCallback onRefuse;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = collection;
    final start = c.stops.isEmpty ? null : c.stops.first.plannedTime;
    return Container(
      key: const Key('mission_offer'),
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(30),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              RouteMap(
                depot: c.depot,
                stops: [for (final s in c.stops) s.toPlanningStop()],
                dark: true,
                radius: 0,
                height: 290,
                showChip: false,
              ),
              const Positioned(
                left: 14,
                top: 14,
                child: _Flag('Nouvelle mission'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Proposée par ${c.createdBy} · ${formatDateTime(c.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onDarkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  c.zone,
                  key: const Key('mission_zone'),
                  style: const TextStyle(
                    fontSize: 26,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    formatLongDate(c.date),
                    if (start != null) 'départ $start',
                    c.vehiclePlate,
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onDarkMuted,
                  ),
                ),
                const SizedBox(height: 20),
                MissionNumbers(c),
                const SizedBox(height: 22),
                SwipeToAccept(
                  key: const Key('mission_accept'),
                  label: 'Glisser pour accepter',
                  busy: busy,
                  onAccepted: onAccept,
                ),
                const SizedBox(height: 4),
                TextButton(
                  key: const Key('mission_refuse'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onDarkMuted,
                  ),
                  onPressed: busy ? null : onRefuse,
                  child: const Text(
                    'Refuser la mission',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Chiffres clés d'une tournée, en grand sur fond nuit.
class MissionNumbers extends StatelessWidget {
  const MissionNumbers(this.c, {super.key});
  final Collection c;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('${c.stops.length}', c.stops.length > 1 ? 'arrêts' : 'arrêt'),
      ('${c.totalParcels}', 'colis'),
      (c.distanceKm.round().toString(), 'km'),
      (formatDuration(c.durationMin), 'prévues'),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final (v, l) in items)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    l,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onDarkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Flag extends StatelessWidget {
  const _Flag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    height: 36,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.ink,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );
}

/// Bouton « glisser pour accepter » : le rond noir suit le doigt ; au-delà
/// de 80 % de la course, la mission est acceptée. Un appui long ou le
/// lecteur d'écran (action « activer ») acceptent aussi.
class SwipeToAccept extends StatefulWidget {
  const SwipeToAccept({
    super.key,
    required this.label,
    required this.onAccepted,
    this.busy = false,
  });

  final String label;
  final VoidCallback onAccepted;
  final bool busy;

  @override
  State<SwipeToAccept> createState() => _SwipeToAcceptState();
}

class _SwipeToAcceptState extends State<SwipeToAccept> {
  static const _height = 64.0;
  static const _knob = 52.0;
  double _dx = 0;

  @override
  void didUpdateWidget(SwipeToAccept old) {
    super.didUpdateWidget(old);
    // Envoi terminé (échec compris) : le rond revient au départ.
    if (old.busy && !widget.busy) _dx = 0;
  }

  void _end(double max) {
    if (_dx >= max * 0.8) {
      setState(() => _dx = max);
      widget.onAccepted();
    } else {
      setState(() => _dx = 0);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final max = box.maxWidth - _knob - 12;
      final t = max <= 0 ? 0.0 : (_dx / max).clamp(0.0, 1.0);
      return Semantics(
        button: true,
        label: widget.label,
        onTap: widget.busy ? null : widget.onAccepted,
        child: GestureDetector(
          onHorizontalDragUpdate: widget.busy
              ? null
              : (d) => setState(() => _dx = (_dx + d.delta.dx).clamp(0, max)),
          onHorizontalDragEnd: widget.busy ? null : (_) => _end(max),
          onLongPress: widget.busy ? null : widget.onAccepted,
          child: Container(
            height: _height,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(_height / 2),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: 1 - t,
                    child: Row(
                      children: [
                        const SizedBox(width: _knob + 22),
                        Expanded(
                          child: Text(
                            widget.label,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_double_arrow_right,
                          color: Color(0x66141218),
                        ),
                        const SizedBox(width: 18),
                      ],
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: _dx == 0
                      ? const Duration(milliseconds: 220)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  left: 6 + _dx,
                  child: Container(
                    width: _knob,
                    height: _knob,
                    decoration: const BoxDecoration(
                      color: AppColors.ink,
                      shape: BoxShape.circle,
                    ),
                    child: widget.busy
                        ? const Padding(
                            padding: EdgeInsets.all(15),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.accent,
                            ),
                          )
                        : Icon(
                            t > 0.8 ? Icons.check : Icons.arrow_forward,
                            color: AppColors.accent,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Grand bouton citron « Itinéraire » (ouvre Google Maps).
class NavigateButton extends StatelessWidget {
  const NavigateButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.accent,
    borderRadius: BorderRadius.circular(32),
    child: InkWell(
      borderRadius: BorderRadius.circular(32),
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.ink,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.navigation_rounded,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xB3141218),
                    ),
                  ),
                ],
              ),
            ),
            const Text(
              'Google Maps',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0x99141218),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.north_east, size: 16, color: Color(0x99141218)),
          ],
        ),
      ),
    ),
  );
}

/// Fin de tournée.
class TourDoneBanner extends StatelessWidget {
  const TourDoneBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('tour_done'),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
    decoration: BoxDecoration(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        const Icon(Icons.flag_rounded, color: AppColors.ink, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Tournée bouclée, ',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                TextSpan(text: 'bon retour.', style: AppFonts.accent(16)),
              ],
            ),
            style: const TextStyle(fontSize: 16, color: AppColors.ink),
          ),
        ),
      ],
    ),
  );
}

/// Motif du refus d'une mission (obligatoire) : raisons fréquentes en un
/// geste, ou texte libre.
class RefuseMissionDialog extends StatefulWidget {
  const RefuseMissionDialog({super.key});

  @override
  State<RefuseMissionDialog> createState() => _RefuseMissionDialogState();
}

class _RefuseMissionDialogState extends State<RefuseMissionDialog> {
  static const reasons = [
    'Véhicule en panne',
    'Pas disponible ce jour-là',
    'Trop de colis pour le véhicule',
  ];
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _text.text.trim();
    if (t.isEmpty) {
      setState(() => _error = 'Dis en deux mots pourquoi tu refuses.');
      return;
    }
    Navigator.of(context).pop(t);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Refuser la mission'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'La logistique la confiera à un autre chauffeur.',
            style: TextStyle(fontSize: 13.5, color: AppColors.ink2),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, r) in reasons.indexed)
                ChoiceChip(
                  key: Key('refuse_reason_$i'),
                  label: Text(r),
                  selected: _text.text == r,
                  onSelected: (_) => setState(() {
                    _text.text = r;
                    _error = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          LabeledField(
            label: 'Motif',
            controller: _text,
            fieldKey: const Key('refuse_reason'),
            hint: 'Ex. : congé, véhicule au garage…',
            maxLines: 2,
            onChanged: (_) => setState(() {}),
            error: _error == null
                ? null
                : Text(
                    _error!,
                    key: const Key('refuse_error'),
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12,
                    ),
                  ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        key: const Key('refuse_cancel'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Annuler'),
      ),
      FilledButton(
        key: const Key('refuse_confirm'),
        onPressed: _submit,
        child: const Text('Refuser'),
      ),
    ],
  );
}

/// Bandeau citron « Nouvelle mission à confirmer ».
class PendingMissionBanner extends StatelessWidget {
  const PendingMissionBanner({
    super.key,
    required this.count,
    required this.first,
    required this.onTap,
  });

  final int count;
  final Collection first;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                const Icon(Icons.notifications_active_outlined, color: AppColors.ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count > 1
                            ? '$count nouvelles missions à confirmer'
                            : 'Nouvelle mission à confirmer',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        '${formatLongDate(first.date)} · ${first.zone}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xB3141218)),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward, color: AppColors.ink),
              ],
            ),
          ),
        ),
      );
}
