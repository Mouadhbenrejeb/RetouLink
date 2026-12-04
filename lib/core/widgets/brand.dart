import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';

/// Écran d'introduction animé au lancement (désactivé dans les tests).
final introEnabledProvider = Provider<bool>((ref) => true);

/// Vrai pendant l'intro : l'animation de l'écran de connexion attend sa fin.
final introPlaying = ValueNotifier<bool>(false);

/// Logo RetouLink : carré arrondi en dégradé indigo → cyan, flèche de retour.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 48, this.onDark = false});
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: AppGradients.accent,
      borderRadius: BorderRadius.circular(size * 0.3),
      border: onDark
          ? Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5)
          : null,
      boxShadow: [
        BoxShadow(
          color: AppColors.accent.withValues(alpha: onDark ? 0.45 : 0.30),
          blurRadius: size * 0.45,
          offset: Offset(0, size * 0.12),
        ),
      ],
    ),
    child: Icon(
      Icons.assignment_return_rounded,
      color: Colors.white,
      size: size * 0.56,
    ),
  );
}

/// Graphique animé : une camionnette part du magasin, suit la route en
/// pointillés et arrive au dépôt. Se joue une fois (2,6 s).
class RouteMotion extends StatelessWidget {
  const RouteMotion({super.key, this.height = 92});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, height);
        final metric = _path(size).computeMetrics().first;
        return ValueListenableBuilder<bool>(
          valueListenable: introPlaying,
          builder: (context, waiting, _) => waiting
              ? _frame(size, metric, 0)
              : TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 2600),
                  curve: const Interval(0.1, 1, curve: Curves.easeInOutCubic),
                  builder: (context, t, _) => _frame(size, metric, t),
                ),
        );
      },
    ),
  );

  /// La camionnette s'arrête juste avant le dépôt, qui s'allume à l'arrivée.
  static const _stopAt = 0.88;

  static Widget _frame(Size size, PathMetric metric, double t) {
    final tangent = metric.getTangentForOffset(metric.length * _stopAt * t)!;
    final arrived = t >= 1;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CustomPaint(size: size, painter: _RoutePainter(metric, _stopAt * t)),
        _pin(Offset(14, size.height - 22), Icons.storefront_rounded,
            Colors.white, AppColors.primary),
        _pin(
          Offset(size.width - 14, 22),
          Icons.warehouse_rounded,
          arrived ? AppColors.accent : Colors.white,
          arrived ? Colors.white : AppColors.primaryDark,
          glow: arrived,
        ),
        Positioned(
          left: tangent.position.dx - 17,
          top: tangent.position.dy - 17,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.6),
                  blurRadius: 14,
                ),
              ],
            ),
            child: const Icon(Icons.local_shipping_rounded,
                size: 19, color: AppColors.primary),
          ),
        ),
      ],
    );
  }

  static Path _path(Size s) => Path()
    ..moveTo(14, s.height - 22)
    ..cubicTo(
      s.width * 0.35,
      s.height + 8,
      s.width * 0.45,
      -14,
      s.width * 0.66,
      s.height * 0.45,
    )
    ..cubicTo(
      s.width * 0.8,
      s.height * 0.75,
      s.width * 0.9,
      30,
      s.width - 14,
      22,
    );

  static Widget _pin(Offset c, IconData icon, Color bg, Color fg,
          {bool glow = false}) =>
      Positioned(
        left: c.dx - 15,
        top: c.dy - 15,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
            boxShadow: glow
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.85),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          child: Icon(icon, size: 17, color: fg),
        ),
      );
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(this.metric, this.t);
  final PathMetric metric;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var d = 0.0; d < metric.length; d += 12) {
      canvas.drawPath(metric.extractPath(d, d + 6), dash);
    }
    final done = metric.extractPath(0, metric.length * t);
    canvas.drawPath(
      done,
      Paint()
        ..shader = AppGradients.accent.createShader(Offset.zero & size)
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.t != t;
}

/// Écran d'introduction : logo qui apparaît, nom, slogan, puis fondu vers
/// l'application (1,9 s au total, une seule fois au lancement).
class IntroOverlay extends ConsumerStatefulWidget {
  const IntroOverlay({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends ConsumerState<IntroOverlay>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (!ref.read(introEnabledProvider)) {
      _done = true;
      return;
    }
    introPlaying.value = true;
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1900))
      ..forward().whenComplete(() {
        introPlaying.value = false;
        if (mounted) setState(() => _done = true);
      });
  }

  @override
  void dispose() {
    introPlaying.value = false;
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_done || c == null) return widget.child;
    return Stack(
      children: [
        widget.child,
        AnimatedBuilder(
          animation: c,
          builder: (context, _) {
            final v = c.value;
            final fadeOut =
                1 - const Interval(0.78, 1, curve: Curves.easeIn).transform(v);
            final logo = const Interval(
              0,
              0.35,
              curve: Curves.easeOutBack,
            ).transform(v);
            final text = const Interval(
              0.25,
              0.55,
              curve: Curves.easeOutCubic,
            ).transform(v);
            final line = const Interval(
              0.4,
              0.75,
              curve: Curves.easeInOutCubic,
            ).transform(v);
            return IgnorePointer(
              child: Opacity(
                opacity: fadeOut,
                child: DecoratedBox(
                  decoration: const BoxDecoration(gradient: AppGradients.brand),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.scale(
                          scale: 0.4 + 0.6 * logo,
                          child: Opacity(
                            opacity: logo.clamp(0, 1),
                            child: const BrandLogo(size: 84, onDark: true),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Opacity(
                          opacity: text,
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - text)),
                            child: const Text(
                              'RetouLink',
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                color: Colors.white,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: 120 * line,
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: AppGradients.accent,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Opacity(
                          opacity: line,
                          child: const Text(
                            'Les retours fournisseurs, sans détour',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xCCFFFFFF),
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Fond décoratif des écrans de marque : dégradé et cercles lumineux.
class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({super.key, required this.child, this.radius = 32});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
    child: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.brand),
      child: Stack(
        children: [
          Positioned(
            right: -60,
            top: -60,
            child: _glow(220, AppColors.accent.withValues(alpha: 0.22)),
          ),
          Positioned(
            left: -50,
            bottom: -80,
            child: _glow(200, AppColors.violet.withValues(alpha: 0.35)),
          ),
          child,
        ],
      ),
    ),
  );

  static Widget _glow(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
    ),
  );
}
