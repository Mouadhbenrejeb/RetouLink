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
      backgroundColor: AppColors.night,
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: (box.maxHeight * 0.46).clamp(330.0, 430.0),
                    child: const _Hero(),
                  ),
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(32),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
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
          ),
        ),
      ),
    );
  }

  Widget _form(bool isDemo) => AutofillGroup(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          index: 1,
          child: Text.rich(
            TextSpan(
              text: 'Content de te ',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
                color: AppColors.ink,
              ),
              children: [TextSpan(text: 'revoir.', style: AppFonts.accent(28))],
            ),
          ),
        ),
        const SizedBox(height: 6),
        const FadeSlideIn(
          index: 2,
          child: Text(
            'Connecte-toi avec les identifiants donnés par ton administrateur.',
            style: TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: AppColors.ink3,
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
            icon: Icons.arrow_forward_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Pas de compte ? Demande à ton responsable.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: AppColors.ink3),
        ),
      ],
    ),
  );
}

/// En-tête : vraie photo qui s'approche doucement, voile sombre, nom de
/// l'application, camionnette qui suit sa route et grand titre qui monte
/// ligne par ligne. Toutes les animations se jouent une seule fois.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 1.18, end: 1),
        duration: const Duration(milliseconds: 4200),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: Image.asset(
          'assets/images/welcome.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.3),
          errorBuilder: (_, _, _) => const SizedBox(),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x99141218), Color(0x1A141218), Color(0xF2141218)],
            stops: [0, 0.35, 1],
          ),
        ),
      ),
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PopIn(child: BrandWordmark(size: 32)),
              // Petits écrans ou grand texte : le bloc titre se réduit au
              // lieu de déborder.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => Align(
                    alignment: Alignment.bottomLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomLeft,
                      child: SizedBox(
                        width: box.maxWidth,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const RouteMotion(height: 64),
                            const SizedBox(height: 10),
                            const FadeSlideIn(
                              index: 2,
                              offset: 30,
                              duration: Duration(milliseconds: 700),
                              child: Text(
                                'Tes retours,',
                                style: TextStyle(
                                  fontSize: 40,
                                  height: 1.02,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.4,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            FadeSlideIn(
                              index: 5,
                              offset: 30,
                              duration: const Duration(milliseconds: 700),
                              child: Text(
                                'on s’en occupe.',
                                style: AppFonts.accent(
                                  40,
                                  color: AppColors.lime,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            const FadeSlideIn(
                              index: 7,
                              child: Text(
                                'Tu déclares, le fournisseur valide, le camion passe.',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.4,
                                  color: Color(0xD9FFFFFF),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
      borderRadius: BorderRadius.circular(22),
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
                side: BorderSide.none,
                shape: const StadiumBorder(),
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
