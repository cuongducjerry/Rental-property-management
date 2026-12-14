import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../services/invoice_calculator.dart';
import 'common_widgets.dart';

/// Bảng chi tiết tiền phòng (dùng khi lập hóa đơn và xem hóa đơn).
class InvoiceBreakdownView extends StatelessWidget {
  final InvoiceBreakdown breakdown;
  final int electricPrice;
  final int waterPrice;
  final String otherFeeNote;

  const InvoiceBreakdownView({
    super.key,
    required this.breakdown,
    required this.electricPrice,
    required this.waterPrice,
    this.otherFeeNote = '',
  });

  String _waterLabel(InvoiceBreakdown b) {
    switch (b.waterBillingType) {
      case WaterBillingType.fixedPerRoom:
        return 'Nước (cố định/phòng)';
      case WaterBillingType.fixedPerPerson:
        return 'Nước (${b.occupantCount} người × ${Formatters.vnd(waterPrice)})';
      default:
        return 'Nước: ${b.waterUsage} m³ × ${Formatters.vnd(waterPrice)}';
    }
  }

  String _serviceLabel(InvoiceBreakdown b) {
    if (b.serviceFeeType == ServiceBillingType.perPerson) {
      final unit = b.occupantCount > 0 ? b.serviceFee ~/ b.occupantCount : b.serviceFee;
      return 'Phí dịch vụ (${b.occupantCount} người × ${Formatters.vnd(unit)})';
    }
    return 'Phí dịch vụ (theo phòng)';
  }

  @override
  Widget build(BuildContext context) {
    final b = breakdown;
    return Column(
      children: [
        InfoRow(label: 'Tiền phòng', value: Formatters.vnd(b.roomPrice)),
        InfoRow(
          label: 'Điện: ${b.electricUsage} kWh × ${Formatters.vnd(electricPrice)}',
          value: Formatters.vnd(b.electricCost),
        ),
        InfoRow(
          label: _waterLabel(b),
          value: Formatters.vnd(b.waterCost),
        ),
        InfoRow(label: _serviceLabel(b), value: Formatters.vnd(b.serviceFee)),
        if (b.otherFee > 0)
          InfoRow(
            label: otherFeeNote.isEmpty ? 'Phí khác' : 'Phí khác ($otherFeeNote)',
            value: Formatters.vnd(b.otherFee),
          ),
        const Divider(height: 20),
        InfoRow(
          key: const Key('invoiceTotal'),
          label: 'TỔNG CỘNG',
          value: Formatters.vnd(b.total),
          bold: true,
          valueColor: Theme.of(context).colorScheme.primary,
        ),
      ],
    );
  }
}
