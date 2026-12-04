import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:retoulink/features/planning/domain/road_route.dart';
import 'package:retoulink/app.dart';
import 'package:retoulink/core/demo/demo_database.dart';
import 'package:retoulink/core/providers.dart';
import 'package:retoulink/core/widgets/brand.dart';
import 'package:retoulink/features/planning/presentation/route_map.dart';

/// Lance l'application en mode démo sur un grand écran.
Future<DemoDatabase> pumpDemoApp(WidgetTester tester, {DemoDatabase? db}) async {
  tester.view.physicalSize = const Size(1290, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final database = db ?? DemoDatabase.seeded();
  await tester.pumpWidget(
    ProviderScope(overrides: testOverrides(database), child: const RetouLinkApp()),
  );
  await tester.pumpAndSettle();
  return database;
}

/// Dépôts de démo, sans tuiles de carte (pas de réseau dans les tests).
List<Override> testOverrides(DemoDatabase db) => [
      ...demoOverrides(db),
      mapTilesEnabledProvider.overrideWithValue(false),
      routingServiceProvider.overrideWithValue(const StraightLineRouting()),
      introEnabledProvider.overrideWithValue(false),
    ];

String? pageTitle(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('page_title'))).data;

Future<void> loginAs(WidgetTester tester, String email,
    {String password = demoPassword}) async {
  await tester.enterText(find.byKey(const Key('login_email')), email);
  await tester.enterText(find.byKey(const Key('login_password')), password);
  await tester.tap(find.byKey(const Key('login_submit')));
  await tester.pumpAndSettle();
}
