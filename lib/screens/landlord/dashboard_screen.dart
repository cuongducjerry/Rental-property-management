import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/contract_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/issue_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../common/notifications_screen.dart';
import 'batch_invoice_screen.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final rooms = context.watch<RoomProvider>();
    final invoices = context.watch<InvoiceProvider>();
    final issues = context.watch<IssueProvider>();
    final contracts = context.watch<ContractProvider>();
    final scheme = Theme.of(context).colorScheme;

    final thisMonth = Formatters.monthKey(DateTime.now());
    final revenue = invoices.revenueOf(thisMonth);
    final billed = invoices.billedOf(thisMonth);
    final chartData = invoices.revenueLastMonths();

    final needInvoice = rooms.rooms
        .where((r) => r.isOccupied && !invoices.hasInvoiceFor(r.id, thisMonth))
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(user?.houseName.isNotEmpty == true ? user!.houseName : 'Tổng quan'),
        actions: const [NotificationBell()],
      ),
      body: RefreshIndicator(
        onRefresh: () => Future<void>.delayed(const Duration(milliseconds: 500)),
        child: ResponsiveCenter(
          maxWidth: 1100,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 820 ? 4 : 2;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.primary, scheme.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Xin chào, ${user?.name ?? ''}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Đã lập hóa đơn ${Formatters.monthLabel(thisMonth).toLowerCase()}: '
                                '${Formatters.vnd(billed)}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (needInvoice > 0)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: scheme.primary,
                            ),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const BatchInvoiceScreen()),
                            ),
                            icon: AppSvgIcon(AppIcon.invoice, size: 18, color: scheme.primary),
                            label: Text('Lập $needInvoice HĐ'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: cols == 4 ? 1.25 : 1.15,
                    children: [
                      StatCard(
                        title: 'Phòng đang thuê',
                        value: '${rooms.occupiedCount}/${rooms.totalRooms}',
                        icon: AppIcon.room,
                        color: const Color(0xFF15803D),
                        onTap: () => onNavigate(1),
                      ),
                      StatCard(
                        title: 'Phòng trống',
                        value: '${rooms.vacantCount}',
                        icon: AppIcon.key,
                        color: const Color(0xFF2563EB),
                        onTap: () => onNavigate(1),
                      ),
                      StatCard(
                        title: 'Đã thu tháng này',
                        value: Formatters.vnd(revenue),
                        icon: AppIcon.bank,
                        color: const Color(0xFF0F766E),
                        onTap: () => onNavigate(2),
                      ),
                      StatCard(
                        title: 'Còn phải thu',
                        value: Formatters.vnd(invoices.outstandingTotal),
                        icon: AppIcon.alert,
                        color: const Color(0xFFDC2626),
                        onTap: () => onNavigate(2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Tỷ lệ lấp đầy',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Text(
                                '${(rooms.occupancyRate * 100).toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: rooms.occupancyRate,
                              minHeight: 10,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${rooms.maintenanceCount} phòng đang sửa chữa',
                            style: Theme.of(context).textTheme.bodySmall,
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
                          icon: AppIcon.invoice,
                          text: '$needInvoice phòng chưa lập hóa đơn tháng này',
                          done: needInvoice == 0,
                          onTap: () => needInvoice > 0
                              ? Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const BatchInvoiceScreen()),
                                )
                              : onNavigate(1),
                        ),
                        const Divider(height: 1),
                        _TodoTile(
                          icon: AppIcon.qr,
                          text: '${invoices.pendingConfirmCount} thanh toán chờ xác nhận',
                          done: invoices.pendingConfirmCount == 0,
                          onTap: () => onNavigate(2),
                        ),
                        const Divider(height: 1),
                        _TodoTile(
                          icon: AppIcon.contract,
                          text: '${contracts.expiringCount} hợp đồng sắp/đã hết hạn',
                          done: contracts.expiringCount == 0,
                          onTap: () => onNavigate(1),
                        ),
                        const Divider(height: 1),
                        _TodoTile(
                          icon: AppIcon.issue,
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
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TodoTile extends StatelessWidget {
  final AppIcon icon;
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
    final color = done ? const Color(0xFF15803D) : const Color(0xFFD97706);
    return ListTile(
      leading: AppSvgIcon(done ? AppIcon.check : icon, color: color, size: 20),
      title: Text(text, style: const TextStyle(fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _RevenueChart extends StatelessWidget {
  final List<MapEntry<String, int>> data;

  const _RevenueChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxVal = data.fold<int>(0, (m, e) => e.value > m ? e.value : m);
    final scheme = Theme.of(context).colorScheme;
    if (maxVal == 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: Text('Chưa có dữ liệu doanh thu.')),
      );
    }
    return SizedBox(
      height: 165,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final entry in data)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      entry.value == 0
                          ? '0'
                          : '${(entry.value / 1000000).toStringAsFixed(1)}tr',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: entry.value == 0
                              ? 0.04
                              : (entry.value / maxVal).clamp(0.08, 1.0),
                          child: Container(
                            width: 26,
                            decoration: BoxDecoration(
                              gradient: entry.value == 0
                                  ? null
                                  : LinearGradient(
                                      colors: [scheme.primary, scheme.secondary],
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                    ),
                              color: entry.value == 0
                                  ? scheme.surfaceContainerHighest
                                  : null,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      entry.key.substring(5),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
