import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../domain/auth_repository.dart';

/// Mot de passe oublié (US04) : envoi d'un lien de réinitialisation.
///
/// Le message de confirmation est le même que le compte existe ou non.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});
  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail ?? '');
  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!isValidEmail(_email.text)) {
      setState(() => _error = "Saisissez une adresse e-mail valide.");
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = ref.watch(appModeProvider) == AppMode.demo;
    return Scaffold(
      appBar: const DetailAppBar(title: 'Mot de passe oublié'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          const Text(
            'Saisissez l\'adresse e-mail de votre compte : vous recevrez un lien '
            'pour choisir un nouveau mot de passe.',
            style: TextStyle(fontSize: 15, height: 1.45, color: AppColors.ink2),
          ),
          const SizedBox(height: 24),
          if (_sent) ...[
            const InfoBox(passwordResetConfirmation,
                key: Key('reset_confirmation'), icon: Icons.mark_email_read_outlined),
            if (isDemo) ...[
              const SizedBox(height: 12),
              const InfoBox(
                'Mode démo : aucun e-mail n\'est réellement envoyé.',
                tone: InfoBoxTone.neutral,
                icon: Icons.info_outline,
              ),
            ],
          ] else ...[
            if (_error != null) ...[
              InfoBox(_error!,
                  key: const Key('reset_error'),
                  tone: InfoBoxTone.danger,
                  icon: Icons.error_outline),
              const SizedBox(height: 16),
            ],
            LabeledField(
              label: 'Adresse e-mail',
              fieldKey: const Key('reset_email'),
              controller: _email,
              hint: 'nom@entreprise.tn',
              icon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _submit(),
            ),
          ],
        ],
      ),
      bottomNavigationBar: ActionBar(
        children: [
          if (_sent)
            AppButton(
              key: const Key('reset_back'),
              label: 'Retour à la connexion',
              onPressed: () => context.pop(),
            )
          else
            AppButton(
              key: const Key('reset_submit'),
              label: 'Envoyer le lien',
              icon: Icons.send_outlined,
              loading: _sending,
              onPressed: _submit,
            ),
        ],
      ),
    );
  }
}
