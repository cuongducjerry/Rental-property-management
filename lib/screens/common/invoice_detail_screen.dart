import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/app_user.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../services/invoice_calculator.dart';
import '../../services/sepay_service.dart';
import '../../services/vietqr_service.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/invoice_breakdown_view.dart';
import '../../widgets/responsive_layout.dart';
import '../landlord/invoice_form_screen.dart';
import '../landlord/landlord_settings_screen.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final String invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  final _receiptKey = GlobalKey();
  bool _busy = false;
  Timer? _sepayTimer;
  bool _sepayChecking = false;
  bool _manualSepayChecking = false;
  String? _sepayError;

  @override
  void initState() {
    super.initState();
    _startSepayPolling();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkSepayOnce();
    });
  }

  String _transferContentFor(Invoice invoice, AppUser? landlord) {
    final useSepayPrefix = landlord != null &&
        (landlord.sepayToken.trim().isNotEmpty || landlord.bankBin == '970415');
    return VietQrService.buildTransferContent(
      roomName: invoice.roomName,
      month: invoice.month,
      requireSepayPrefix: useSepayPrefix,
      createdAt: invoice.createdAt,
    );
  }

  void _startSepayPolling() {
    _sepayTimer?.cancel();
    _sepayTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _checkSepayOnce();
    });
  }

  Future<void> _checkSepayOnce({bool manual = false}) async {
    if (!mounted) return;
    final invoiceProvider = context.read<InvoiceProvider>();
    final invoice = invoiceProvider.invoiceById(widget.invoiceId);
    final user = context.read<AuthProvider>().user;
    final landlord = context.read<RoomProvider>().landlord ??
        (user?.isLandlord == true ? user : null);

    if (invoice != null && invoice.isPaid) {
      _sepayTimer?.cancel();
      return;
    }

    if (invoice == null || user == null || landlord == null) {
      return;
    }

    if (landlord.sepayToken.trim().isEmpty || landlord.bankAccount.trim().isEmpty) {
      return;
    }
    if (_sepayChecking) return;

    _sepayChecking = true;
    if (manual && mounted) {
      setState(() => _manualSepayChecking = true);
    }

    try {
      final transferContent = _transferContentFor(invoice, landlord);
      final usedTxIds = invoiceProvider.invoices
          .where((i) => i.id != invoice.id && i.sepayTransactionId.isNotEmpty)
          .map((i) => i.sepayTransactionId)
          .toSet();
      final result = await SepayService.checkPayment(
        sepayToken: landlord.sepayToken,
        accountNumber: landlord.bankAccount,
        expectedAmount: invoice.total,
        transferContent: transferContent,
        createdAfter: invoice.createdAt,
        excludedTransactionIds: usedTxIds,
      );
      if (!mounted) return;

      if (result.paid) {
        _sepayTimer?.cancel();
        final error = user.isLandlord
            ? await invoiceProvider.confirmPaid(
                invoice,
                paymentMethod: 'transfer',
                sepayTransactionId: result.transactionId,
              )
            : await invoiceProvider.tenantReportPaid(
                invoice,
                sepayTransactionId: result.transactionId,
              );
        if (!mounted) return;
        if (error != null) {
          setState(() => _sepayError = error);
          showSnack(context, error, error: true);
          _startSepayPolling();
        } else {
          setState(() => _sepayError = null);
          showSnack(
            context,
            'SePay: Ngân hàng báo chuyển khoản thành công! Hóa đơn đã được thanh toán.',
          );
        }
        return;
      }

      if (_sepayError != result.errorMessage) {
        setState(() => _sepayError = result.errorMessage);
      }

      if (manual) {
        if (result.errorMessage != null) {
          showSnack(context, result.errorMessage!, error: true);
        } else {
          showSnack(
            context,
            'Chưa ghi nhận giao dịch khớp trên SePay. Vui lòng chờ vài giây rồi thử lại.',
          );
        }
      }
    } finally {
      _sepayChecking = false;
      if (manual && mounted) {
        setState(() => _manualSepayChecking = false);
      }
    }
  }

  @override
  void dispose() {
    _sepayTimer?.cancel();
    super.dispose();
  }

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
      waterBillingType: invoice.waterBillingType,
      serviceFee: invoice.effectiveServiceFee,
      serviceFeeType: invoice.serviceFeeType,
      occupantCount: invoice.occupantCount,
      otherFee: invoice.otherFee,
    );
    final isLandlord = user.isLandlord;
    final landlord = isLandlord ? user : tenantsLandlord;
    final overdue = invoice.isOverdue();
    final transferContent = _transferContentFor(invoice, landlord);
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
            if (!invoice.isPaid) ...[
              if (landlord != null && landlord.displayBankInfo.isNotEmpty) ...[
                const SectionTitle('Chuyển khoản & Quét mã VietQR'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        if (qrUrl != null) ...[
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                qrUrl,
                                height: 260,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Text('Không tải được ảnh VietQR (kiểm tra mạng).'),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const AppSvgIcon(AppIcon.bank, size: 24),
                          title: Text(
                            landlord.displayBankInfo,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'Nội dung chuyển khoản: $transferContent',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Sao chép nội dung CK',
                                icon: const Icon(Icons.assignment_outlined, size: 20),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: transferContent));
                                  showSnack(context, 'Đã sao chép nội dung: $transferContent');
                                },
                              ),
                              IconButton(
                                tooltip: 'Sao chép STK',
                                icon: const AppSvgIcon(AppIcon.copy, size: 20),
                                onPressed: () {
                                  final copyVal = landlord.bankAccount.isNotEmpty
                                      ? landlord.bankAccount
                                      : landlord.displayBankInfo;
                                  Clipboard.setData(ClipboardData(text: copyVal));
                                  showSnack(context, 'Đã sao chép STK: $copyVal');
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (isLandlord) ...[
                const SizedBox(height: 12),
                Card(
                  color: Colors.amber.shade50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.amber.shade300),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.qr_code_2, color: Colors.amber),
                    title: const Text(
                      'Thêm tài khoản ngân hàng để tạo mã VietQR',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    subtitle: const Text(
                      'Người thuê có thể quét mã QR để chuyển khoản trực tiếp cho bạn.',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LandlordSettingsScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
            const SizedBox(height: 20),
            ..._actions(context, invoice, isLandlord, landlord),
          ],
        ),
      ),
    );
  }

  List<Widget> _actions(
    BuildContext context,
    Invoice invoice,
    bool isLandlord,
    AppUser? landlord,
  ) {
    if (invoice.isPaid) {
      final methodLabel = invoice.paymentMethod == 'cash'
          ? 'Tiền mặt'
          : 'Chuyển khoản ngân hàng';
      final paidTimeLabel = invoice.paidAt != null
          ? Formatters.date(invoice.paidAt!)
          : '';

      return [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF15803D).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF15803D).withValues(alpha: 0.4)),
          ),
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppSvgIcon(AppIcon.check, color: Color(0xFF15803D)),
                  SizedBox(width: 8),
                  Text(
                    'Đã thanh toán thành công',
                    style: TextStyle(
                      color: Color(0xFF15803D),
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Phương thức: $methodLabel${paidTimeLabel.isNotEmpty ? ' • Ngày $paidTimeLabel' : ''}',
                style: const TextStyle(
                  color: Color(0xFF15803D),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    final hasSepay = landlord != null &&
        landlord.sepayToken.trim().isNotEmpty &&
        landlord.bankAccount.trim().isNotEmpty;

    if (isLandlord) {
      return [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasSepay) ...[
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _manualSepayChecking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.sync, size: 20),
                label: const Text(
                  'Kiểm tra giao dịch SePay ngay',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: (_busy || _manualSepayChecking)
                    ? null
                    : () => _checkSepayOnce(manual: true),
              ),
              if (_sepayError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _sepayError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const AppSvgIcon(AppIcon.check, size: 20),
              label: const Text(
                'Đã nhận tiền mặt từ người thuê',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: _busy
                  ? null
                  : () async {
                      final provider = context.read<InvoiceProvider>();
                      final ok = await confirmDialog(
                        context,
                        title: 'Đã nhận tiền mặt?',
                        message:
                            'Xác nhận đã thu trực tiếp ${Formatters.vnd(invoice.total)} tiền mặt từ người thuê.',
                        confirmText: 'Xác nhận tiền mặt',
                      );
                      if (!ok || !mounted) return;
                      await _run(
                        () => provider.confirmPaid(
                          invoice,
                          paymentMethod: 'cash',
                        ),
                        'Đã xác nhận nhận tiền mặt thành công',
                      );
                    },
            ),
          ],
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
          child: const Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.access_time_rounded, color: Color(0xFFD97706)),
                  SizedBox(width: 8),
                  Text(
                    'Đã báo chuyển khoản - Chờ chủ trọ xác nhận',
                    style: TextStyle(
                      color: Color(0xFFD97706),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Text(
                'Chủ trọ sẽ kiểm tra tài khoản ngân hàng và xác nhận thanh toán cho bạn.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFD97706), fontSize: 13),
              ),
            ],
          ),
        ),
      ];
    }

    if (!hasSepay) {
      return [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
          ),
          child: const Text(
            'Chủ trọ chưa bật đối soát tự động SePay. Vui lòng quét mã VietQR hoặc chuyển khoản đúng nội dung trên rồi báo chủ trọ xác nhận.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ];
    }

    final isVietinBank = landlord.bankBin == '970415';
    final hasError = _sepayError != null;
    final statusColorHex = hasError ? const Color(0xFFD97706) : const Color(0xFF2563EB);

    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: statusColorHex.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: statusColorHex.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasError)
                  Icon(Icons.warning_amber_rounded, color: statusColorHex, size: 20)
                else
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: statusColorHex,
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    hasError
                        ? _sepayError!
                        : 'Đang chờ giao dịch từ SePay (Tự động cập nhật)...',
                    style: TextStyle(
                      color: statusColorHex,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            if (isVietinBank) ...[
              const SizedBox(height: 8),
              Text(
                'Lưu ý VietinBank: giữ nguyên tiền tố SEVQR ở đầu nội dung chuyển khoản để SePay ghi nhận.',
                style: TextStyle(
                  color: statusColorHex,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _manualSepayChecking
                    ? null
                    : () => _checkSepayOnce(manual: true),
                icon: _manualSepayChecking
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 18),
                label: const Text('Kiểm tra ngay'),
              ),
            ),
          ],
        ),
      ),
    ];
  }
}
