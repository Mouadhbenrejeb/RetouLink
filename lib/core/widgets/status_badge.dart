import 'package:flutter/material.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/returns/domain/return_request.dart';
import '../theme/app_theme.dart';

/// Pastille arrondie : point de couleur puis libellé.
class Pill extends StatelessWidget {
  const Pill(this.label, this.colors, {super.key, this.dot = true});
  final String label;
  final BadgeColors colors;
  final bool dot;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(dot ? 8 : 10, 4, 10, 4),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                    color: colors.foreground, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.foreground),
            ),
          ],
        ),
      );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final ReturnStatus status;

  @override
  Widget build(BuildContext context) =>
      Pill(status.label, statusColors(status));
}

class RoleBadge extends StatelessWidget {
  const RoleBadge(this.role, {super.key});
  final UserRole role;

  /// Libellé court affiché dans les listes.
  static String shortLabel(UserRole role) =>
      role == UserRole.admin ? 'Admin' : role.label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Rôle ${role.label}',
        excludeSemantics: true,
        child: Pill(shortLabel(role), roleColors(role), dot: false),
      );
}
