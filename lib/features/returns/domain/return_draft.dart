import 'return_request.dart';

/// Ligne en cours de saisie dans le formulaire (quantité ou motif encore vides).
class ReturnItemDraft {
  const ReturnItemDraft({
    this.productName = '',
    this.productRef = '',
    this.quantity = 1,
    this.reason,
  });

  final String productName;
  final String productRef;
  final int quantity;
  final ReturnReason? reason;
}

/// Demande en cours de création par un magasin (US05).
class ReturnDraft {
  const ReturnDraft({required this.items, required this.parcels, this.comment});

  final List<ReturnItemDraft> items;
  final int parcels;
  final String? comment;

  /// Règles métier : renvoie la liste des erreurs (vide si la demande est valide).
  List<String> validate() {
    final errors = <String>[];
    if (items.isEmpty) {
      errors.add('Ajoutez au moins un produit.');
    }
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final n = i + 1;
      if (item.productName.trim().isEmpty) {
        errors.add('Produit $n : le nom est obligatoire.');
      }
      if (item.quantity <= 0) {
        errors.add('Produit $n : la quantité doit être supérieure à 0.');
      }
      if (item.reason == null) {
        errors.add('Produit $n : choisissez un motif.');
      }
    }
    if (parcels <= 0) {
      errors.add('Indiquez le nombre de colis estimé (au moins 1).');
    }
    return errors;
  }

  bool get isValid => validate().isEmpty;

  /// Lignes validées. À appeler seulement si [isValid].
  List<ReturnItem> toItems() => [
        for (final i in items)
          ReturnItem(
            productName: i.productName.trim(),
            productRef: i.productRef.trim(),
            quantity: i.quantity,
            reason: i.reason!,
          ),
      ];
}

/// Brouillon prérempli avec le contenu d'une demande existante (US07).
ReturnDraft draftFrom(ReturnRequest r) => ReturnDraft(
      items: [
        for (final i in r.items)
          ReturnItemDraft(
            productName: i.productName,
            productRef: i.productRef,
            quantity: i.quantity,
            reason: i.reason,
          ),
      ],
      parcels: r.parcels,
      comment: r.comment,
    );

/// Règles du renvoi d'une demande corrigée (US07) : seule une demande
/// « À corriger » est modifiable, le contenu doit être valide, et la demande
/// repasse « En attente ». Renvoie l'entrée d'historique à enregistrer.
StatusChange decideResubmission(
  ReturnRequest request,
  ReturnDraft draft, {
  required String by,
  DateTime? at,
}) {
  if (!request.status.canBeEdited) {
    throw ReturnValidationException([
      'Cette demande est « ${request.status.label} » : seules les demandes '
          '« À corriger » sont modifiables.'
    ]);
  }
  final errors = draft.validate();
  if (errors.isNotEmpty) throw ReturnValidationException(errors);
  return StatusChange(
    status: ReturnStatus.pending,
    by: by,
    at: at ?? DateTime.now(),
    note: 'Demande corrigée et renvoyée.',
  );
}

class ReturnValidationException implements Exception {
  const ReturnValidationException(this.errors);
  final List<String> errors;

  @override
  String toString() => errors.join('\n');
}
