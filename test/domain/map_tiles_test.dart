import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/features/planning/presentation/route_map.dart';

void main() {
  test('sans clé CARTO : tuiles OpenStreetMap, sans sous-domaine', () {
    final s = mapTileSource(cartoKey: '');
    expect(s.url, osmUrl);
    expect(s.subdomains, isEmpty);
    expect(s.attribution, '© OpenStreetMap contributors');
  });

  test('avec une clé CARTO : fond Voyager et mention CARTO', () {
    final s = mapTileSource(cartoKey: 'abc');
    expect(s.url, startsWith('https://{s}.basemaps.cartocdn.com/rastertiles/voyager/'));
    expect(s.url, endsWith('?api_key=abc'));
    expect(s.subdomains, ['a', 'b', 'c', 'd']);
    expect(s.attribution, contains('CARTO'));
  });
}
