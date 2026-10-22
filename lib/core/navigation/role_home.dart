import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_role.dart';
import '../../providers/app_providers.dart';
import '../../providers/business_provider.dart';
import '../../providers/driver_provider.dart';
import '../../screens/admin/admin_shell.dart';
import '../../screens/business/business_pending_screen.dart';
import '../../screens/business/business_shell.dart';
import '../../screens/driver/driver_shell.dart';
import '../../screens/shell/main_nav_shell.dart';

Widget homeForRole(UserRole role, {ApprovalStatus? businessApproval}) {
  switch (role) {
    case UserRole.customer:
      return const MainNavShell();
    case UserRole.businessOwner:
      if (businessApproval == ApprovalStatus.pending ||
          businessApproval == ApprovalStatus.rejected) {
        return const BusinessPendingScreen();
      }
      return const BusinessShell();
    case UserRole.driver:
      return const DriverShell();
    case UserRole.admin:
      return const AdminShell();
  }
}

void goToRoleHome(BuildContext context, UserRole role) {
  ApprovalStatus? approval;
  if (role == UserRole.businessOwner) {
    final auth = context.read<AuthProvider>();
    final business = context.read<BusinessProvider>();
    business.syncApprovalForPhone(auth.phone);
    approval = business.approvalStatus;
  }
  if (role == UserRole.driver) {
    final auth = context.read<AuthProvider>();
    context.read<DriverProvider>().syncProfile(
          phone: auth.phone,
          name: auth.fullName.isNotEmpty ? auth.fullName : 'KOKO Driver',
        );
  }

  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(
      builder: (_) => homeForRole(role, businessApproval: approval),
    ),
    (route) => false,
  );
}
