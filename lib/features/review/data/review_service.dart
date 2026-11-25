import 'package:flutter/foundation.dart';

import '../../auth/domain/app_user.dart';
import '../../notifications/domain/app_notification.dart';
import '../../returns/domain/return_request.dart';
import '../../returns/domain/returns_repository.dart';
import '../domain/review_decision.dart';

/// Examen d'une demande par le fournisseur : applique les règles métier,
/// enregistre la décision dans le dépôt des demandes puis notifie le
/// magasin (US18).
class ReviewService {
  ReviewService(this._returns, {NotificationsRepository? notifications})
      : _notifications = notifications;
  final ReturnsRepository _returns;
  final NotificationsRepository? _notifications;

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
    try {
      await _notifications?.send(notificationsForReview(request, change, reviewer));
    } catch (e) {
      // La décision est enregistrée : une notification manquée ne l'annule pas.
      debugPrint('Notification non envoyée : $e');
    }
    return change;
  }
}
