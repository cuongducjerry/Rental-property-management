import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../models/room.dart';
import '../../providers/room_provider.dart';
import '../../widgets/common_widgets.dart';

/// Them moi / chinh sua phong. Truyen [room] de vao che do sua.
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
        // Phong dang co nguoi thue thi giu nguyen trang thai "dang thue".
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

  Widget _numberField(TextEditingController c, String label, String? Function(String?) validator,
      {String? suffix}) {
    return TextFormField(
      controller: c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, suffixText: suffix),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final occupied = widget.room?.isOccupied ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Sửa phòng ${widget.room!.name}' : 'Thêm phòng')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Tên phòng', hintText: 'VD: P101'),
                validator: (v) => Validators.required(v, field: 'Tên phòng'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _numberField(
                      _floor,
                      'Tầng',
                      (v) => Validators.nonNegativeInt(v, field: 'Tầng'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _area,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Diện tích', suffixText: 'm²'),
                      validator: (v) => Validators.positiveDouble(v, field: 'Diện tích'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _numberField(
                      _price,
                      'Giá thuê / tháng',
                      (v) => Validators.positiveInt(v, field: 'Giá thuê'),
                      suffix: '₫',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _numberField(
                      _maxPeople,
                      'Số người tối đa',
                      (v) => Validators.positiveInt(v, field: 'Số người'),
                    ),
                  ),
                ],
              ),
              const SectionTitle('Chỉ số công tơ hiện tại'),
              Row(
                children: [
                  Expanded(
                    child: _numberField(
                      _electric,
                      'Số điện',
                      (v) => Validators.nonNegativeInt(v, field: 'Số điện'),
                      suffix: 'kWh',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _numberField(
                      _water,
                      'Số nước',
                      (v) => Validators.nonNegativeInt(v, field: 'Số nước'),
                      suffix: 'm³',
                    ),
                  ),
                ],
              ),
              if (_isEdit && !occupied) ...[
                const SectionTitle('Trạng thái'),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: RoomStatus.vacant, label: Text('Còn trống')),
                    ButtonSegment(value: RoomStatus.maintenance, label: Text('Sửa chữa')),
                  ],
                  selected: {_status == RoomStatus.occupied ? RoomStatus.vacant : _status},
                  onSelectionChanged: (s) => setState(() => _status = s.first),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú',
                  hintText: 'VD: Có ban công, gác xép, điều hòa...',
                ),
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: _isEdit ? 'Lưu thay đổi' : 'Thêm phòng',
                icon: Icons.save_outlined,
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
