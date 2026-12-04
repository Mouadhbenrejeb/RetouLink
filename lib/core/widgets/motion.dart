import 'package:flutter/material.dart';

/// Animations de l'interface. Toutes sont finies (aucune boucle infinie) :
/// elles se jouent une fois à l'apparition, puis le widget reste immobile.

/// Durée de base des apparitions.
const motionBase = Duration(milliseconds: 420);

/// Décalage entre deux éléments d'une liste (apparition en cascade).
const motionStagger = Duration(milliseconds: 55);

/// Apparition en fondu avec un léger glissement vers le haut. [index] décale
/// le départ pour obtenir une cascade dans les listes (plafonné à 8 éléments).
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 18,
    this.duration = motionBase,
  });

  final Widget child;
  final int index;
  final double offset;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final delay = motionStagger * index.clamp(0, 8);
    final total = duration + delay;
    final start = delay.inMilliseconds / total.inMilliseconds;
    final curve = Interval(start, 1, curve: Curves.easeOutCubic);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: curve,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * offset),
          child: child,
        ),
      ),
    );
  }
}

/// Apparition avec un effet de zoom (logo, icônes, illustrations).
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero});
  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 600);
    final total = duration + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: Curves.easeOutBack,
      ),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
      ),
    );
  }
}

/// Nombre qui défile de 0 jusqu'à [value] (compteurs, statistiques).
/// Le texte final est exactement `'$value'` (ou [format]).
class CountUpText extends StatelessWidget {
  const CountUpText(this.value, {super.key, required this.style, this.format});
  final num value;
  final TextStyle style;
  final String Function(num v)? format;

  @override
  Widget build(BuildContext context) {
    final fmt = format ?? (num v) => '${v.round()}';
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          Text(v == value ? fmt(value) : fmt(v), style: style),
    );
  }
}

/// Barre de progression qui se remplit à l'apparition.
class AnimatedBar extends StatelessWidget {
  const AnimatedBar({
    super.key,
    required this.value,
    required this.color,
    this.background,
    this.height = 8,
  });
  final double value;
  final Color color;
  final Color? background;
  final double height;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0, 1)),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: v,
        minHeight: height,
        color: color,
        backgroundColor: background ?? color.withValues(alpha: 0.12),
      ),
    ),
  );
}
