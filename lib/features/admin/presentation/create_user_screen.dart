import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/domain/app_user.dart';
import '../domain/user_admin.dart';

/// Création d'un compte avec un rôle (US19).
class CreateUserScreen extends ConsumerStatefulWidget {
  const CreateUserScreen({super.key});

  @override
  ConsumerState<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends ConsumerState<CreateUserScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.store;
  String? _storeId;
  List<String> _errors = const [];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final input = NewUserInput(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      role: _role,
      storeId: _role == UserRole.store ? _storeId : null,
    );
    final errors = input.validate();
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    setState(() => _saving = true);
    try {
      final user = await ref.read(userAdminRepositoryProvider).createUser(input);
      if (!mounted) return;
      showMessage(context, 'Compte créé : ${user.name} (${user.role.label}).');
      context.pop();
    } on UserAdminException catch (e) {
      setState(() => _errors = [e.message]);
    } catch (e) {
      setState(() => _errors = ['Création impossible : $e']);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stores = ref.watch(storesProvider).value ?? const <Store>[];
    return Scaffold(
      appBar: const DetailAppBar(overline: 'Administration', title: 'Nouveau compte'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          LabeledField(
            label: 'Nom complet',
            fieldKey: const Key('user_name'),
            controller: _name,
            hint: 'Ex. Magasin Gabès Centre',
            icon: Icons.person_outline,
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Adresse e-mail',
            fieldKey: const Key('user_email'),
            controller: _email,
            hint: 'nom@entreprise.tn',
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Mot de passe provisoire',
            fieldKey: const Key('user_password'),
            controller: _password,
            hint: 'Au moins 6 caractères',
            icon: Icons.lock_outline,
            password: true,
          ),
          const SizedBox(height: 16),
          Labeled(
            label: 'Rôle',
            child: ChoiceChips<UserRole>(
              key: const Key('user_role'),
              options: [
                for (final r in UserRole.values)
                  ChipOption(r, r.label, key: Key('user_role_${r.name}')),
              ],
              selected: _role,
              onSelected: (r) => setState(() => _role = r),
            ),
          ),
          if (_role == UserRole.store) ...[
            const SizedBox(height: 16),
            Labeled(
              label: 'Magasin rattaché',
              child: DropdownButtonFormField<String>(
                key: const Key('user_store'),
                initialValue: _storeId,
                isExpanded: true,
                hint: const Text('Choisir un magasin',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, color: AppColors.ink3)),
                borderRadius: BorderRadius.circular(12),
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.storefront_outlined, size: 20)),
                items: [
                  for (final s in stores)
                    DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name, style: const TextStyle(fontSize: 15))),
                ],
                onChanged: (id) => setState(() => _storeId = id),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const InfoBox(
            "L'utilisateur pourra changer son mot de passe à la première connexion.",
            tone: InfoBoxTone.neutral,
            icon: Icons.info_outline,
          ),
          if (_errors.isNotEmpty) ...[
            const SizedBox(height: 16),
            ErrorList(_errors),
          ],
        ],
      ),
      bottomNavigationBar: ActionBar(
        children: [
          AppButton(
            key: const Key('create_user'),
            label: 'Créer le compte',
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
