import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../services/invoice_calculator.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/invoice_breakdown_view.dart';

/// Lap hoa don tien phong: nhap chi so dien nuoc moi, xem truoc tong tien.
class InvoiceFormScreen extends StatefulWidget {
  final Room room;

  const InvoiceFormScreen({super.key, required this.room});

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _electricOld;
  late final TextEditingController _electricNew;
  late final TextEditingController _waterOld;
  late final TextEditingController _waterNew;
  final _otherFee = TextEditingController(text: '0');
  final _otherNote = TextEditingController();

  late DateTime _month;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _electricOld = TextEditingController(text: '${widget.room.electricIndex}');
    _electricNew = TextEditingController();
    _waterOld = TextEditingController(text: '${widget.room.waterIndex}');
    _waterNew = TextEditingController();
    // Moi lan go phim -> tinh lai ban xem truoc.
    for (final c in [_electricOld, _electricNew, _waterOld, _waterNew, _otherFee]) {
      c.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in [_electricOld, _electricNew, _waterOld, _waterNew, _otherFee, _otherNote]) {
      c.dispose();
    }
    super.dispose();
  }

  int _int(TextEditingController c) => int.tryParse(c.text.trim()) ?? -1;

  /// Ban xem truoc; null neu du lieu chua hop le.
  InvoiceBreakdown? _preview(AppUser? landlord) {
    if (landlord == null) return null;
    try {
      return InvoiceCalculator.calculate(
        roomPrice: widget.room.price,
        electricOld: _int(_electricOld),
        electricNew: _int(_electricNew),
        electricPrice: landlord.electricPrice,
        waterOld: _int(_waterOld),
        waterNew: _int(_waterNew),
        waterPrice: landlord.waterPrice,
        serviceFee: landlord.serviceFee,
        otherFee: _int(_otherFee) < 0 ? 0 : _int(_otherFee),
      );
    } on ArgumentError {
      return null;
    }
  }

  void _changeMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    final now = DateTime.now();
    // Chi cho chon tu 12 thang truoc den thang hien tai.
    if (next.isAfter(DateTime(now.year, now.month))) return;
    if (next.isBefore(DateTime(now.year, now.month - 12))) return;
    setState(() => _month = next);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final error = await context.read<InvoiceProvider>().createInvoice(
          room: widget.room,
          month: Formatters.monthKey(_month),
          electricOld: _int(_electricOld),
          electricNew: _int(_electricNew),
          waterOld: _int(_waterOld),
          waterNew: _int(_waterNew),
          otherFee: _int(_otherFee),
          otherFeeNote: _otherNote.text,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      showSnack(context, 'Đã lập hóa đơn và gửi thông báo cho người thuê');
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final landlord = context.watch<AuthProvider>().user;
    final monthKey = Formatters.monthKey(_month);
    final duplicated = context
        .select<InvoiceProvider, bool>((p) => p.hasInvoiceFor(widget.room.id, monthKey));
    final preview = _preview(landlord);

    return Scaffold(
      appBar: AppBar(title: Text('Hóa đơn phòng ${widget.room.name}')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => _changeMonth(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        Formatters.monthLabel(monthKey),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _changeMonth(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              if (duplicated)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Phòng đã có hóa đơn kỳ này. Hãy chọn tháng khác.',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SectionTitle('Chỉ số điện (kWh)'),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _electricOld,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Số cũ'),
                      validator: (v) => Validators.nonNegativeInt(v, field: 'Số cũ'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('electricNew'),
                      controller: _electricNew,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Số mới'),
                      validator: (v) => Validators.meterReading(v, _int(_electricOld)),
                    ),
                  ),
                ],
              ),
              const SectionTitle('Chỉ số nước (m³)'),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _waterOld,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Số cũ'),
                      validator: (v) => Validators.nonNegativeInt(v, field: 'Số cũ'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _waterNew,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Số mới'),
                      validator: (v) => Validators.meterReading(v, _int(_waterOld)),
                    ),
                  ),
                ],
              ),
              const SectionTitle('Phí khác (nếu có)'),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _otherFee,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Số tiền', suffixText: '₫'),
                      validator: (v) => Validators.nonNegativeInt(v, field: 'Phí khác'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _otherNote,
                      decoration: const InputDecoration(labelText: 'Nội dung', hintText: 'VD: Sửa khóa'),
                    ),
                  ),
                ],
              ),
              const SectionTitle('Xem trước hóa đơn'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: preview == null || landlord == null
                      ? const Text('Nhập chỉ số mới hợp lệ để xem tổng tiền.')
                      : InvoiceBreakdownView(
                          breakdown: preview,
                          electricPrice: landlord.electricPrice,
                          waterPrice: landlord.waterPrice,
                          otherFeeNote: _otherNote.text,
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Đơn giá lấy từ mục Tài khoản › Nhà trọ & bảng giá. '
                'Hạn đóng: ${Formatters.date(InvoiceCalculator.dueDateFor(_month))}.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              LoadingButton(
                label: 'Lập hóa đơn & gửi thông báo',
                icon: Icons.send,
                loading: _saving,
                onPressed: duplicated ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
