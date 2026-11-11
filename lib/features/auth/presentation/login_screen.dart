import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/demo_database.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/auth_repository.dart';

/// Écran de connexion (US01). La redirection vers l'espace du rôle (US02)
/// est faite par le routeur dès que l'utilisateur est connecté.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Saisissez votre e-mail et votre mot de passe.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: _email.text, password: _password.text);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo(String email) {
    _email.text = email;
    _password.text = demoPassword;
    setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(appModeProvider) == AppMode.demo;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(16)),
                        child: const Icon(Icons.inventory_2_outlined,
                            color: Colors.white, size: 30),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('RetouLink',
                        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 8),
                    const Text(
                      'Demandes de retour, validation et collectes réunies dans une seule application.',
                      style: TextStyle(fontSize: 16, height: 1.5, color: AppColors.muted),
                    ),
                    const SizedBox(height: 32),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const Key('login_email'),
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                  labelText: 'Adresse e-mail',
                                  hintText: 'nom@entreprise.tn'),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              key: const Key('login_password'),
                              controller: _password,
                              obscureText: true,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _submit(),
                              decoration:
                                  const InputDecoration(labelText: 'Mot de passe'),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(_error!,
                                  key: const Key('login_error'),
                                  style: const TextStyle(color: AppColors.danger)),
                            ],
                            const SizedBox(height: 20),
                            FilledButton(
                              key: const Key('login_submit'),
                              onPressed: _loading ? null : _submit,
                              child: _loading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5, color: Colors.white))
                                  : const Text('Se connecter'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "Votre espace (Magasin, Fournisseur, Chauffeur, Administrateur) s'ouvre selon votre rôle.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                    if (isDemo) ...[
                      const SizedBox(height: 20),
                      _DemoAccounts(onPick: _fillDemo),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.onPick});
  final void Function(String email) onPick;

  static const _accounts = [
    ('Magasin', 'magasin@retoulink.tn'),
    ('Fournisseur', 'fournisseur@retoulink.tn'),
    ('Chauffeur', 'chauffeur@retoulink.tn'),
    ('Admin', 'admin@retoulink.tn'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mode démo — données locales, sans Firebase',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: Color(0xFF78350F))),
            const SizedBox(height: 4),
            const Text('Mot de passe : $demoPassword — touchez un compte pour le remplir.',
                style: TextStyle(fontSize: 13, color: Color(0xFF78350F))),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (label, email) in _accounts)
                  ActionChip(
                    label: Text(label),
                    tooltip: email,
                    onPressed: () => onPick(email),
                  ),
              ],
            ),
          ],
        ),
      );
}
