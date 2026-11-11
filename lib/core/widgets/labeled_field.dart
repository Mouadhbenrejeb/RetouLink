import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Libellé placé au-dessus d'un champ (13, medium, ink2).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.ink2)),
      );
}

/// Libellé + contenu (menu déroulant, sélecteur…).
class Labeled extends StatelessWidget {
  const Labeled(
      {super.key, required this.label, required this.child, this.stretch = true});
  final String label;
  final Widget child;

  /// `false` quand la largeur n'est pas bornée (dans une Row).
  final bool stretch;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment:
            stretch ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [FieldLabel(label), child],
      );
}

/// Champ texte avec libellé au-dessus, icône facultative et
/// bascule afficher/masquer pour les mots de passe.
class LabeledField extends StatefulWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.fieldKey,
    this.hint,
    this.icon,
    this.password = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final String? hint;
  final IconData? icon;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Message d'erreur affiché sous le champ (bordure rouge).
  final Widget? error;

  @override
  State<LabeledField> createState() => _LabeledFieldState();
}

class _LabeledFieldState extends State<LabeledField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return Labeled(
      label: w.label,
      child: TextField(
        key: w.fieldKey,
        controller: w.controller,
        keyboardType: w.keyboardType,
        textInputAction: w.textInputAction,
        autofillHints: w.autofillHints,
        obscureText: w.password && _obscured,
        maxLines: w.password ? 1 : w.maxLines,
        onChanged: w.onChanged,
        onSubmitted: w.onSubmitted,
        style: const TextStyle(fontSize: 15, color: AppColors.ink),
        decoration: InputDecoration(
          hintText: w.hint,
          error: w.error,
          prefixIcon: w.icon == null ? null : Icon(w.icon, size: 20),
          suffixIcon: w.password
              ? IconButton(
                  tooltip: _obscured
                      ? 'Afficher le mot de passe'
                      : 'Masquer le mot de passe',
                  icon: Icon(
                      _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20),
                  onPressed: () => setState(() => _obscured = !_obscured),
                )
              : null,
        ),
      ),
    );
  }
}
