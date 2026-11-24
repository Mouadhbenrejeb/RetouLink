import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../theme/app_theme.dart';

export 'action_bar.dart';
export 'app_bottom_nav.dart';
export 'app_button.dart';
export 'big_app_bar.dart';
export 'dashed_button.dart';
export 'filter_chips.dart';
export 'formatters.dart';
export 'labeled_field.dart';
export 'request_widgets.dart';
export 'stat_card.dart';
export 'status_badge.dart';

/// Bouton de déconnexion présent dans chaque espace (US03).
class LogoutButton extends ConsumerWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
        tooltip: 'Se déconnecter',
        icon: const Icon(Icons.logout),
        onPressed: () => ref.read(authRepositoryProvider).signOut(),
      );
}

/// Bouton icône d'une fonction prévue dans un prochain sprint.
class SoonIconButton extends StatelessWidget {
  const SoonIconButton(
      {super.key, required this.icon, required this.tooltip, required this.message});
  final IconData icon;
  final String tooltip;
  final String message;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        icon: Icon(icon),
        onPressed: () => showMessage(context, message),
      );
}

enum InfoBoxTone { info, neutral, danger }

/// Encadré d'information (remarque fournisseur, commentaire, note…).
class InfoBox extends StatelessWidget {
  const InfoBox(this.text,
      {super.key, this.tone = InfoBoxTone.info, this.icon, this.children});
  final String text;
  final InfoBoxTone tone;
  final IconData? icon;

  /// Lignes supplémentaires affichées sous [text].
  final List<Widget>? children;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, defaultIcon) = switch (tone) {
      InfoBoxTone.info =>
        (AppColors.infoContainer, AppColors.info, Icons.info_outline),
      InfoBoxTone.neutral =>
        (AppColors.surfaceVariant, AppColors.ink2, Icons.chat_bubble_outline),
      InfoBoxTone.danger =>
        (AppColors.dangerContainer, AppColors.danger, Icons.error_outline),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? defaultIcon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text,
                    style: TextStyle(fontSize: 13, height: 1.4, color: fg)),
                ...?children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste d'erreurs de formulaire dans un encadré rouge.
class ErrorList extends StatelessWidget {
  const ErrorList(this.errors, {super.key});
  final List<String> errors;

  @override
  Widget build(BuildContext context) => InfoBox(
        errors.first,
        tone: InfoBoxTone.danger,
        children: [
          for (final e in errors.skip(1))
            Text(e,
                style: const TextStyle(
                    fontSize: 13, height: 1.4, color: AppColors.danger)),
        ],
      );
}

/// État vide centré : icône dans un rond bleu clair, titre, texte.
class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key, required this.icon, required this.title, required this.message});
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                  color: AppColors.primaryContainer, shape: BoxShape.circle),
              child: Icon(icon, size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, height: 1.45, color: AppColors.ink2)),
          ],
        ),
      );
}

/// Contenu d'un AsyncValue avec états chargement / erreur.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({super.key, required this.value, required this.data});
  final AsyncValue<T> value;
  final Widget Function(T data) data;

  @override
  Widget build(BuildContext context) => value.when(
        data: data,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Erreur de chargement : $e', textAlign: TextAlign.center),
          ),
        ),
      );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
