import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../widgets/common_widgets.dart';
import 'invoice_detail_screen.dart';
import 'notifications_screen.dart';

/// Danh sach hoa don, nhom theo ky (thang). Dung chung cho chu tro va nguoi thue.
class InvoiceListScreen extends StatelessWidget {
  const InvoiceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InvoiceProvider>();
    final isLandlord = context.select<AuthProvider, bool>((a) => a.user?.isLandlord ?? false);
    final invoices = provider.filteredInvoices;

    // Nhom hoa don theo ky de hien tieu de tung thang.
    final groups = <String, List<Invoice>>{};
    for (final inv in invoices) {
      groups.putIfAbsent(inv.month, () => []).add(inv);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isLandlord ? 'Hóa đơn' : 'Hóa đơn của tôi'),
        actions: const [NotificationBell()],
      ),
      body: Column(
        children: [
          if (provider.unpaidCount > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${provider.unpaidCount} hóa đơn chưa hoàn tất • '
                '${Formatters.vnd(provider.outstandingTotal)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          FilterChipsBar(
            values: InvoiceStatus.all,
            selected: provider.statusFilter,
            labelOf: InvoiceStatus.label,
            onSelected: provider.setStatusFilter,
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : invoices.isEmpty
                    ? EmptyView(
                        icon: Icons.receipt_long_outlined,
                        message: isLandlord
                            ? 'Chưa có hóa đơn.\nVào Phòng › chọn phòng › "Lập hóa đơn".'
                            : 'Chưa có hóa đơn nào',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                        children: [
                          for (final entry in groups.entries) ...[
                            SectionTitle(
                              Formatters.monthLabel(entry.key),
                              trailing: Text(
                                Formatters.vnd(
                                  entry.value.fold<int>(0, (s, i) => s + i.total),
                                ),
                              ),
                            ),
                            for (final inv in entry.value)
                              _InvoiceTile(invoice: inv, showTenant: isLandlord),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  final Invoice invoice;
  final bool showTenant;

  const _InvoiceTile({required this.invoice, required this.showTenant});

  @override
  Widget build(BuildContext context) {
    final overdue = invoice.isOverdue();
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor(invoice.status).withValues(alpha: 0.15),
          child: Icon(Icons.receipt_long, color: statusColor(invoice.status)),
        ),
        title: Text(
          showTenant ? 'Phòng ${invoice.roomName} • ${invoice.tenantName}' : 'Phòng ${invoice.roomName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${Formatters.vnd(invoice.total)}'
          '${overdue ? ' • Quá hạn ${Formatters.date(invoice.dueDate)}' : ''}',
          style: overdue ? TextStyle(color: Theme.of(context).colorScheme.error) : null,
        ),
        trailing: StatusChip(
          label: InvoiceStatus.label(invoice.status),
          color: statusColor(invoice.status),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoiceId: invoice.id)),
        ),
      ),
    );
  }
}
