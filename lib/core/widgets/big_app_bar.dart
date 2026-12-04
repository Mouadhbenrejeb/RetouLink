import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'motion.dart';

const _overlineStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: AppColors.ink3,
);

/// En-tête des écrans d'accueil : dégradé de la marque, coins arrondis,
/// formes décoratives, surtitre + grand titre qui apparaissent en fondu.
class BigAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BigAppBar({
    super.key,
    required this.overline,
    required this.title,
    this.actions,
  });
  final String overline;
  final String title;
  final List<Widget>? actions;

  static const _radius = BorderRadius.vertical(bottom: Radius.circular(28));

  @override
  Size get preferredSize => const Size.fromHeight(96);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 96,
    automaticallyImplyLeading: false,
    titleSpacing: 20,
    backgroundColor: Colors.transparent,
    foregroundColor: Colors.white,
    iconTheme: const IconThemeData(color: Colors.white),
    actionsIconTheme: const IconThemeData(color: Colors.white),
    systemOverlayStyle: SystemUiOverlayStyle.light,
    shape: const RoundedRectangleBorder(borderRadius: _radius),
    flexibleSpace: const _HeaderBackground(),
    title: FadeSlideIn(
      offset: 10,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            overline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: Color(0xCCFFFFFF),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            key: const Key('page_title'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ),
    actions: [...?actions, const SizedBox(width: 8)],
  );
}

/// Fond de l'en-tête : dégradé et cercles translucides.
class _HeaderBackground extends StatelessWidget {
  const _HeaderBackground();

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BigAppBar._radius,
    child: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.brand),
      child: Stack(
        children: [
          Positioned(right: -40, top: -50, child: _blob(170, 0.10)),
          Positioned(right: 70, bottom: -70, child: _blob(120, 0.07)),
          Positioned(left: -30, bottom: -40, child: _blob(90, 0.06)),
        ],
      ),
    ),
  );

  static Widget _blob(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );
}

/// Barre d'en-tête des écrans de détail : retour, surtitre, titre,
/// élément à droite (badge de statut…).
class DetailAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DetailAppBar({
    super.key,
    required this.title,
    this.overline,
    this.trailing,
  });
  final String title;
  final String? overline;
  final Widget? trailing;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: 64,
    titleSpacing: 0,
    leading: IconButton(
      tooltip: 'Retour',
      icon: const Icon(Icons.arrow_back),
      onPressed: () => Navigator.of(context).maybePop(),
    ),
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (overline != null)
          Text(
            overline!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _overlineStyle,
          ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
    actions: [
      if (trailing != null) Center(child: trailing),
      const SizedBox(width: 16),
    ],
  );
}
