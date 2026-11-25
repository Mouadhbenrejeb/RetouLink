import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/demo_database.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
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
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _form(isDemo),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(bool isDemo) => AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Logo(),
            const SizedBox(height: 40),
            const Text('Connexion',
                style: TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.ink)),
            const SizedBox(height: 8),
            const Text(
              'Accédez à votre espace avec les identifiants fournis par votre administrateur.',
              style: TextStyle(fontSize: 15, height: 1.45, color: AppColors.ink2),
            ),
            const SizedBox(height: 28),
            if (_error != null) ...[
              Container(
                key: const Key('login_error'),
                child: InfoBox(_error!,
                    tone: InfoBoxTone.danger, icon: Icons.error_outline),
              ),
              const SizedBox(height: 16),
            ],
            LabeledField(
              label: 'Adresse e-mail',
              fieldKey: const Key('login_email'),
              controller: _email,
              hint: 'nom@entreprise.tn',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: 'Mot de passe',
              fieldKey: const Key('login_password'),
              controller: _password,
              icon: Icons.lock_outline,
              password: true,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const Key('forgot_password'),
                onPressed: () =>
                    context.push('/login/mot-de-passe', extra: _email.text.trim()),
                child: const Text('Mot de passe oublié ?'),
              ),
            ),
            if (isDemo) ...[
              const SizedBox(height: 8),
              _DemoAccounts(onPick: _fillDemo),
            ],
            const Spacer(),
            const SizedBox(height: 24),
            AppButton(
              key: const Key('login_submit'),
              label: 'Se connecter',
              loading: _loading,
              onPressed: _submit,
            ),
            const SizedBox(height: 16),
            const Text(
              "Pas de compte ? Contactez l'administrateur de votre entreprise.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.ink3),
            ),
          ],
        ),
      );
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.inventory_2_outlined,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          const Text('RetouLink',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ],
      );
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
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mode démo — données locales, sans Firebase',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('Mot de passe : $demoPassword — touchez un compte pour le remplir.',
                style: TextStyle(fontSize: 12, color: AppColors.ink2)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (label, email) in _accounts)
                  ActionChip(
                    label: Text(label),
                    tooltip: email,
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.outline),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    labelStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink),
                    onPressed: () => onPick(email),
                  ),
              ],
            ),
          ],
        ),
      );
}
