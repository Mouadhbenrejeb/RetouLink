import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class RetouLinkApp extends ConsumerWidget {
  const RetouLinkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'RetouLink',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        routerConfig: ref.watch(routerProvider),
      );
}
