import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../landlord/batch_invoice_screen.dart';
import 'invoice_detail_screen.dart';
import 'notifications_screen.dart';

class InvoiceListScreen extends StatelessWidget {
  const InvoiceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<InvoiceProvider>();
    final isLandlord = context.select<AuthProvider, bool>((a) => a.user?.isLandlord ?? false);
    final invoices = provider.filteredInvoices;

    final groups = <String, List<Invoice>>{};
    for (final inv in invoices) {
      groups.putIfAbsent(inv.month, () => []).add(inv);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isLandlord ? 'Hóa đơn' : 'Hóa đơn của tôi'),
        actions: [
          if (isLandlord)
            IconButton(
              tooltip: 'Lập hóa đơn hàng loạt',
              icon: const AppSvgIcon(AppIcon.plus, size: 20),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BatchInvoiceScreen()),
              ),
            ),
          const NotificationBell(),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 920,
        child: Column(
          children: [
            if (provider.unpaidCount > 0)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    AppSvgIcon(
                      AppIcon.alert,
                      color: Theme.of(context).colorScheme.onErrorContainer,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${provider.unpaidCount} hóa đơn chưa hoàn tất • '
                        '${Formatters.vnd(provider.outstandingTotal)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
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
                          icon: AppIcon.invoice,
                          message: isLandlord
                              ? 'Chưa có hóa đơn.\nVào Phòng › chọn phòng › "Lập hóa đơn" hoặc bấm + để lập hàng loạt.'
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
                                  style: const TextStyle(fontWeight: FontWeight.w700),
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
    final clr = statusColor(invoice.status);
    return Card(
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: clr.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: AppSvgIcon(AppIcon.invoice, color: clr, size: 20),
        ),
        title: Text(
          showTenant
              ? 'Phòng ${invoice.roomName} • ${invoice.tenantName}'
              : 'Phòng ${invoice.roomName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${Formatters.vnd(invoice.total)}'
          '${overdue ? ' • Quá hạn ${Formatters.date(invoice.dueDate)}' : ''}',
          style: overdue ? TextStyle(color: Theme.of(context).colorScheme.error) : null,
        ),
        trailing: StatusChip(
          label: InvoiceStatus.label(invoice.status),
          color: clr,
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoiceId: invoice.id)),
        ),
      ),
    );
  }
}
