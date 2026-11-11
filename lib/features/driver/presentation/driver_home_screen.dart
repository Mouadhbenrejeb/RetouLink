import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';

/// Espace Chauffeur — les collectes arrivent au Sprint 3 (US16, US17).
class DriverHomeScreen extends ConsumerWidget {
  const DriverHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ma tournée'),
        actions: const [LogoutButton(), SizedBox(width: 8)],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_shipping_outlined,
                  size: 56, color: AppColors.accent),
              const SizedBox(height: 16),
              Text('Bonjour ${user?.name ?? ''}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('Vos collectes apparaîtront ici (Sprint 3).',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
