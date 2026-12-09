import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/issue_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/common_widgets.dart';
import '../common/notifications_screen.dart';

/// Tong quan tinh hinh nha tro cua chu tro.
class DashboardScreen extends StatelessWidget {
  /// Chuyen tab trong LandlordShell (1 = Phong, 2 = Hoa don, 3 = Su co).
  final ValueChanged<int> onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final rooms = context.watch<RoomProvider>();
    final invoices = context.watch<InvoiceProvider>();
    final issues = context.watch<IssueProvider>();

    final thisMonth = Formatters.monthKey(DateTime.now());
    final revenue = invoices.revenueOf(thisMonth);
    final billed = invoices.billedOf(thisMonth);
    final chartData = invoices.revenueLastMonths();

    // Phong dang co nguoi o nhung chua lap hoa don thang nay.
    final needInvoice = rooms.rooms
        .where((r) => r.isOccupied && !invoices.hasInvoiceFor(r.id, thisMonth))
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(user?.houseName.isNotEmpty == true ? user!.houseName : 'Tổng quan'),
        actions: const [NotificationBell()],
      ),
      body: RefreshIndicator(
        // Du lieu la realtime; keo de lam moi chi mang tinh trai nghiem.
        onRefresh: () => Future<void>.delayed(const Duration(milliseconds: 600)),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Xin chào, ${user?.name ?? ''} 👋',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.1,
              children: [
                StatCard(
                  title: 'Phòng đang thuê',
                  value: '${rooms.occupiedCount}/${rooms.totalRooms}',
                  icon: Icons.meeting_room,
                  color: const Color(0xFF2E7D32),
                  onTap: () => onNavigate(1),
                ),
                StatCard(
                  title: 'Phòng trống',
                  value: '${rooms.vacantCount}',
                  icon: Icons.door_front_door_outlined,
                  color: const Color(0xFF1565C0),
                  onTap: () => onNavigate(1),
                ),
                StatCard(
                  title: 'Đã thu tháng này',
                  value: Formatters.vnd(revenue),
                  icon: Icons.savings_outlined,
                  color: const Color(0xFF00897B),
                  onTap: () => onNavigate(2),
                ),
                StatCard(
                  title: 'Còn phải thu',
                  value: Formatters.vnd(invoices.outstandingTotal),
                  icon: Icons.pending_actions,
                  color: const Color(0xFFC62828),
                  onTap: () => onNavigate(2),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tỷ lệ lấp đầy', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: rooms.occupancyRate,
                        minHeight: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('${(rooms.occupancyRate * 100).toStringAsFixed(0)}% '
                        '• ${rooms.maintenanceCount} phòng đang sửa chữa'),
                    const SizedBox(height: 4),
                    Text(
                      'Đã lập hóa đơn ${Formatters.monthLabel(thisMonth).toLowerCase()}: '
                      '${Formatters.vnd(billed)}',
                    ),
                  ],
                ),
              ),
            ),
            const SectionTitle('Việc cần làm'),
            Card(
              child: Column(
                children: [
                  _TodoTile(
                    icon: Icons.receipt_long,
                    text: '$needInvoice phòng chưa lập hóa đơn tháng này',
                    done: needInvoice == 0,
                    onTap: () => onNavigate(1),
                  ),
                  _TodoTile(
                    icon: Icons.verified_outlined,
                    text: '${invoices.pendingConfirmCount} thanh toán chờ xác nhận',
                    done: invoices.pendingConfirmCount == 0,
                    onTap: () => onNavigate(2),
                  ),
                  _TodoTile(
                    icon: Icons.build_outlined,
                    text: '${issues.openCount} sự cố chưa xử lý xong',
                    done: issues.openCount == 0,
                    onTap: () => onNavigate(3),
                  ),
                ],
              ),
            ),
            const SectionTitle('Doanh thu 6 tháng gần nhất'),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                child: _RevenueChart(data: chartData),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool done;
  final VoidCallback onTap;

  const _TodoTile({
    required this.icon,
    required this.text,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(text),
      trailing: done
          ? const Icon(Icons.check_circle, color: Color(0xFF2E7D32))
          : const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

/// Bieu do cot don gian tu ve bang Container (khong can thu vien bieu do).
class _RevenueChart extends StatelessWidget {
  final List<MapEntry<String, int>> data;

  const _RevenueChart({required this.data});

  String _short(int v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}tr';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}k';
    return '$v';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final maxValue = data.fold<int>(0, (m, e) => e.value > m ? e.value : m);
    const maxBarHeight = 120.0;

    return SizedBox(
      height: maxBarHeight + 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final e in data)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(_short(e.value), style: const TextStyle(fontSize: 10)),
                  const SizedBox(height: 4),
                  Container(
                    height: maxValue == 0
                        ? 2.0
                        : (e.value / maxValue * maxBarHeight).clamp(2.0, maxBarHeight).toDouble(),
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('T${e.key.split('-').last}', style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
