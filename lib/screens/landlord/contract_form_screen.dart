import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/contract.dart';
import '../../models/room.dart';
import '../../providers/contract_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

class ContractFormScreen extends StatefulWidget {
  final Room room;
  final Contract? existing;

  const ContractFormScreen({super.key, required this.room, this.existing});

  @override
  State<ContractFormScreen> createState() => _ContractFormScreenState();
}

class _ContractFormScreenState extends State<ContractFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _startDate;
  late DateTime _endDate;
  late final TextEditingController _depositCtrl;
  late final TextEditingController _rentCtrl;
  late final TextEditingController _dueDayCtrl;
  late final TextEditingController _termsCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final now = DateTime.now();
    _startDate = e?.startDate ?? DateTime(now.year, now.month, now.day);
    _endDate = e?.endDate ?? DateTime(now.year + 1, now.month, now.day);
    _depositCtrl = TextEditingController(text: '${e?.depositAmount ?? widget.room.price}');
    _rentCtrl = TextEditingController(text: '${e?.monthlyRent ?? widget.room.price}');
    _dueDayCtrl = TextEditingController(text: '${e?.paymentDueDay ?? 5}');
    _termsCtrl = TextEditingController(text: e?.terms ?? '');
  }

  @override
  void dispose() {
    _depositCtrl.dispose();
    _rentCtrl.dispose();
    _dueDayCtrl.dispose();
    _termsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!_endDate.isAfter(_startDate)) {
      showSnack(context, 'Ngày kết thúc phải sau ngày bắt đầu', error: true);
      return;
    }

    setState(() => _saving = true);
    final error = await context.read<ContractProvider>().saveContract(
          room: widget.room,
          startDate: _startDate,
          endDate: _endDate,
          depositAmount: int.parse(_depositCtrl.text.trim()),
          monthlyRent: int.parse(_rentCtrl.text.trim()),
          paymentDueDay: int.parse(_dueDayCtrl.text.trim()),
          terms: _termsCtrl.text,
          existing: widget.existing,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      showSnack(context, 'Đã lưu hợp đồng thuê phòng');
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? 'Tạo hợp đồng ${widget.room.name}'
              : 'Sửa hợp đồng ${widget.room.name}',
        ),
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
                  child: Column(
                    children: [
                      ListTile(
                        leading: const AppSvgIcon(AppIcon.contract),
                        title: const Text('Ngày bắt đầu'),
                        trailing: Text(
                          Formatters.date(_startDate),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: () => _pickDate(isStart: true),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const AppSvgIcon(AppIcon.contract),
                        title: const Text('Ngày kết thúc'),
                        trailing: Text(
                          Formatters.date(_endDate),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: () => _pickDate(isStart: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _rentCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Giá thuê hàng tháng',
                    suffixText: '₫',
                  ),
                  validator: (v) => Validators.positiveInt(v, field: 'Giá thuê'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _depositCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tiền đặt cọc',
                    suffixText: '₫',
                  ),
                  validator: (v) => Validators.nonNegativeInt(v, field: 'Tiền cọc'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _dueDayCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Ngày hạn đóng tiền hàng tháng (1–28)',
                  ),
                  validator: (v) => Validators.intRange(
                    v,
                    min: 1,
                    max: 28,
                    field: 'Ngày hạn đóng tiền',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _termsCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Điều khoản / Ghi chú thêm',
                    hintText: 'VD: Không nuôi thú cưng, báo trước 30 ngày khi trả phòng...',
                  ),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: 'Lưu hợp đồng',
                  icon: AppIcon.check,
                  loading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
