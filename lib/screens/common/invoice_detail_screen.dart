import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../services/invoice_calculator.dart';
import '../../services/vietqr_service.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/invoice_breakdown_view.dart';
import '../../widgets/responsive_layout.dart';
import '../landlord/invoice_form_screen.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final String invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  final _receiptKey = GlobalKey();
  bool _busy = false;

  Future<void> _run(Future<String?> Function() action, String successMessage) async {
    setState(() => _busy = true);
    final error = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, error ?? successMessage, error: error != null);
  }

  Future<void> _exportReceipt(Invoice invoice) async {
    try {
      final boundary =
          _receiptKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/hoadon_${invoice.roomName}_${invoice.month}.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await Clipboard.setData(
        ClipboardData(
          text:
              'Hóa đơn ${Formatters.monthLabel(invoice.month)} - Phòng ${invoice.roomName}: ${Formatters.vnd(invoice.total)}',
        ),
      );
      if (!mounted) return;
      showSnack(
        context,
        'Đã lưu ảnh hóa đơn (${file.path.split('/').last}) và sao chép tóm tắt.',
      );
    } catch (e) {
      if (mounted) showSnack(context, 'Không thể xuất ảnh: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = context.select<InvoiceProvider, Invoice?>(
      (p) => p.invoiceById(widget.invoiceId),
    );
    final user = context.watch<AuthProvider>().user;
    final tenantsLandlord = context.watch<RoomProvider>().landlord;
    final room = context.select<RoomProvider, dynamic>(
      (p) => invoice == null ? null : p.roomById(invoice.roomId),
    );

    if (invoice == null || user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hóa đơn')),
        body: const EmptyView(icon: AppIcon.invoice, message: 'Hóa đơn không tồn tại'),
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
    final transferContent = VietQrService.sanitizeTransferContent(
      '${invoice.roomName} ${invoice.month}',
    );
    final qrUrl = landlord == null
        ? null
        : VietQrService.buildQrUrl(
            bankBin: landlord.bankBin,
            accountNumber: landlord.bankAccount,
            amount: invoice.total,
            addInfo: transferContent,
            accountName: landlord.bankOwner,
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(Formatters.monthLabel(invoice.month)),
        actions: [
          IconButton(
            tooltip: 'Xuất ảnh & Sao chép',
            icon: const AppSvgIcon(AppIcon.share, size: 20),
            onPressed: _busy ? null : () => _exportReceipt(invoice),
          ),
          if (isLandlord && !invoice.isPaid && room != null)
            IconButton(
              tooltip: 'Sửa hóa đơn',
              icon: const AppSvgIcon(AppIcon.edit, size: 20),
              onPressed: _busy
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => InvoiceFormScreen(room: room, editing: invoice),
                        ),
                      ),
            ),
          if (isLandlord && !invoice.isPaid)
            IconButton(
              tooltip: 'Xóa hóa đơn',
              icon: const AppSvgIcon(AppIcon.trash, size: 20),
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
      body: ResponsiveCenter(
        maxWidth: 760,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            RepaintBoundary(
              key: _receiptKey,
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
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
                              value: Formatters.date(invoice.dueDate) +
                                  (overdue ? ' (quá hạn)' : ''),
                              valueColor: overdue ? Theme.of(context).colorScheme.error : null,
                            ),
                            if (invoice.paidAt != null)
                              InfoRow(
                                label: 'Ngày thanh toán',
                                value: Formatters.date(invoice.paidAt!),
                              ),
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
                              value: '${invoice.electricOld} → ${invoice.electricNew} kWh',
                            ),
                            InfoRow(
                              label: 'Nước (cũ → mới)',
                              value: '${invoice.waterOld} → ${invoice.waterNew} m³',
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
                  ],
                ),
              ),
            ),
            if (!invoice.isPaid && landlord != null && landlord.displayBankInfo.isNotEmpty) ...[
              const SectionTitle('Chuyển khoản & VietQR'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (qrUrl != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            qrUrl,
                            height: 240,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text('Không tải được ảnh QR (kiểm tra kết nối mạng).'),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const AppSvgIcon(AppIcon.bank),
                        title: Text(
                          landlord.displayBankInfo,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('Nội dung: $transferContent'),
                        trailing: IconButton(
                          tooltip: 'Sao chép STK',
                          icon: const AppSvgIcon(AppIcon.copy, size: 20),
                          onPressed: () {
                            final copyVal = landlord.bankAccount.isNotEmpty
                                ? landlord.bankAccount
                                : landlord.displayBankInfo;
                            Clipboard.setData(ClipboardData(text: copyVal));
                            showSnack(context, 'Đã sao chép: $copyVal');
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            ..._actions(context, invoice, isLandlord),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, Invoice invoice, bool isLandlord) {
    if (invoice.isPaid) {
      return [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF15803D).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF15803D).withValues(alpha: 0.4)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppSvgIcon(AppIcon.check, color: Color(0xFF15803D)),
              SizedBox(width: 8),
              Text(
                'Hóa đơn đã thanh toán hoàn tất',
                style: TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ];
    }

    if (isLandlord) {
      return [
        LoadingButton(
          label: invoice.status == InvoiceStatus.pending
              ? 'Xác nhận đã nhận tiền'
              : 'Đánh dấu đã thu tiền',
          icon: AppIcon.check,
          loading: _busy,
          onPressed: () => _run(
            () => context.read<InvoiceProvider>().confirmPaid(invoice),
            'Đã xác nhận thanh toán',
          ),
        ),
      ];
    }

    if (invoice.status == InvoiceStatus.pending) {
      return [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFD97706).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFD97706).withValues(alpha: 0.4)),
          ),
          child: const Text(
            'Bạn đã báo chuyển khoản. Đang chờ chủ trọ xác nhận.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.w700),
          ),
        ),
      ];
    }

    return [
      LoadingButton(
        label: 'Tôi đã chuyển khoản',
        icon: AppIcon.qr,
        loading: _busy,
        onPressed: () async {
          final provider = context.read<InvoiceProvider>();
          final ok = await confirmDialog(
            context,
            title: 'Báo đã thanh toán?',
            message: 'Xác nhận bạn đã chuyển ${Formatters.vnd(invoice.total)} cho chủ trọ.',
            confirmText: 'Đã chuyển',
          );
          if (!ok || !mounted) return;
          await _run(
            () => provider.tenantReportPaid(invoice),
            'Đã gửi thông báo thanh toán cho chủ trọ',
          );
        },
      ),
    ];
  }
}
