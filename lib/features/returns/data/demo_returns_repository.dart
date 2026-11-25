import '../../../core/demo/demo_database.dart';
import '../../auth/domain/app_user.dart';
import '../domain/return_draft.dart';
import '../domain/return_request.dart';
import '../domain/returns_repository.dart';

class DemoReturnsRepository implements ReturnsRepository {
  DemoReturnsRepository(this._db);
  final DemoDatabase _db;

  @override
  Stream<List<ReturnRequest>> watchStoreRequests(String storeId) =>
      _db.watch(() => sortNewestFirst(
          _db.requests.values.where((r) => r.storeId == storeId)));

  @override
  Stream<List<ReturnRequest>> watchAllRequests() =>
      _db.watch(() => sortForReview(_db.requests.values));

  @override
  Stream<ReturnRequest?> watchRequest(String id) =>
      _db.watch(() => _db.requests[id]);

  @override
  Future<ReturnRequest> createRequest(ReturnDraft draft, AppUser author) async {
    final errors = draft.validate();
    if (errors.isNotEmpty) throw ReturnValidationException(errors);
    final storeId = author.storeId;
    final store = storeId == null ? null : _db.stores[storeId];
    if (author.role != UserRole.store || store == null) {
      throw const ReturnValidationException(
          ['Seul un compte Magasin rattaché à un magasin peut créer une demande.']);
    }
    final now = DateTime.now();
    final number = ++_db.lastRefNumber;
    final request = ReturnRequest(
      id: _db.nextId('req'),
      ref: formatReturnRef(number),
      storeId: store.id,
      storeName: store.name,
      createdBy: author.id,
      createdAt: now,
      status: ReturnStatus.pending,
      items: draft.toItems(),
      parcels: draft.parcels,
      comment: _clean(draft.comment),
      history: [StatusChange(status: ReturnStatus.pending, by: author.name, at: now)],
    );
    _db.requests[request.id] = request;
    _db.notify();
    return request;
  }

  @override
  Future<void> applyReview(String requestId, StatusChange change) async {
    final current = _db.requests[requestId];
    if (current == null) throw StateError('Demande introuvable : $requestId');
    if (!current.status.canBeReviewed) {
      throw StateError('La demande ${current.ref} a déjà été examinée.');
    }
    _db.requests[requestId] = current.applying(change);
    _db.notify();
  }

  @override
  Future<void> resubmitRequest(
      String requestId, ReturnDraft draft, AppUser author) async {
    final current = _db.requests[requestId];
    if (current == null) throw StateError('Demande introuvable : $requestId');
    if (author.role != UserRole.store || author.storeId != current.storeId) {
      throw const ReturnValidationException(
          ['Seul le magasin auteur de la demande peut la corriger.']);
    }
    final change = decideResubmission(current, draft, by: author.name);
    _db.requests[requestId] = current.resubmitting(
      items: draft.toItems(),
      parcels: draft.parcels,
      comment: _clean(draft.comment),
      change: change,
    );
    _db.notify();
  }

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
