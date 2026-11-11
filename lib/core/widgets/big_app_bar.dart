import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

const _overlineStyle =
    TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.ink3);

/// Barre d'en-tête des écrans d'accueil : surtitre + grand titre.
class BigAppBar extends StatelessWidget implements PreferredSizeWidget {
  const BigAppBar(
      {super.key, required this.overline, required this.title, this.actions});
  final String overline;
  final String title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(80);

  @override
  Widget build(BuildContext context) => AppBar(
        toolbarHeight: 80,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(overline,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: _overlineStyle),
            const SizedBox(height: 2),
            Text(title,
                key: const Key('page_title'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.ink)),
          ],
        ),
        actions: [...?actions, const SizedBox(width: 8)],
      );
}

/// Barre d'en-tête des écrans de détail : retour, surtitre, titre,
/// élément à droite (badge de statut…).
class DetailAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DetailAppBar(
      {super.key, required this.title, this.overline, this.trailing});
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
              Text(overline!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _overlineStyle),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.ink)),
          ],
        ),
        actions: [
          if (trailing != null) Center(child: trailing),
          const SizedBox(width: 16),
        ],
      );
}
