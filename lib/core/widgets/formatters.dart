import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../features/returns/domain/return_request.dart';

bool _frLoaded = false;

/// Noms de mois français (données embarquées, chargement synchrone).
DateFormat _fr(String pattern) {
  if (!_frLoaded) {
    initializeDateFormatting('fr');
    _frLoaded = true;
  }
  return DateFormat(pattern, 'fr');
}

/// « 10 nov. 2026 »
String formatShortDate(DateTime d) => _fr('d MMM y').format(d);

/// « 10 nov. 2026 · 14:05 »
String formatDateTime(DateTime d) => '${formatShortDate(d)} · ${_fr('HH:mm').format(d)}';

/// « Aujourd'hui », « Hier », « Il y a 3 j » ou date courte.
String formatRelativeDate(DateTime d, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final days = DateTime(today.year, today.month, today.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  if (days <= 0) return "Aujourd'hui";
  if (days == 1) return 'Hier';
  if (days < 7) return 'Il y a $days j';
  return formatShortDate(d);
}

String plural(int n, String singular, [String? pluralForm]) =>
    '$n ${n > 1 ? (pluralForm ?? '${singular}s') : singular}';

/// « 4 produits · 18 unités · 3 colis »
String requestSummary(ReturnRequest r) =>
    '${plural(r.items.length, 'produit')} · ${plural(r.totalUnits, 'unité')} · '
    '${r.parcels} colis';

/// « 33.8815, 10.0982 »
String formatCoordinates(double lat, double lng) =>
    '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';

/// « jeudi 27 novembre »
String formatLongDate(DateTime d) => _fr('EEEE d MMMM').format(d);

/// « 42,3 km »
String formatDistance(double km) =>
    '${km.toStringAsFixed(km < 100 ? 1 : 0).replaceAll('.', ',')} km';

/// « 1 h 35 » ou « 45 min »
String formatDuration(int minutes) => minutes < 60
    ? '$minutes min'
    : '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
