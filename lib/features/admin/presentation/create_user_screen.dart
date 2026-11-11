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
      appBar: AppBar(title: const Text('Nouveau compte')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          TextField(
            key: const Key('user_name'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Nom complet ou nom du magasin'),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('user_email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Adresse e-mail'),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('user_password'),
            controller: _password,
            decoration: const InputDecoration(
              labelText: 'Mot de passe provisoire',
              helperText: 'Au moins 6 caractères ; à communiquer à la personne.',
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<UserRole>(
            key: const Key('user_role'),
            initialValue: _role,
            decoration: const InputDecoration(labelText: 'Rôle'),
            items: [
              for (final r in UserRole.values)
                DropdownMenuItem(value: r, child: Text(r.label)),
            ],
            onChanged: (r) => setState(() => _role = r ?? _role),
          ),
          if (_role == UserRole.store) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const Key('user_store'),
              initialValue: _storeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Magasin rattaché'),
              items: [
                for (final s in stores)
                  DropdownMenuItem(value: s.id, child: Text(s.name)),
              ],
              onChanged: (id) => setState(() => _storeId = id),
            ),
          ],
          if (_errors.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final e in _errors)
              Text('• $e', style: const TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('create_user'),
            onPressed: _saving ? null : _submit,
            child: const Text('Créer le compte'),
          ),
        ],
      ),
    );
  }
}
