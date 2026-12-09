import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/invoice_provider.dart';
import '../../providers/issue_provider.dart';
import '../common/invoice_list_screen.dart';
import '../common/issue_list_screen.dart';
import '../common/profile_screen.dart';
import 'dashboard_screen.dart';
import 'room_list_screen.dart';

/// Khung chinh cua Chu tro voi thanh dieu huong duoi (NavigationBar).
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

    return Scaffold(
      // IndexedStack giu nguyen trang thai (vi tri cuon, bo loc) cua tung tab.
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onNavigate: _goTo),
          const RoomListScreen(),
          const InvoiceListScreen(),
          const IssueListScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Tổng quan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room),
            label: 'Phòng',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingPayments > 0,
              label: Text('$pendingPayments'),
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: const Icon(Icons.receipt_long),
            label: 'Hóa đơn',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: openIssues > 0,
              label: Text('$openIssues'),
              child: const Icon(Icons.build_outlined),
            ),
            selectedIcon: const Icon(Icons.build),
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
