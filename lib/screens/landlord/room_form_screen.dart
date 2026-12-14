import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

class RoomFormScreen extends StatefulWidget {
  final Room? room;

  const RoomFormScreen({super.key, this.room});

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _floor;
  late final TextEditingController _area;
  late final TextEditingController _price;
  late final TextEditingController _maxPeople;
  late final TextEditingController _electric;
  late final TextEditingController _water;
  late final TextEditingController _electricPrice;
  late final TextEditingController _waterPrice;
  late final TextEditingController _serviceFee;
  late final TextEditingController _note;
  String? _waterBillingType;
  String? _serviceFeeType;
  late String _status;
  bool _saving = false;

  bool get _isEdit => widget.room != null;

  @override
  void initState() {
    super.initState();
    final r = widget.room;
    _name = TextEditingController(text: r?.name ?? '');
    _floor = TextEditingController(text: '${r?.floor ?? 1}');
    _area = TextEditingController(text: r == null ? '' : r.area.toStringAsFixed(1));
    _price = TextEditingController(text: r == null ? '' : '${r.price}');
    _maxPeople = TextEditingController(text: '${r?.maxPeople ?? 2}');
    _electric = TextEditingController(text: '${r?.electricIndex ?? 0}');
    _water = TextEditingController(text: '${r?.waterIndex ?? 0}');
    _electricPrice = TextEditingController(
      text: r?.electricPrice == null ? '' : '${r!.electricPrice}',
    );
    _waterPrice = TextEditingController(
      text: r?.waterPrice == null ? '' : '${r!.waterPrice}',
    );
    _serviceFee = TextEditingController(
      text: r?.serviceFee == null ? '' : '${r!.serviceFee}',
    );
    _waterBillingType = r?.waterBillingType;
    _serviceFeeType = r?.serviceFeeType;
    _note = TextEditingController(text: r?.note ?? '');
    _status = r?.status ?? RoomStatus.vacant;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _floor,
      _area,
      _price,
      _maxPeople,
      _electric,
      _water,
      _electricPrice,
      _waterPrice,
      _serviceFee,
      _note,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _optionalInt(TextEditingController c) {
    final t = c.text.trim();
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  String? _validateOptionalInt(String? v, String field) {
    if (v == null || v.trim().isEmpty) return null;
    return Validators.nonNegativeInt(v, field: field);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final provider = context.read<RoomProvider>();
    final area = double.parse(_area.text.trim().replaceAll(',', '.'));
    final customElectricPrice = _optionalInt(_electricPrice);
    final customWaterPrice = _optionalInt(_waterPrice);
    final customServiceFee = _optionalInt(_serviceFee);
    String? error;
    if (_isEdit) {
      error = await provider.updateRoom(widget.room!, {
        'name': _name.text.trim(),
        'floor': int.parse(_floor.text.trim()),
        'area': area,
        'price': int.parse(_price.text.trim()),
        'maxPeople': int.parse(_maxPeople.text.trim()),
        'electricIndex': int.parse(_electric.text.trim()),
        'waterIndex': int.parse(_water.text.trim()),
        'electricPrice': customElectricPrice,
        'waterPrice': customWaterPrice,
        'waterBillingType': _waterBillingType,
        'serviceFee': customServiceFee,
        'serviceFeeType': _serviceFeeType,
        'note': _note.text.trim(),
        if (!widget.room!.isOccupied) 'status': _status,
      });
    } else {
      error = await provider.addRoom(
        name: _name.text,
        floor: int.parse(_floor.text.trim()),
        area: area,
        price: int.parse(_price.text.trim()),
        maxPeople: int.parse(_maxPeople.text.trim()),
        electricIndex: int.parse(_electric.text.trim()),
        waterIndex: int.parse(_water.text.trim()),
        electricPrice: customElectricPrice,
        waterPrice: customWaterPrice,
        waterBillingType: _waterBillingType,
        serviceFee: customServiceFee,
        serviceFeeType: _serviceFeeType,
        note: _note.text,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      showSnack(context, _isEdit ? 'Đã cập nhật phòng' : 'Đã thêm phòng mới');
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa phòng ${widget.room!.name}' : 'Thêm phòng mới')),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Tên / số phòng',
                    hintText: 'VD: P101',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: AppSvgIcon(AppIcon.room, size: 20),
                    ),
                  ),
                  validator: (v) => Validators.required(v, field: 'Tên phòng'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _floor,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Tầng'),
                        validator: (v) => Validators.intRange(
                          v,
                          min: ValidationBounds.minFloor,
                          max: ValidationBounds.maxFloor,
                          field: 'Tầng',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _area,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Diện tích', suffixText: 'm²'),
                        validator: (v) => Validators.positiveDouble(
                          v,
                          field: 'Diện tích',
                          min: ValidationBounds.minArea,
                          max: ValidationBounds.maxArea,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _price,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Giá thuê/tháng', suffixText: '₫'),
                        validator: (v) => Validators.intRange(
                          v,
                          min: ValidationBounds.minRoomPrice,
                          max: ValidationBounds.maxRoomPrice,
                          field: 'Giá thuê',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _maxPeople,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Số người tối đa'),
                        validator: (v) => Validators.intRange(
                          v,
                          min: ValidationBounds.minPeople,
                          max: ValidationBounds.maxPeople,
                          field: 'Số người',
                        ),
                      ),
                    ),
                  ],
                ),
                const SectionTitle('Chỉ số công tơ hiện tại'),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _electric,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Chỉ số điện', suffixText: 'kWh'),
                        validator: (v) => Validators.nonNegativeInt(v, field: 'Chỉ số điện'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _water,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Chỉ số nước', suffixText: 'm³'),
                        validator: (v) => Validators.nonNegativeInt(v, field: 'Chỉ số nước'),
                      ),
                    ),
                  ],
                ),
                if (_isEdit && !widget.room!.isOccupied) ...[
                  const SectionTitle('Trạng thái phòng'),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: RoomStatus.vacant, label: Text('Còn trống')),
                      ButtonSegment(value: RoomStatus.maintenance, label: Text('Đang sửa chữa')),
                    ],
                    selected: {_status},
                    onSelectionChanged: (s) => setState(() => _status = s.first),
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: ExpansionTile(
                    initiallyExpanded: _isEdit && widget.room!.hasCustomPricing,
                    title: const Text(
                      'Giá điện, nước & dịch vụ riêng (tùy chọn)',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: Builder(
                      builder: (context) {
                        final landlord = context.watch<AuthProvider>().user;
                        final defE = landlord?.electricPrice ?? Defaults.electricPrice;
                        final defW = landlord?.waterPrice ?? Defaults.waterPrice;
                        final defS = landlord?.serviceFee ?? Defaults.serviceFee;
                        return Text(
                          'Để trống sẽ dùng bảng giá trọ: Điện ${Formatters.vnd(defE)}, '
                          'Nước ${Formatters.vnd(defW)}, DV ${Formatters.vnd(defS)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        );
                      },
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                    children: [
                      TextFormField(
                        controller: _electricPrice,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Giá điện riêng (đ/kWh)',
                          hintText: 'Để trống = theo cài đặt trọ',
                        ),
                        validator: (v) => _validateOptionalInt(v, 'Giá điện'),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String?>(
                        initialValue: _waterBillingType,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Cách tính nước'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Mặc định theo cài đặt trọ'),
                          ),
                          for (final t in WaterBillingType.all)
                            DropdownMenuItem<String?>(
                              value: t,
                              child: Text(WaterBillingType.label(t)),
                            ),
                        ],
                        onChanged: (v) => setState(() => _waterBillingType = v),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _waterPrice,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Giá nước riêng (đ)',
                          hintText: 'Để trống = theo cài đặt trọ',
                        ),
                        validator: (v) => _validateOptionalInt(v, 'Giá nước'),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String?>(
                        initialValue: _serviceFeeType,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Cách tính phí dịch vụ'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Mặc định theo cài đặt trọ'),
                          ),
                          for (final t in ServiceBillingType.all)
                            DropdownMenuItem<String?>(
                              value: t,
                              child: Text(ServiceBillingType.label(t)),
                            ),
                        ],
                        onChanged: (v) => setState(() => _serviceFeeType = v),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _serviceFee,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Phí dịch vụ riêng (đ)',
                          hintText: 'Để trống = theo cài đặt trọ',
                        ),
                        validator: (v) => _validateOptionalInt(v, 'Phí dịch vụ'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _note,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú / tiện nghi',
                    hintText: 'VD: Điều hòa, nóng lạnh, ban công',
                  ),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: _isEdit ? 'Lưu thay đổi' : 'Thêm phòng',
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
