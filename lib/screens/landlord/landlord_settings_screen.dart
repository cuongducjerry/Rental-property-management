import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../services/location_service.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../common/map_screen.dart';
import 'landlord_onboarding_screen.dart';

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
  late String _waterBillingType;
  late String _serviceFeeType;
  bool _locating = false;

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
    _waterBillingType = u.waterBillingType;
    _serviceFeeType = u.serviceFeeType;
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

  Future<void> _detectGps() async {
    setState(() => _locating = true);
    try {
      final res = await LocationService.detectCurrentLocation();
      if (!mounted) return;
      setState(() {
        _location = res.coordinates;
        if (res.suggestedAddress != null && res.suggestedAddress!.isNotEmpty) {
          _address.text = res.suggestedAddress!;
        }
      });
      showSnack(context, 'Đã cập nhật định vị GPS từ thiết bị.');
    } on LocationException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) showSnack(context, 'Không thể lấy GPS lúc này.', error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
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
      'waterBillingType': _waterBillingType,
      'serviceFee': int.parse(_service.text.trim()),
      'serviceFeeType': _serviceFeeType,
      'onboardingCompleted': true,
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
                  validator: Validators.houseName,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Địa chỉ chi tiết'),
                  validator: Validators.address,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _locating ? null : _detectGps,
                        icon: _locating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.my_location_outlined),
                        label: Text(_locating ? 'Đang định vị...' : 'Lấy GPS máy'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickLocation,
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Chọn bản đồ'),
                      ),
                    ),
                  ],
                ),
                if (_location != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Tọa độ đã lưu: ${_location!.latitude.toStringAsFixed(5)}, '
                    '${_location!.longitude.toStringAsFixed(5)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LandlordOnboardingScreen(allowBack: true),
                    ),
                  ),
                  icon: const Icon(Icons.auto_fix_high_outlined),
                  label: const Text('Mở trình tạo phòng hàng loạt & thiết lập nhanh'),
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
                  validator: (v) => Validators.intRange(
                    v,
                    min: 0,
                    max: 100000,
                    field: 'Giá điện',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _waterBillingType,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Cách tính tiền nước'),
                  items: WaterBillingType.all
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(WaterBillingType.label(t)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _waterBillingType = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _water,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Giá nước',
                    suffixText: '₫${WaterBillingType.unitSuffix(_waterBillingType)}',
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(12),
                      child: AppSvgIcon(AppIcon.water, size: 20),
                    ),
                  ),
                  validator: (v) => Validators.intRange(
                    v,
                    min: 0,
                    max: 10000000,
                    field: 'Giá nước',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _serviceFeeType,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Cách tính phí dịch vụ'),
                  items: ServiceBillingType.all
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(ServiceBillingType.label(t)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _serviceFeeType = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _service,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Phí dịch vụ (rác, wifi...)',
                    suffixText: '₫${ServiceBillingType.unitSuffix(_serviceFeeType)}',
                  ),
                  validator: (v) => Validators.intRange(
                    v,
                    min: 0,
                    max: 50000000,
                    field: 'Phí dịch vụ',
                  ),
                ),
                const SectionTitle('Tài khoản ngân hàng & VietQR'),
                DropdownButtonFormField<String>(
                  initialValue: _bankBin,
                  isExpanded: true,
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
