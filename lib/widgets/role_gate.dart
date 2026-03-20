import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/user_membership_provider.dart';

enum AccessRole { member, executive, admin }

class RoleGate extends StatelessWidget {
  const RoleGate({
    super.key,
    required this.child,
    required this.requiredRole,
    this.clubId,
    this.fallback,
  });

  final Widget child;
  final AccessRole requiredRole;
  final String? clubId;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final memberships = context.watch<UserMembershipProvider>();
    final normalizedClubId = clubId?.trim();

    final allowed = switch (requiredRole) {
      AccessRole.admin => memberships.isAppAdmin,
      AccessRole.executive =>
        normalizedClubId != null &&
            normalizedClubId.isNotEmpty &&
            memberships.isExecutive(normalizedClubId),
      AccessRole.member =>
        normalizedClubId != null &&
            normalizedClubId.isNotEmpty &&
            memberships.isMember(normalizedClubId),
    };

    if (allowed) {
      return child;
    }

    return fallback ?? const SizedBox.shrink();
  }
}
