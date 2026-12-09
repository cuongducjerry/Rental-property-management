import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common_widgets.dart';
import '../common/map_screen.dart';

/// Cai dat cua chu tro: thong tin nha tro, bang gia, tai khoan nhan tien, vi tri.
class LandlordSettingsScreen extends StatefulWidget {
  const LandlordSettingsScreen({super.key});

  @override
  State<LandlordSettingsScreen> createState() => _LandlordSettingsScreenState();
}

class _LandlordSettingsScreenState extends State<LandlordSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _houseName;
  late final TextEditingController _address;
  late final TextEditingController _electric;
  late final TextEditingController _water;
  late final TextEditingController _service;
  late final TextEditingController _bank;
  LatLng? _location;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user!;
    _houseName = TextEditingController(text: u.houseName);
    _address = TextEditingController(text: u.address);
    _electric = TextEditingController(text: '${u.electricPrice}');
    _water = TextEditingController(text: '${u.waterPrice}');
    _service = TextEditingController(text: '${u.serviceFee}');
    _bank = TextEditingController(text: u.bankInfo);
    if (u.hasLocation) _location = LatLng(u.latitude!, u.longitude!);
  }

  @override
  void dispose() {
    for (final c in [_houseName, _address, _electric, _water, _service, _bank]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => MapPickerScreen(initial: _location)),
    );
    if (picked != null && mounted) setState(() => _location = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile({
      'houseName': _houseName.text.trim(),
      'address': _address.text.trim(),
      'electricPrice': int.parse(_electric.text.trim()),
      'waterPrice': int.parse(_water.text.trim()),
      'serviceFee': int.parse(_service.text.trim()),
      'bankInfo': _bank.text.trim(),
      'latitude': _location?.latitude,
      'longitude': _location?.longitude,
    });
    if (!mounted) return;
    if (ok) {
      showSnack(context, 'Đã lưu cài đặt. Bảng giá mới áp dụng cho hóa đơn lập từ bây giờ.');
      Navigator.pop(context);
    } else {
      showSnack(context, auth.error ?? 'Lưu thất bại', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    return Scaffold(
      appBar: AppBar(title: const Text('Nhà trọ & bảng giá')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionTitle('Thông tin nhà trọ'),
              TextFormField(
                controller: _houseName,
                decoration: const InputDecoration(labelText: 'Tên nhà trọ'),
                validator: (v) => Validators.required(v, field: 'Tên nhà trọ'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                decoration: const InputDecoration(labelText: 'Địa chỉ'),
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.map_outlined),
                  title: const Text('Vị trí trên bản đồ'),
                  subtitle: Text(
                    _location == null
                        ? 'Chưa chọn - người thuê sẽ không xem được bản đồ'
                        : '${_location!.latitude.toStringAsFixed(5)}, '
                            '${_location!.longitude.toStringAsFixed(5)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _pickLocation,
                ),
              ),
              const SectionTitle('Bảng giá'),
              TextFormField(
                controller: _electric,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Giá điện', suffixText: '₫ / kWh'),
                validator: (v) => Validators.nonNegativeInt(v, field: 'Giá điện'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _water,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Giá nước', suffixText: '₫ / m³'),
                validator: (v) => Validators.nonNegativeInt(v, field: 'Giá nước'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _service,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Phí dịch vụ (rác, wifi...)',
                  suffixText: '₫ / tháng',
                ),
                validator: (v) => Validators.nonNegativeInt(v, field: 'Phí dịch vụ'),
              ),
              const SectionTitle('Tài khoản nhận tiền'),
              TextFormField(
                controller: _bank,
                decoration: const InputDecoration(
                  labelText: 'Ngân hàng - Số TK - Chủ TK',
                  hintText: 'VD: Vietcombank - 0123456789 - NGUYEN VAN A',
                ),
              ),
              const SizedBox(height: 24),
              LoadingButton(label: 'Lưu cài đặt', loading: busy, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
