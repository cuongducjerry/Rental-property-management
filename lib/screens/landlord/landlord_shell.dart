import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/invoice_provider.dart';
import '../../providers/issue_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/responsive_layout.dart';
import '../common/invoice_list_screen.dart';
import '../common/issue_list_screen.dart';
import '../common/profile_screen.dart';
import 'dashboard_screen.dart';
import 'room_list_screen.dart';

class LandlordShell extends StatefulWidget {
  const LandlordShell({super.key});

  @override
  State<LandlordShell> createState() => _LandlordShellState();
}

class _LandlordShellState extends State<LandlordShell> {
  int _index = 0;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final pendingPayments =
        context.select<InvoiceProvider, int>((p) => p.pendingConfirmCount);
    final openIssues = context.select<IssueProvider, int>((p) => p.openCount);
    final primary = Theme.of(context).colorScheme.primary;

    return AdaptiveShell(
      selectedIndex: _index,
      onDestinationSelected: _goTo,
      railHeader: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: AppSvgIcon(AppIcon.home, size: 24, color: primary),
        ),
      ),
      destinations: [
        AdaptiveDestination(
          label: 'Tổng quan',
          icon: const AppSvgIcon(AppIcon.dashboard, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.dashboard, size: 21, color: primary),
        ),
        AdaptiveDestination(
          label: 'Phòng',
          icon: const AppSvgIcon(AppIcon.room, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.room, size: 21, color: primary),
        ),
        AdaptiveDestination(
          label: 'Hóa đơn',
          icon: const AppSvgIcon(AppIcon.invoice, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.invoice, size: 21, color: primary),
          badgeCount: pendingPayments,
        ),
        AdaptiveDestination(
          label: 'Sự cố',
          icon: const AppSvgIcon(AppIcon.issue, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.issue, size: 21, color: primary),
          badgeCount: openIssues,
        ),
        AdaptiveDestination(
          label: 'Tài khoản',
          icon: const AppSvgIcon(AppIcon.profile, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.profile, size: 21, color: primary),
        ),
      ],
      pages: [
        DashboardScreen(onNavigate: _goTo),
        const RoomListScreen(),
        const InvoiceListScreen(),
        const IssueListScreen(),
        const ProfileScreen(),
      ],
    );
  }
}
