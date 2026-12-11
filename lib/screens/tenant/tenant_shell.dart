import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../providers/invoice_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/responsive_layout.dart';
import '../common/invoice_list_screen.dart';
import '../common/issue_list_screen.dart';
import '../common/profile_screen.dart';
import 'my_room_screen.dart';

class TenantShell extends StatefulWidget {
  const TenantShell({super.key});

  @override
  State<TenantShell> createState() => _TenantShellState();
}

class _TenantShellState extends State<TenantShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final unpaid = context.select<InvoiceProvider, int>(
      (p) => p.invoices.where((i) => i.status == InvoiceStatus.unpaid).length,
    );
    final primary = Theme.of(context).colorScheme.primary;

    return AdaptiveShell(
      selectedIndex: _index,
      onDestinationSelected: (i) => setState(() => _index = i),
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
          label: 'Phòng của tôi',
          icon: const AppSvgIcon(AppIcon.home, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.home, size: 21, color: primary),
        ),
        AdaptiveDestination(
          label: 'Hóa đơn',
          icon: const AppSvgIcon(AppIcon.invoice, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.invoice, size: 21, color: primary),
          badgeCount: unpaid,
        ),
        AdaptiveDestination(
          label: 'Sự cố',
          icon: const AppSvgIcon(AppIcon.issue, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.issue, size: 21, color: primary),
        ),
        AdaptiveDestination(
          label: 'Tài khoản',
          icon: const AppSvgIcon(AppIcon.profile, size: 21),
          selectedIcon: AppSvgIcon(AppIcon.profile, size: 21, color: primary),
        ),
      ],
      pages: [
        MyRoomScreen(onOpenInvoices: () => setState(() => _index = 1)),
        const InvoiceListScreen(),
        const IssueListScreen(),
        const ProfileScreen(),
      ],
    );
  }
}
