import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/features/returns/domain/return_request.dart';
import 'package:retoulink/features/review/domain/request_filter.dart';

ReturnRequest _request(String id, String storeId, ReturnStatus status) => ReturnRequest(
      id: id,
      ref: 'RET-$id',
      storeId: storeId,
      storeName: storeId == 'a' ? 'Magasin A' : 'Magasin B',
      createdBy: 'u1',
      createdAt: DateTime(2026, 11, 10),
      status: status,
      items: const [
        ReturnItem(productName: 'Lait', quantity: 2, reason: ReturnReason.damaged),
      ],
      parcels: 1,
    );

void main() {
  group('Filtres du fournisseur (US11)', () {
    final requests = [
      _request('1', 'a', ReturnStatus.pending),
      _request('2', 'b', ReturnStatus.pending),
      _request('3', 'a', ReturnStatus.approved),
      _request('4', 'b', ReturnStatus.rejected),
      _request('5', 'a', ReturnStatus.collected),
    ];

    test('par défaut : demandes en attente de tous les magasins', () {
      const f = RequestFilter();
      expect(f.apply(requests).map((r) => r.id), ['1', '2']);
    });

    test('statut et magasin sont combinables', () {
      const f = RequestFilter(status: StatusFilter.toReview, storeId: 'a');
      expect(f.apply(requests).map((r) => r.id), ['1']);
      expect(f.withStatus(StatusFilter.all).apply(requests).map((r) => r.id),
          ['1', '3', '5']);
      expect(f.withStore(null).withStatus(StatusFilter.rejected).apply(requests).single.id,
          '4');
      expect(f.withStatus(StatusFilter.rejected).apply(requests), isEmpty);
    });

    test('compteur par statut pour le magasin choisi', () {
      const f = RequestFilter(storeId: 'b');
      expect(f.countFor(StatusFilter.toReview, requests), 1);
      expect(f.countFor(StatusFilter.all, requests), 2);
      expect(const RequestFilter().countFor(StatusFilter.toReview, requests), 2);
    });

    test('magasins proposés : sans doublon, triés par nom', () {
      expect(storeOptions(requests), [
        (id: 'a', name: 'Magasin A'),
        (id: 'b', name: 'Magasin B'),
      ]);
    });

    test('nombre de résultats affiché', () {
      expect(resultCountLabel(0), 'Aucune demande');
      expect(resultCountLabel(1), '1 demande');
      expect(resultCountLabel(5), '5 demandes');
    });
  });
}
