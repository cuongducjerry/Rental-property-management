import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../services/invoice_calculator.dart';
import 'common_widgets.dart';

/// Bang chi tiet tien phong (dung khi lap hoa don va xem hoa don).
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
          label: 'Nước: ${b.waterUsage} m³ × ${Formatters.vnd(waterPrice)}',
          value: Formatters.vnd(b.waterCost),
        ),
        InfoRow(label: 'Phí dịch vụ', value: Formatters.vnd(b.serviceFee)),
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
