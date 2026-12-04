import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'motion.dart';

const _overlineStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: AppColors.ink3,
);

/// En-tête des écrans principaux : surtitre, grand titre et, en option,
/// un mot en italique ([accent]). Avec [photo] (image du dossier
/// assets/images), l'en-tête devient une photo voilée aux coins arrondis.
class BigAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BigAppBar({
    super.key,
    required this.overline,
    required this.title,
    this.accent,
    this.photo,
    this.actions,
  });
  final String overline;
  final String title;
  final String? accent;
  final String? photo;
  final List<Widget>? actions;

  static const _radius = BorderRadius.vertical(bottom: Radius.circular(32));

  double get _height => photo == null ? (accent == null ? 92 : 118) : (accent == null ? 150 : 176);

  @override
  Size get preferredSize => Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final onPhoto = photo != null;
    final fg = onPhoto ? Colors.white : AppColors.ink;
    return AppBar(
      toolbarHeight: _height,
      automaticallyImplyLeading: false,
      titleSpacing: 22,
      backgroundColor: onPhoto ? AppColors.night : AppColors.background,
      foregroundColor: fg,
      iconTheme: IconThemeData(color: fg),
      actionsIconTheme: IconThemeData(color: fg),
      systemOverlayStyle: onPhoto ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      shape: onPhoto ? const RoundedRectangleBorder(borderRadius: _radius) : null,
      flexibleSpace: onPhoto ? _PhotoBackground(photo!) : null,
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
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: onPhoto ? const Color(0xCCFFFFFF) : AppColors.ink3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              key: const Key('page_title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 30,
                height: 1.05,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
                color: fg,
              ),
            ),
            if (accent != null)
              Text(
                accent!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.accent(30, color: onPhoto ? AppColors.lime : AppColors.ink2),
              ),
          ],
        ),
      ),
      actions: [...?actions, const SizedBox(width: 10)],
    );
  }
}

/// Photo d'en-tête avec voile sombre (texte blanc lisible).
class _PhotoBackground extends StatelessWidget {
  const _PhotoBackground(this.asset);
  final String asset;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BigAppBar._radius,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(asset, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox()),
        const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.photoScrim)),
      ],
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
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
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
