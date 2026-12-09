import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../providers/invoice_provider.dart';
import '../common/invoice_list_screen.dart';
import '../common/issue_list_screen.dart';
import '../common/profile_screen.dart';
import 'my_room_screen.dart';

/// Khung chinh cua Nguoi thue.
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

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          MyRoomScreen(onOpenInvoices: () => setState(() => _index = 1)),
          const InvoiceListScreen(),
          const IssueListScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Phòng của tôi',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unpaid > 0,
              label: Text('$unpaid'),
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: const Icon(Icons.receipt_long),
            label: 'Hóa đơn',
          ),
          const NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build),
            label: 'Sự cố',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}
