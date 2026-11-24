import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/domain/app_user.dart';
import '../domain/user_admin.dart';

/// Modification du rôle ou désactivation d'un compte (US20).
class EditUserScreen extends ConsumerWidget {
  const EditUserScreen({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(usersProvider);
    final user = users.value?.where((u) => u.id == userId).firstOrNull;
    return Scaffold(
      appBar: DetailAppBar(
        overline: 'Administration',
        title: user?.name ?? 'Compte',
        trailing: user == null ? null : RoleBadge(user.role),
      ),
      body: AsyncBody(
        value: users,
        data: (_) => user == null
            ? const Center(child: Text('Compte introuvable.'))
            : _EditUserForm(user, key: ValueKey(user.id)),
      ),
    );
  }
}

class _EditUserForm extends ConsumerStatefulWidget {
  const _EditUserForm(this.user, {super.key});
  final AppUser user;

  @override
  ConsumerState<_EditUserForm> createState() => _EditUserFormState();
}

class _EditUserFormState extends ConsumerState<_EditUserForm> {
  late UserRole _role = widget.user.role;
  late String? _storeId = widget.user.storeId;
  late bool _active = widget.user.active;
  List<String> _errors = const [];
  bool _saving = false;

  Future<void> _save(AppUser admin) async {
    final update = UserUpdate(
      role: _role,
      storeId: _role == UserRole.store ? _storeId : null,
      active: _active,
    );
    final errors = update.validate(target: widget.user, admin: admin);
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(userAdminRepositoryProvider)
          .updateUser(widget.user.id, update, by: admin);
      if (!mounted) return;
      showMessage(
          context,
          updated.active
              ? 'Compte mis à jour : ${updated.name} (${updated.role.label}).'
              : 'Compte désactivé : ${updated.name}.');
      context.pop();
    } on UserAdminException catch (e) {
      setState(() => _errors = [e.message]);
    } catch (e) {
      setState(() => _errors = ['Enregistrement impossible : $e']);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(currentUserProvider).value;
    final isSelf = admin?.id == widget.user.id;
    final stores = ref.watch(storesProvider).value ?? const <Store>[];
    final u = widget.user;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              InfoTile(icon: Icons.mail_outline, label: 'Adresse e-mail', value: u.email),
              const SizedBox(height: 16),
              if (isSelf) ...[
                const InfoBox(
                  'Vous ne pouvez pas désactiver votre propre compte ni modifier '
                  'votre rôle.',
                  key: Key('self_warning'),
                  icon: Icons.lock_outline,
                ),
                const SizedBox(height: 16),
              ],
              Labeled(
                label: 'Rôle',
                child: IgnorePointer(
                  ignoring: isSelf,
                  child: Opacity(
                    opacity: isSelf ? 0.5 : 1,
                    child: ChoiceChips<UserRole>(
                      options: [
                        for (final r in UserRole.values)
                          ChipOption(r, r.label, key: Key('edit_role_${r.name}')),
                      ],
                      selected: _role,
                      onSelected: (r) => setState(() => _role = r),
                    ),
                  ),
                ),
              ),
              if (_role == UserRole.store) ...[
                const SizedBox(height: 16),
                Labeled(
                  label: 'Magasin rattaché',
                  child: DropdownButtonFormField<String>(
                    key: const Key('edit_store'),
                    initialValue:
                        stores.any((s) => s.id == _storeId) ? _storeId : null,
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
              Card(
                child: SwitchListTile(
                  key: const Key('user_active'),
                  value: _active,
                  onChanged: isSelf ? null : (v) => setState(() => _active = v),
                  title: const Text('Compte actif',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  subtitle: Text(
                    _active
                        ? "L'utilisateur peut se connecter."
                        : "L'utilisateur ne peut plus se connecter.",
                    style: const TextStyle(fontSize: 13, color: AppColors.ink2),
                  ),
                ),
              ),
              if (_errors.isNotEmpty) ...[
                const SizedBox(height: 16),
                ErrorList(_errors),
              ],
            ],
          ),
        ),
        ActionBar(
          children: [
            AppButton(
              key: const Key('save_user'),
              label: 'Enregistrer',
              icon: Icons.check,
              loading: _saving,
              onPressed: admin == null ? null : () => _save(admin),
            ),
          ],
        ),
      ],
    );
  }
}
