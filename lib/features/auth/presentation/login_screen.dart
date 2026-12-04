import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/demo/demo_database.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand.dart';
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
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Hero(),
                Expanded(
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
        ],
      ),
    );
  }

  Widget _form(bool isDemo) => AutofillGroup(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FadeSlideIn(
          index: 1,
          child: Text(
            'Connexion',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 6),
        const FadeSlideIn(
          index: 2,
          child: Text(
            'Accédez à votre espace avec les identifiants fournis par votre administrateur.',
            style: TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: AppColors.ink2,
            ),
          ),
        ),
        const SizedBox(height: 22),
        if (_error != null) ...[
          Container(
            key: const Key('login_error'),
            child: InfoBox(
              _error!,
              tone: InfoBoxTone.danger,
              icon: Icons.error_outline,
            ),
          ),
          const SizedBox(height: 16),
        ],
        FadeSlideIn(
          index: 3,
          child: LabeledField(
            label: 'Adresse e-mail',
            fieldKey: const Key('login_email'),
            controller: _email,
            hint: 'nom@entreprise.tn',
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 4,
          child: LabeledField(
            label: 'Mot de passe',
            fieldKey: const Key('login_password'),
            controller: _password,
            icon: Icons.lock_outline,
            password: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submit(),
          ),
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
          const SizedBox(height: 4),
          FadeSlideIn(index: 5, child: _DemoAccounts(onPick: _fillDemo)),
        ],
        const Spacer(),
        const SizedBox(height: 20),
        FadeSlideIn(
          index: 6,
          child: AppButton(
            key: const Key('login_submit'),
            label: 'Se connecter',
            loading: _loading,
            onPressed: _submit,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          "Pas de compte ? Contactez l'administrateur de votre entreprise.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: AppColors.ink3),
        ),
      ],
    ),
  );
}

/// En-tête de marque : logo, slogan et camionnette animée sur sa route.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => BrandBackdrop(
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PopIn(child: BrandLogo(size: 42, onDark: true)),
                    SizedBox(width: 12),
                    Text(
                      'RetouLink',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 18),
                FadeSlideIn(
                  child: Text(
                    'Les retours fournisseurs,\nsans détour.',
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(height: 6),
                FadeSlideIn(
                  index: 1,
                  child: Text(
                    'Demande · Validation · Planification IA · Collecte',
                    style: TextStyle(fontSize: 12.5, color: Color(0xBFFFFFFF)),
                  ),
                ),
                SizedBox(height: 12),
                RouteMotion(height: 78),
              ],
            ),
          ),
        ),
      ),
    ),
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
      color: AppColors.primaryContainer,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFDCE0FF)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mode démo — données locales, sans Firebase',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Mot de passe : $demoPassword — touchez un compte pour le remplir.',
          style: TextStyle(fontSize: 12, color: AppColors.ink2),
        ),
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
                side: const BorderSide(color: Color(0xFFD5DAF5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
                onPressed: () => onPick(email),
              ),
          ],
        ),
      ],
    ),
  );
}
