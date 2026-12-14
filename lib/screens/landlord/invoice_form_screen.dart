import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../models/invoice.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../services/invoice_calculator.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/invoice_breakdown_view.dart';
import '../../widgets/responsive_layout.dart';

class InvoiceFormScreen extends StatefulWidget {
  final Room room;
  final Invoice? editing;

  const InvoiceFormScreen({super.key, required this.room, this.editing});

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _electricOld;
  late final TextEditingController _electricNew;
  late final TextEditingController _waterOld;
  late final TextEditingController _waterNew;
  late final TextEditingController _otherFee;
  late final TextEditingController _otherNote;

  late DateTime _month;
  bool _saving = false;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.editing;
    final now = DateTime.now();
    _month = edit != null ? Formatters.monthFromKey(edit.month) : DateTime(now.year, now.month);
    _electricOld = TextEditingController(text: '${edit?.electricOld ?? widget.room.electricIndex}');
    _electricNew = TextEditingController(text: edit != null ? '${edit.electricNew}' : '');
    _waterOld = TextEditingController(text: '${edit?.waterOld ?? widget.room.waterIndex}');
    _waterNew = TextEditingController(text: edit != null ? '${edit.waterNew}' : '');
    _otherFee = TextEditingController(text: '${edit?.otherFee ?? 0}');
    _otherNote = TextEditingController(text: edit?.otherFeeNote ?? '');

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

  InvoiceBreakdown? _preview(AppUser? landlord) {
    if (landlord == null) return null;
    final waterType =
        widget.editing?.waterBillingType ?? widget.room.effectiveWaterBillingType(landlord);
    final serviceType =
        widget.editing?.serviceFeeType ?? widget.room.effectiveServiceFeeType(landlord);
    final occupantCount = widget.editing?.occupantCount ??
        (widget.room.occupiedSlots > 0 ? widget.room.occupiedSlots : 1);
    final isMeterWater = waterType == WaterBillingType.meter;
    try {
      return InvoiceCalculator.calculate(
        roomPrice: widget.editing?.roomPrice ?? widget.room.price,
        electricOld: _int(_electricOld),
        electricNew: _int(_electricNew),
        electricPrice:
            widget.editing?.electricPrice ?? widget.room.effectiveElectricPrice(landlord),
        waterOld: isMeterWater ? _int(_waterOld) : widget.room.waterIndex,
        waterNew: isMeterWater ? _int(_waterNew) : widget.room.waterIndex,
        waterPrice:
            widget.editing?.waterPrice ?? widget.room.effectiveWaterPrice(landlord),
        waterBillingType: waterType,
        serviceFee:
            widget.editing?.serviceFee ?? widget.room.effectiveServiceFee(landlord),
        serviceFeeType: serviceType,
        occupantCount: occupantCount,
        otherFee: _int(_otherFee) < 0 ? 0 : _int(_otherFee),
      );
    } on ArgumentError {
      return null;
    }
  }

  void _changeMonth(int delta) {
    if (_isEditing) return;
    final next = DateTime(_month.year, _month.month + delta);
    final now = DateTime.now();
    if (next.isAfter(DateTime(now.year, now.month))) return;
    if (next.isBefore(DateTime(now.year, now.month - 12))) return;
    setState(() => _month = next);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final landlord = context.read<AuthProvider>().user;
    final waterType = widget.editing?.waterBillingType ??
        widget.room.effectiveWaterBillingType(landlord);
    final isMeterWater = waterType == WaterBillingType.meter;
    final eOld = _int(_electricOld);
    final eNew = _int(_electricNew);
    final wOld = isMeterWater ? _int(_waterOld) : widget.room.waterIndex;
    final wNew = isMeterWater ? _int(_waterNew) : widget.room.waterIndex;

    if (Validators.isAnomalousReading(
      electricOld: eOld,
      electricNew: eNew,
      waterOld: wOld,
      waterNew: wNew,
    )) {
      final ok = await confirmDialog(
        context,
        title: 'Cảnh báo chỉ số tăng đột biến',
        message: 'Mức tiêu thụ điện (${eNew - eOld} kWh) hoặc nước (${wNew - wOld} m³) '
            'cao bất thường. Bạn có chắc chắn chỉ số này là đúng?',
        confirmText: 'Vẫn lập',
      );
      if (!ok || !mounted) return;
    }

    setState(() => _saving = true);
    final provider = context.read<InvoiceProvider>();
    final error = _isEditing
        ? await provider.updateInvoice(
            original: widget.editing!,
            electricOld: eOld,
            electricNew: eNew,
            waterOld: wOld,
            waterNew: wNew,
            otherFee: _int(_otherFee),
            otherFeeNote: _otherNote.text,
          )
        : await provider.createInvoice(
            room: widget.room,
            month: Formatters.monthKey(_month),
            electricOld: eOld,
            electricNew: eNew,
            waterOld: wOld,
            waterNew: wNew,
            otherFee: _int(_otherFee),
            otherFeeNote: _otherNote.text,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      showSnack(
        context,
        _isEditing ? 'Đã cập nhật hóa đơn' : 'Đã lập hóa đơn và gửi thông báo cho người thuê',
      );
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final landlord = context.watch<AuthProvider>().user;
    final monthKey = Formatters.monthKey(_month);
    final duplicated = !_isEditing &&
        context.select<InvoiceProvider, bool>((p) => p.hasInvoiceFor(widget.room.id, monthKey));
    final preview = _preview(landlord);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Sửa hóa đơn ${widget.room.name}' : 'Hóa đơn phòng ${widget.room.name}'),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _isEditing ? null : () => _changeMonth(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          Formatters.monthLabel(monthKey),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      IconButton(
                        onPressed: _isEditing ? null : () => _changeMonth(1),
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
                        autofocus: !_isEditing,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Số mới'),
                        validator: (v) => Validators.meterReading(v, _int(_electricOld)),
                      ),
                    ),
                  ],
                ),
                if ((widget.editing?.waterBillingType ??
                        widget.room.effectiveWaterBillingType(landlord)) ==
                    WaterBillingType.meter) ...[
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
                ] else ...[
                  const SectionTitle('Tiền nước'),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.water_drop_outlined),
                      title: Text(
                        WaterBillingType.label(
                          widget.editing?.waterBillingType ??
                              widget.room.effectiveWaterBillingType(landlord),
                        ),
                      ),
                      subtitle: const Text('Tự động tính theo cấu hình của khu trọ, không cần nhập chỉ số.'),
                    ),
                  ),
                ],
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
                            electricPrice: widget.editing?.electricPrice ?? landlord.electricPrice,
                            waterPrice: widget.editing?.waterPrice ?? landlord.waterPrice,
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
                  label: _isEditing ? 'Lưu thay đổi' : 'Lập hóa đơn & gửi thông báo',
                  icon: AppIcon.check,
                  loading: _saving,
                  onPressed: duplicated ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
