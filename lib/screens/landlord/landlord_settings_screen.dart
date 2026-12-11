import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../common/map_screen.dart';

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
  late final TextEditingController _bankAccount;
  late final TextEditingController _bankOwner;
  late final TextEditingController _bankInfoFallback;
  late final TextEditingController _sepayToken;
  String? _bankBin;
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
    _bankAccount = TextEditingController(text: u.bankAccount);
    _bankOwner = TextEditingController(text: u.bankOwner);
    _bankInfoFallback = TextEditingController(text: u.bankInfo);
    _sepayToken = TextEditingController(text: u.sepayToken);
    _bankBin = u.bankBin.isNotEmpty ? u.bankBin : null;
    if (u.hasLocation) _location = LatLng(u.latitude!, u.longitude!);
  }

  @override
  void dispose() {
    for (final c in [
      _houseName,
      _address,
      _electric,
      _water,
      _service,
      _bankAccount,
      _bankOwner,
      _bankInfoFallback,
      _sepayToken,
    ]) {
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
    final bin = _bankBin ?? '';
    final acc = _bankAccount.text.trim();
    final owner = _bankOwner.text.trim().toUpperCase();
    final bankShort = VietQrBanks.byBin(bin)?.shortName ?? bin;
    final computedInfo = (bin.isNotEmpty && acc.isNotEmpty)
        ? '$bankShort - $acc${owner.isNotEmpty ? ' - $owner' : ''}'
        : _bankInfoFallback.text.trim();

    final ok = await auth.updateProfile({
      'houseName': _houseName.text.trim(),
      'address': _address.text.trim(),
      'electricPrice': int.parse(_electric.text.trim()),
      'waterPrice': int.parse(_water.text.trim()),
      'serviceFee': int.parse(_service.text.trim()),
      'bankBin': bin,
      'bankAccount': acc,
      'bankOwner': owner,
      'bankInfo': computedInfo,
      'sepayToken': _sepayToken.text.trim(),
      'latitude': _location?.latitude,
      'longitude': _location?.longitude,
    });
    if (!mounted) return;
    if (ok) {
      showSnack(context, 'Đã lưu cài đặt nhà trọ, bảng giá & VietQR.');
      Navigator.pop(context);
    } else {
      showSnack(context, auth.error ?? 'Lưu thất bại', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    return Scaffold(
      appBar: AppBar(title: const Text('Nhà trọ, bảng giá & VietQR')),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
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
                    leading: const AppSvgIcon(AppIcon.mapPin),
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
                const SectionTitle('Bảng giá dịch vụ'),
                TextFormField(
                  controller: _electric,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Giá điện',
                    suffixText: '₫ / kWh',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: AppSvgIcon(AppIcon.bolt, size: 20),
                    ),
                  ),
                  validator: (v) => Validators.nonNegativeInt(v, field: 'Giá điện'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _water,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Giá nước',
                    suffixText: '₫ / m³',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: AppSvgIcon(AppIcon.water, size: 20),
                    ),
                  ),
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
                const SectionTitle('Tài khoản ngân hàng & VietQR'),
                DropdownButtonFormField<String>(
                  initialValue: _bankBin,
                  decoration: const InputDecoration(
                    labelText: 'Ngân hàng nhận tiền',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: AppSvgIcon(AppIcon.bank, size: 20),
                    ),
                  ),
                  items: [
                    for (final b in VietQrBanks.supported)
                      DropdownMenuItem(value: b.bin, child: Text(b.fullName)),
                  ],
                  onChanged: (v) => setState(() => _bankBin = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bankAccount,
                  decoration: const InputDecoration(
                    labelText: 'Số tài khoản',
                    hintText: 'VD: 0123456789',
                  ),
                  validator: (v) => Validators.bankAccount(
                    v,
                    isRequired: _bankBin != null && _bankBin!.isNotEmpty,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bankOwner,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Tên chủ tài khoản (không dấu)',
                    hintText: 'VD: NGUYEN VAN A',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _sepayToken,
                  decoration: InputDecoration(
                    labelText: 'SePay API Token (để tự động check tiền)',
                    hintText: 'Dán SePay Token từ my.sepay.vn vào đây',
                    helperText: _bankBin == '970415'
                        ? 'VietinBank cần liên kết tại my.sepay.vn; app tự thêm tiền tố SEVQR vào nội dung CK.'
                        : 'Cần liên kết STK tại my.sepay.vn để SePay nhận biến động số dư.',
                    helperMaxLines: 2,
                    prefixIcon: const Icon(Icons.vpn_key_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: 'Lưu cài đặt',
                  icon: AppIcon.check,
                  loading: busy,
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
