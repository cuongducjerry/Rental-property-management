import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../services/invoice_calculator.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/invoice_breakdown_view.dart';

/// Chi tiet hoa don - dung chung cho chu tro va nguoi thue.
///
/// - Nguoi thue: xem thong tin chuyen khoan, bam "Toi da chuyen khoan".
/// - Chu tro: xac nhan da thu tien hoac xoa hoa don chua thanh toan.
class InvoiceDetailScreen extends StatefulWidget {
  final String invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  bool _busy = false;

  Future<void> _run(Future<String?> Function() action, String successMessage) async {
    setState(() => _busy = true);
    final error = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, error ?? successMessage, error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    // Lay hoa don tu Provider de tu cap nhat khi trang thai thay doi realtime.
    final invoice = context.select<InvoiceProvider, Invoice?>(
      (p) => p.invoiceById(widget.invoiceId),
    );
    final user = context.watch<AuthProvider>().user;
    final tenantsLandlord = context.watch<RoomProvider>().landlord;

    if (invoice == null || user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hóa đơn')),
        body: const EmptyView(icon: Icons.receipt_long, message: 'Hóa đơn không tồn tại'),
      );
    }

    final breakdown = InvoiceBreakdown(
      roomPrice: invoice.roomPrice,
      electricUsage: invoice.electricUsage,
      electricCost: invoice.electricCost,
      waterUsage: invoice.waterUsage,
      waterCost: invoice.waterCost,
      serviceFee: invoice.serviceFee,
      otherFee: invoice.otherFee,
    );
    final isLandlord = user.isLandlord;
    final landlord = isLandlord ? user : tenantsLandlord;
    final overdue = invoice.isOverdue();

    return Scaffold(
      appBar: AppBar(
        title: Text(Formatters.monthLabel(invoice.month)),
        actions: [
          if (isLandlord && !invoice.isPaid)
            IconButton(
              tooltip: 'Xóa hóa đơn',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy
                  ? null
                  : () async {
                      final provider = context.read<InvoiceProvider>();
                      final navigator = Navigator.of(context);
                      final ok = await confirmDialog(
                        context,
                        title: 'Xóa hóa đơn?',
                        message: 'Chỉ số điện nước của phòng sẽ được trả về như trước khi lập.',
                        confirmText: 'Xóa',
                        destructive: true,
                      );
                      if (!ok) return;
                      final error = await provider.deleteInvoice(invoice);
                      if (!mounted) return;
                      if (error == null) {
                        navigator.pop();
                      } else {
                        showSnack(this.context, error, error: true);
                      }
                    },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Phòng ${invoice.roomName}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      StatusChip(
                        label: InvoiceStatus.label(invoice.status),
                        color: statusColor(invoice.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  InfoRow(label: 'Người thuê', value: invoice.tenantName),
                  InfoRow(label: 'Ngày lập', value: Formatters.date(invoice.createdAt)),
                  InfoRow(
                    label: 'Hạn thanh toán',
                    value: Formatters.date(invoice.dueDate) + (overdue ? ' (quá hạn)' : ''),
                    valueColor: overdue ? Theme.of(context).colorScheme.error : null,
                  ),
                  if (invoice.paidAt != null)
                    InfoRow(label: 'Ngày thanh toán', value: Formatters.date(invoice.paidAt!)),
                ],
              ),
            ),
          ),
          const SectionTitle('Chỉ số điện nước'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  InfoRow(
                    label: 'Điện (cũ → mới)',
                    value: '${invoice.electricOld} → ${invoice.electricNew}',
                  ),
                  InfoRow(
                    label: 'Nước (cũ → mới)',
                    value: '${invoice.waterOld} → ${invoice.waterNew}',
                  ),
                ],
              ),
            ),
          ),
          const SectionTitle('Chi tiết thanh toán'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: InvoiceBreakdownView(
                breakdown: breakdown,
                electricPrice: invoice.electricPrice,
                waterPrice: invoice.waterPrice,
                otherFeeNote: invoice.otherFeeNote,
              ),
            ),
          ),
          if (!isLandlord && !invoice.isPaid && (landlord?.bankInfo.isNotEmpty ?? false)) ...[
            const SectionTitle('Thông tin chuyển khoản'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance),
                title: Text(landlord!.bankInfo),
                subtitle: Text('Nội dung: ${invoice.roomName} ${invoice.month}'),
              ),
            ),
          ],
          const SizedBox(height: 24),
          ..._actions(context, invoice, isLandlord),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context, Invoice invoice, bool isLandlord) {
    final provider = context.read<InvoiceProvider>();
    if (isLandlord && invoice.status != InvoiceStatus.paid) {
      return [
        LoadingButton(
          label: invoice.status == InvoiceStatus.pending
              ? 'Xác nhận đã nhận tiền'
              : 'Đánh dấu đã thu (tiền mặt)',
          icon: Icons.verified,
          loading: _busy,
          onPressed: () => _run(() => provider.confirmPaid(invoice), 'Đã xác nhận thanh toán'),
        ),
      ];
    }
    if (!isLandlord && invoice.status == InvoiceStatus.unpaid) {
      return [
        LoadingButton(
          label: 'Tôi đã chuyển khoản',
          icon: Icons.send_to_mobile,
          loading: _busy,
          onPressed: () => _run(
            () => provider.tenantReportPaid(invoice),
            'Đã báo chủ trọ, vui lòng chờ xác nhận',
          ),
        ),
      ];
    }
    if (!isLandlord && invoice.status == InvoiceStatus.pending) {
      return const [
        Center(child: Text('Đang chờ chủ trọ xác nhận thanh toán...')),
      ];
    }
    return const [];
  }
}
