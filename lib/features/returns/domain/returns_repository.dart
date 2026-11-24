import '../../auth/domain/app_user.dart';
import 'return_draft.dart';
import 'return_request.dart';

/// Accès aux demandes de retour (`returnRequests`), en temps réel.
abstract class ReturnsRepository {
  /// Demandes d'un magasin, la plus récente d'abord.
  Stream<List<ReturnRequest>> watchStoreRequests(String storeId);

  /// Toutes les demandes (fournisseur), en attente d'abord.
  Stream<List<ReturnRequest>> watchAllRequests();

  Stream<ReturnRequest?> watchRequest(String id);

  /// Crée une demande « En attente ». Lève [ReturnValidationException] si invalide.
  Future<ReturnRequest> createRequest(ReturnDraft draft, AppUser author);

  /// Enregistre une décision du fournisseur (statut, remarque, historique).
  /// Doit refuser si la demande n'est plus en attente.
  Future<void> applyReview(String requestId, StatusChange change);

  /// Enregistre la correction d'une demande « À corriger » et la renvoie
  /// « En attente » (US07). Lève [ReturnValidationException] sinon.
  Future<void> resubmitRequest(String requestId, ReturnDraft draft, AppUser author);
}
