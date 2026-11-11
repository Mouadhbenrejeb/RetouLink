import '../../returns/domain/return_request.dart';

/// Décisions possibles du fournisseur sur une demande (US10).
enum ReviewDecision {
  approve('Valider', ReturnStatus.approved, noteRequired: false),
  requestCorrection('Demander correction', ReturnStatus.correction,
      noteRequired: true),
  reject('Refuser', ReturnStatus.rejected, noteRequired: true);

  const ReviewDecision(this.label, this.targetStatus,
      {required this.noteRequired});

  final String label;
  final ReturnStatus targetStatus;

  /// Une remarque est obligatoire pour un refus ou une correction.
  final bool noteRequired;
}

class ReviewException implements Exception {
  const ReviewException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Applique les règles métier et renvoie l'entrée d'historique à enregistrer.
StatusChange decideReview(
  ReturnRequest request,
  ReviewDecision decision, {
  required String by,
  String? note,
  DateTime? at,
}) {
  if (!request.status.canBeReviewed) {
    throw ReviewException(
        'Cette demande est « ${request.status.label} » : elle ne peut plus être examinée.');
  }
  final trimmed = note?.trim() ?? '';
  if (decision.noteRequired && trimmed.isEmpty) {
    throw const ReviewException(
        'Une remarque est obligatoire pour refuser ou demander une correction.');
  }
  return StatusChange(
    status: decision.targetStatus,
    by: by,
    at: at ?? DateTime.now(),
    note: trimmed.isEmpty ? null : trimmed,
  );
}
