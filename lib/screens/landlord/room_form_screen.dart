import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../models/room.dart';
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
  late final TextEditingController _note;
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
    _note = TextEditingController(text: r?.note ?? '');
    _status = r?.status ?? RoomStatus.vacant;
  }

  @override
  void dispose() {
    for (final c in [_name, _floor, _area, _price, _maxPeople, _electric, _water, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final provider = context.read<RoomProvider>();
    final area = double.parse(_area.text.trim().replaceAll(',', '.'));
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
