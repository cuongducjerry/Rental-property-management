import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/room_provider.dart';
import '../../services/room_generator.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

enum _BatchMode { multiFloor, singleFloor }

/// Tạo phòng hàng loạt ngay trong tab Phòng:
/// - Chia nhiều tầng (tự chia đều số phòng theo tầng)
/// - Hoặc thêm tiếp vào 1 tầng cụ thể (tự gợi ý số thứ tự tiếp theo)
class BatchRoomFormScreen extends StatefulWidget {
  const BatchRoomFormScreen({super.key});

  @override
  State<BatchRoomFormScreen> createState() => _BatchRoomFormScreenState();
}

class _BatchRoomFormScreenState extends State<BatchRoomFormScreen> {
  final _formKey = GlobalKey<FormState>();

  _BatchMode _mode = _BatchMode.multiFloor;
  RoomNamingStyle _namingStyle = RoomNamingStyle.floorBased;

  final _totalRooms = TextEditingController(text: '4');
  final _totalFloors = TextEditingController(text: '2');
  final _startFloor = TextEditingController(text: '1');
  final _targetFloor = TextEditingController(text: '1');
  final _startIndex = TextEditingController(text: '1');
  final _prefix = TextEditingController(text: 'P');
  final _price = TextEditingController(text: '2500000');
  final _area = TextEditingController(text: '20');
  final _maxPeople = TextEditingController(text: '2');

  // Bảng giá riêng tùy chọn (để trống = kế thừa từ tài khoản chủ trọ)
  final _electricPrice = TextEditingController();
  final _waterPrice = TextEditingController();
  final _serviceFee = TextEditingController();
  String? _waterBillingType;
  String? _serviceFeeType;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _suggestDefaultsFromExisting();
    for (final c in [
      _totalRooms,
      _totalFloors,
      _startFloor,
      _targetFloor,
      _startIndex,
      _prefix,
      _price,
    ]) {
      c.addListener(_refresh);
    }
  }

  void _suggestDefaultsFromExisting() {
    final rooms = context.read<RoomProvider>().rooms;
    if (rooms.isEmpty) return;
    final maxFloor = rooms.fold<int>(1, (m, r) => r.floor > m ? r.floor : m);
    final countOnMaxFloor = rooms.where((r) => r.floor == maxFloor).length;
    _targetFloor.text = '$maxFloor';
    _startIndex.text = '${countOnMaxFloor + 1}';
    _startFloor.text = '$maxFloor';
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [
      _totalRooms,
      _totalFloors,
      _startFloor,
      _targetFloor,
      _startIndex,
      _prefix,
      _price,
      _area,
      _maxPeople,
      _electricPrice,
      _waterPrice,
      _serviceFee,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _optionalInt(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : int.tryParse(t);
  }

  String? _validateOptionalInt(String? v, String field) {
    if (v == null || v.trim().isEmpty) return null;
    return Validators.nonNegativeInt(v, field: field);
  }

  List<GeneratedRoomSpec>? _preview() {
    final prefix = _prefix.text.trim();
    final price = int.tryParse(_price.text.trim()) ?? 0;
    final area = double.tryParse(_area.text.trim().replaceAll(',', '.')) ?? 20;
    final maxPeople = int.tryParse(_maxPeople.text.trim()) ?? 2;
    final startIdx = int.tryParse(_startIndex.text.trim()) ?? 1;
    if (prefix.isEmpty || startIdx <= 0) return null;

    final ePrice = _optionalInt(_electricPrice);
    final wPrice = _optionalInt(_waterPrice);
    final sFee = _optionalInt(_serviceFee);

    try {
      if (_mode == _BatchMode.multiFloor) {
        final total = int.tryParse(_totalRooms.text.trim());
        final floors = int.tryParse(_totalFloors.text.trim());
        final sFloor = int.tryParse(_startFloor.text.trim()) ?? 1;
        if (total == null ||
            floors == null ||
            total <= 0 ||
            floors <= 0 ||
            total > 100 ||
            floors > total ||
            sFloor <= 0) {
          return null;
        }
        return RoomGenerator.generate(
          totalRooms: total,
          totalFloors: floors,
          prefix: prefix,
          namingStyle: _namingStyle,
          startFloor: sFloor,
          startIndex: startIdx,
          defaultPrice: price < 0 ? 0 : price,
          defaultArea: area <= 0 ? 20 : area,
          defaultMaxPeople: maxPeople <= 0 ? 2 : maxPeople,
          electricPrice: ePrice,
          waterPrice: wPrice,
          waterBillingType: _waterBillingType,
          serviceFee: sFee,
          serviceFeeType: _serviceFeeType,
        );
      } else {
        final floor = int.tryParse(_targetFloor.text.trim());
        final count = int.tryParse(_totalRooms.text.trim());
        if (floor == null ||
            count == null ||
            floor <= 0 ||
            count <= 0 ||
            count > 50) {
          return null;
        }
        return RoomGenerator.generateForFloor(
          floor: floor,
          count: count,
          prefix: prefix,
          namingStyle: _namingStyle,
          startIndex: startIdx,
          defaultPrice: price < 0 ? 0 : price,
          defaultArea: area <= 0 ? 20 : area,
          defaultMaxPeople: maxPeople <= 0 ? 2 : maxPeople,
          electricPrice: ePrice,
          waterPrice: wPrice,
          waterBillingType: _waterBillingType,
          serviceFee: sFee,
          serviceFeeType: _serviceFeeType,
        );
      }
    } catch (_) {
      return null;
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final specs = _preview();
    if (specs == null || specs.isEmpty) {
      showSnack(context, 'Cấu hình phòng chưa hợp lệ.', error: true);
      return;
    }

    setState(() => _saving = true);
    final provider = context.read<RoomProvider>();
    final existingNames =
        provider.rooms.map((r) => r.name.trim().toLowerCase()).toSet();
    final newCount = specs
        .where((s) => !existingNames.contains(s.name.trim().toLowerCase()))
        .length;

    final err = await provider.addRoomsBatch(specs);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err == null) {
      showSnack(context, 'Đã tạo thành công $newCount phòng mới!');
      Navigator.pop(context);
    } else {
      showSnack(context, err, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final landlord = context.watch<AuthProvider>().user;
    final existingNames = context
        .watch<RoomProvider>()
        .rooms
        .map((r) => r.name.trim().toLowerCase())
        .toSet();
    final preview = _preview();
    final scheme = Theme.of(context).colorScheme;

    final byFloor = <int, List<GeneratedRoomSpec>>{};
    var newCount = 0;
    var dupCount = 0;
    if (preview != null) {
      for (final r in preview) {
        byFloor.putIfAbsent(r.floor, () => []).add(r);
        if (existingNames.contains(r.name.trim().toLowerCase())) {
          dupCount++;
        } else {
          newCount++;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Thêm phòng hàng loạt')),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 760,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SegmentedButton<_BatchMode>(
                  segments: const [
                    ButtonSegment(
                      value: _BatchMode.multiFloor,
                      label: Text('Chia nhiều tầng'),
                      icon: Icon(Icons.layers_outlined),
                    ),
                    ButtonSegment(
                      value: _BatchMode.singleFloor,
                      label: Text('Thêm vào 1 tầng'),
                      icon: Icon(Icons.add_box_outlined),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() {
                    _mode = s.first;
                    if (_mode == _BatchMode.multiFloor) {
                      _startIndex.text = '1';
                    } else {
                      _suggestDefaultsFromExisting();
                    }
                  }),
                ),
                const SizedBox(height: 14),
                if (_mode == _BatchMode.multiFloor)
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _totalRooms,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Tổng số phòng *'),
                          validator: (v) => Validators.intRange(
                            v,
                            min: 1,
                            max: 100,
                            field: 'Số phòng',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _totalFloors,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Số tầng *'),
                          validator: (v) => Validators.intRange(
                            v,
                            min: 1,
                            max: 30,
                            field: 'Số tầng',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _startFloor,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Từ tầng *'),
                          validator: (v) => Validators.intRange(
                            v,
                            min: 1,
                            max: 50,
                            field: 'Tầng bắt đầu',
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _targetFloor,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Thuộc tầng *'),
                          validator: (v) => Validators.intRange(
                            v,
                            min: 1,
                            max: 50,
                            field: 'Tầng',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _totalRooms,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Số phòng thêm *'),
                          validator: (v) => Validators.intRange(
                            v,
                            min: 1,
                            max: 50,
                            field: 'Số phòng',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _startIndex,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Bắt đầu từ số *'),
                          validator: (v) => Validators.intRange(
                            v,
                            min: 1,
                            max: 99,
                            field: 'Số bắt đầu',
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _prefix,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Tiền tố *',
                          hintText: 'P',
                        ),
                        validator: Validators.roomPrefix,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<RoomNamingStyle>(
                        initialValue: _namingStyle,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Kiểu đánh số'),
                        items: const [
                          DropdownMenuItem(
                            value: RoomNamingStyle.floorBased,
                            child: Text(
                              'Theo tầng (P101, P201)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: RoomNamingStyle.sequential,
                            child: Text(
                              'Nối tiếp (P01, P02)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _namingStyle = v);
                        },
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
                        decoration: const InputDecoration(
                          labelText: 'Giá phòng (đ/tháng) *',
                        ),
                        validator: (v) => Validators.intRange(
                          v,
                          min: ValidationBounds.minRoomPrice,
                          max: ValidationBounds.maxRoomPrice,
                          field: 'Giá phòng',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _area,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'm²'),
                        validator: (v) => Validators.positiveDouble(
                          v,
                          field: 'Diện tích',
                          min: ValidationBounds.minArea,
                          max: ValidationBounds.maxArea,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _maxPeople,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Tối đa'),
                        validator: (v) => Validators.intRange(
                          v,
                          min: 1,
                          max: 20,
                          field: 'Số người',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  child: ExpansionTile(
                    title: const Text(
                      'Giá điện, nước & dịch vụ riêng (tùy chọn)',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    subtitle: Text(
                      'Để trống = dùng bảng giá trọ: Điện ${Formatters.vnd(landlord?.electricPrice ?? Defaults.electricPrice)}, '
                      'Nước ${Formatters.vnd(landlord?.waterPrice ?? Defaults.waterPrice)}, '
                      'DV ${Formatters.vnd(landlord?.serviceFee ?? Defaults.serviceFee)}',
                      style: Theme.of(context).textTheme.bodySmall,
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
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Xem trước danh sách phòng',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (preview != null)
                              Text(
                                'Tạo mới: $newCount${dupCount > 0 ? ' • Bỏ qua trùng: $dupCount' : ''}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: newCount > 0 ? scheme.primary : scheme.error,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (preview == null)
                          Text(
                            'Kiểm tra lại số phòng và số tầng (số tầng ≤ số phòng).',
                            style: TextStyle(color: scheme.error, fontSize: 13),
                          )
                        else
                          for (final entry in byFloor.entries) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 6, bottom: 4),
                              child: Text(
                                'Tầng ${entry.key}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final r in entry.value)
                                  Chip(
                                    label: Text(
                                      existingNames.contains(r.name.trim().toLowerCase())
                                          ? '${r.name} (đã có)'
                                          : r.name,
                                    ),
                                    backgroundColor:
                                        existingNames.contains(r.name.trim().toLowerCase())
                                            ? scheme.surfaceContainerHighest
                                            : null,
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                          ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                LoadingButton(
                  label: newCount > 0 ? 'Tạo $newCount phòng' : 'Tạo phòng',
                  icon: AppIcon.check,
                  loading: _saving,
                  onPressed: newCount > 0 ? _submit : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
