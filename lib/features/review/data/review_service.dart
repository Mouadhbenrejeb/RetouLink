import '../../auth/domain/app_user.dart';
import '../../returns/domain/return_request.dart';
import '../../returns/domain/returns_repository.dart';
import '../domain/review_decision.dart';

/// Examen d'une demande par le fournisseur : applique les règles métier
/// puis enregistre la décision dans le dépôt des demandes.
class ReviewService {
  ReviewService(this._returns);
  final ReturnsRepository _returns;

  Future<StatusChange> review(
    ReturnRequest request,
    ReviewDecision decision, {
    required AppUser reviewer,
    String? note,
  }) async {
    if (reviewer.role != UserRole.supplier) {
      throw const ReviewException('Seul le fournisseur peut examiner une demande.');
    }
    final change = decideReview(request, decision, by: reviewer.name, note: note);
    await _returns.applyReview(request.id, change);
    return change;
  }
}
