import '../../../core/demo/demo_database.dart';
import '../../auth/domain/app_user.dart';
import '../domain/user_admin.dart';

class DemoUserAdminRepository implements UserAdminRepository {
  DemoUserAdminRepository(this._db);
  final DemoDatabase _db;

  @override
  Stream<List<AppUser>> watchUsers() => _db.watch(() =>
      _db.accounts.values.map((a) => a.user).toList()
        ..sort((a, b) {
          final byRole = a.role.index.compareTo(b.role.index);
          return byRole != 0 ? byRole : a.name.compareTo(b.name);
        }));

  @override
  Stream<List<Store>> watchStores() => _db.watch(
      () => _db.stores.values.toList()..sort((a, b) => a.name.compareTo(b.name)));

  @override
  Future<AppUser> createUser(NewUserInput input) async {
    final errors = input.validate();
    if (errors.isNotEmpty) throw UserAdminException(errors.join('\n'));
    final email = input.email.trim().toLowerCase();
    if (_db.accounts.values.any((a) => a.user.email.toLowerCase() == email)) {
      throw const UserAdminException('Un compte existe déjà avec cet e-mail.');
    }
    final user = AppUser(
      id: _db.nextId('u'),
      name: input.name.trim(),
      email: email,
      role: input.role,
      storeId: input.role == UserRole.store ? input.storeId : null,
    );
    _db.accounts[user.id] = DemoAccount(user, input.password);
    _db.notify();
    return user;
  }

  @override
  Future<AppUser> updateUser(String userId, UserUpdate update,
      {required AppUser by}) async {
    final account = _db.accounts[userId];
    if (account == null) throw const UserAdminException('Compte introuvable.');
    final errors = update.validate(target: account.user, admin: by);
    if (errors.isNotEmpty) throw UserAdminException(errors.join('\n'));
    account.user = update.applyTo(account.user);
    // Un compte désactivé perd immédiatement sa session.
    if (_db.sessionUser?.id == userId) {
      _db.sessionUser = account.user.active ? account.user : null;
    }
    _db.notify();
    return account.user;
  }
}
