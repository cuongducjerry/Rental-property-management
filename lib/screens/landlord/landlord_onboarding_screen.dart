import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/room_provider.dart';
import '../../services/location_service.dart';
import '../../services/room_generator.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../common/map_screen.dart';

/// Wizard khởi tạo nhà trọ 3 bước cho chủ trọ mới:
/// 1) Thông tin & định vị trọ
/// 2) Cấu hình tầng & tự động sinh phòng
/// 3) Bảng giá điện, nước, dịch vụ
class LandlordOnboardingScreen extends StatefulWidget {
  final bool allowBack;

  const LandlordOnboardingScreen({super.key, this.allowBack = false});

  @override
  State<LandlordOnboardingScreen> createState() =>
      _LandlordOnboardingScreenState();
}

class _LandlordOnboardingScreenState extends State<LandlordOnboardingScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  int _step = 0;
  bool _locating = false;
  bool _saving = false;

  // Bước 1
  late final TextEditingController _houseName;
  late final TextEditingController _address;
  LatLng? _location;

  // Bước 2
  final _totalRooms = TextEditingController(text: '4');
  final _totalFloors = TextEditingController(text: '2');
  final _prefix = TextEditingController(text: 'P');
  final _defaultPrice = TextEditingController(text: '2500000');
  final _defaultArea = TextEditingController(text: '20');
  final _defaultMaxPeople = TextEditingController(text: '2');
  RoomNamingStyle _namingStyle = RoomNamingStyle.floorBased;

  // Bước 3
  late final TextEditingController _electricPrice;
  late final TextEditingController _waterPrice;
  late final TextEditingController _serviceFee;
  late String _waterBillingType;
  late String _serviceFeeType;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    _houseName = TextEditingController(text: u?.houseName ?? '');
    _address = TextEditingController(text: u?.address ?? '');
    if (u != null && u.hasLocation) {
      _location = LatLng(u.latitude!, u.longitude!);
    }
    _electricPrice = TextEditingController(
      text: '${u?.electricPrice ?? Defaults.electricPrice}',
    );
    _waterPrice = TextEditingController(
      text: '${u?.waterPrice ?? Defaults.waterPrice}',
    );
    _serviceFee = TextEditingController(
      text: '${u?.serviceFee ?? Defaults.serviceFee}',
    );
    _waterBillingType = u?.waterBillingType ?? WaterBillingType.meter;
    _serviceFeeType = u?.serviceFeeType ?? ServiceBillingType.perRoom;

    for (final c in [_totalRooms, _totalFloors, _prefix, _defaultPrice]) {
      c.addListener(_refresh);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in [
      _houseName,
      _address,
      _totalRooms,
      _totalFloors,
      _prefix,
      _defaultPrice,
      _defaultArea,
      _defaultMaxPeople,
      _electricPrice,
      _waterPrice,
      _serviceFee,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _detectGps() async {
    setState(() => _locating = true);
    try {
      final result = await LocationService.detectCurrentLocation();
      if (!mounted) return;
      setState(() {
        _location = result.coordinates;
        if (result.suggestedAddress != null &&
            result.suggestedAddress!.isNotEmpty) {
          _address.text = result.suggestedAddress!;
        }
      });
      showSnack(
        context,
        result.suggestedAddress != null
            ? 'Đã nhận định vị GPS và gợi ý địa chỉ.'
            : 'Đã lấy tọa độ GPS. Vui lòng nhập địa chỉ chi tiết.',
      );
    } on LocationException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          'Không lấy được GPS lúc này. Bạn có thể chọn trên bản đồ hoặc nhập tay.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickOnMap() async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => MapPickerScreen(initial: _location)),
    );
    if (picked == null || !mounted) return;
    setState(() => _location = picked);
    if (_address.text.trim().isEmpty) {
      final suggested = await LocationService.reverseGeocode(picked);
      if (suggested != null && mounted) {
        setState(() => _address.text = suggested);
      }
    }
  }

  List<GeneratedRoomSpec>? _previewRooms() {
    final rooms = int.tryParse(_totalRooms.text.trim());
    final floors = int.tryParse(_totalFloors.text.trim());
    final price = int.tryParse(_defaultPrice.text.trim()) ?? 0;
    final area = double.tryParse(_defaultArea.text.trim().replaceAll(',', '.')) ?? 20;
    final maxPeople = int.tryParse(_defaultMaxPeople.text.trim()) ?? 2;
    final prefix = _prefix.text.trim();
    if (rooms == null ||
        floors == null ||
        rooms <= 0 ||
        floors <= 0 ||
        floors > rooms ||
        rooms > 100 ||
        prefix.isEmpty) {
      return null;
    }
    try {
      return RoomGenerator.generate(
        totalRooms: rooms,
        totalFloors: floors,
        prefix: prefix,
        namingStyle: _namingStyle,
        defaultPrice: price < 0 ? 0 : price,
        defaultArea: area <= 0 ? 20 : area,
        defaultMaxPeople: maxPeople <= 0 ? 2 : maxPeople,
      );
    } catch (_) {
      return null;
    }
  }

  void _next() {
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      if (!_step1Key.currentState!.validate()) return;
      setState(() => _step = 1);
      return;
    }
    if (_step == 1) {
      if (!_step2Key.currentState!.validate()) return;
      if (_previewRooms() == null) {
        showSnack(context, 'Số tầng không thể lớn hơn số phòng.', error: true);
        return;
      }
      setState(() => _step = 2);
    }
  }

  Future<void> _skip() async {
    setState(() => _saving = true);
    await context.read<AuthProvider>().updateProfile({
      'onboardingCompleted': true,
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (widget.allowBack) Navigator.pop(context);
  }

  Future<void> _finish() async {
    FocusScope.of(context).unfocus();
    if (!_step3Key.currentState!.validate()) return;

    final specs = _previewRooms();
    if (specs == null || specs.isEmpty) {
      showSnack(context, 'Cấu hình phòng chưa hợp lệ.', error: true);
      return;
    }

    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final roomProvider = context.read<RoomProvider>();

    final profileOk = await auth.updateProfile({
      'houseName': _houseName.text.trim(),
      'address': _address.text.trim(),
      'latitude': _location?.latitude,
      'longitude': _location?.longitude,
      'electricPrice': int.parse(_electricPrice.text.trim()),
      'waterPrice': int.parse(_waterPrice.text.trim()),
      'waterBillingType': _waterBillingType,
      'serviceFee': int.parse(_serviceFee.text.trim()),
      'serviceFeeType': _serviceFeeType,
      'onboardingCompleted': true,
    });

    if (!mounted) return;
    if (!profileOk) {
      setState(() => _saving = false);
      showSnack(context, auth.error ?? 'Lưu thông tin trọ thất bại', error: true);
      return;
    }

    final batchErr = await roomProvider.addRoomsBatch(specs);
    if (!mounted) return;
    setState(() => _saving = false);
    if (batchErr != null) {
      showSnack(context, batchErr, error: true);
      return;
    }

    showSnack(context, 'Đã khởi tạo "${_houseName.text.trim()}" với ${specs.length} phòng!');
    if (widget.allowBack) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thiết lập nhà trọ'),
        automaticallyImplyLeading: widget.allowBack,
        actions: [
          if (!widget.allowBack)
            TextButton(
              onPressed: _saving ? null : _skip,
              child: const Text('Để sau'),
            ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Column(
            children: [
              _StepHeader(currentStep: _step),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: IndexedStack(
                    index: _step,
                    children: [
                      _buildStep1(scheme),
                      _buildStep2(scheme),
                      _buildStep3(scheme),
                    ],
                  ),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(ColorScheme scheme) {
    return Form(
      key: _step1Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Thông tin & Địa chỉ trọ',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tên trọ và địa chỉ rõ ràng giúp người thuê dễ tìm và đồng bộ hóa đơn.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _houseName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Tên nhà trọ *',
              hintText: 'VD: Nhà trọ Hòa Bình',
              prefixIcon: Icon(Icons.home_work_outlined),
            ),
            validator: Validators.houseName,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _address,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Địa chỉ chi tiết *',
              hintText: 'Số nhà, tên đường, phường/xã, quận/huyện, tỉnh/TP',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            validator: Validators.address,
          ),
          const SizedBox(height: 12),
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
                  label: Text(_locating ? 'Đang định vị...' : 'Lấy GPS từ máy'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickOnMap,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Chọn trên bản đồ'),
                ),
              ),
            ],
          ),
          if (_location != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline, size: 18, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Đã gắn tọa độ: ${_location!.latitude.toStringAsFixed(5)}, '
                      '${_location!.longitude.toStringAsFixed(5)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStep2(ColorScheme scheme) {
    final preview = _previewRooms();
    final byFloor = <int, List<GeneratedRoomSpec>>{};
    if (preview != null) {
      for (final r in preview) {
        byFloor.putIfAbsent(r.floor, () => []).add(r);
      }
    }

    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cấu hình tầng & Tạo phòng nhanh',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hệ thống sẽ tự chia đều số phòng theo tầng. Bạn vẫn có thể sửa từng phòng sau.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _totalRooms,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Tổng số phòng *',
                    hintText: 'VD: 4',
                  ),
                  validator: (v) => Validators.intRange(
                    v,
                    min: 1,
                    max: 100,
                    field: 'Tổng số phòng',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _totalFloors,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số tầng *',
                    hintText: 'VD: 2',
                  ),
                  validator: (v) => Validators.intRange(
                    v,
                    min: 1,
                    max: 30,
                    field: 'Số tầng',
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
                    labelText: 'Tiền tố phòng *',
                    hintText: 'VD: P, A, PH',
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
                  controller: _defaultPrice,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Giá phòng mặc định (đ/tháng) *',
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
                  controller: _defaultMaxPeople,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Tối đa (người)'),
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
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Xem trước sơ đồ phòng theo tầng',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  if (preview == null)
                    Text(
                      'Nhập số phòng ≥ số tầng (tối đa 100 phòng) để xem trước.',
                      style: TextStyle(color: scheme.error, fontSize: 13),
                    )
                  else
                    for (final entry in byFloor.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 4),
                        child: Text(
                          'Tầng ${entry.key} (${entry.value.length} phòng)',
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
                              label: Text('${r.name} • ${Formatters.vnd(r.price)}'),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3(ColorScheme scheme) {
    return Form(
      key: _step3Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Đơn giá Điện, Nước & Dịch vụ',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Chọn cách tính nước và phí dịch vụ phù hợp với khu trọ của bạn.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _electricPrice,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Đơn giá điện (đ/kWh) *',
              prefixIcon: Icon(Icons.bolt_outlined),
            ),
            validator: (v) => Validators.intRange(
              v,
              min: 0,
              max: 100000,
              field: 'Đơn giá điện',
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _waterBillingType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Cách tính tiền nước',
              prefixIcon: Icon(Icons.water_drop_outlined),
            ),
            items: WaterBillingType.all
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(WaterBillingType.label(t)),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _waterBillingType = v);
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _waterPrice,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText:
                  'Đơn giá nước (đ${WaterBillingType.unitSuffix(_waterBillingType)}) *',
              prefixIcon: const Icon(Icons.payments_outlined),
            ),
            validator: (v) => Validators.intRange(
              v,
              min: 0,
              max: 10000000,
              field: 'Đơn giá nước',
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _serviceFeeType,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Cách tính phí dịch vụ (rác, wifi, vệ sinh...)',
              prefixIcon: Icon(Icons.miscellaneous_services_outlined),
            ),
            items: ServiceBillingType.all
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(ServiceBillingType.label(t)),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _serviceFeeType = v);
            },
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _serviceFee,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText:
                  'Phí dịch vụ (đ${ServiceBillingType.unitSuffix(_serviceFeeType)}) *',
              prefixIcon: const Icon(Icons.receipt_long_outlined),
            ),
            validator: (v) => Validators.intRange(
              v,
              min: 0,
              max: 50000000,
              field: 'Phí dịch vụ',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          if (_step > 0) ...[
            OutlinedButton(
              onPressed: _saving ? null : () => setState(() => _step--),
              child: const Text('Quay lại'),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: LoadingButton(
              label: _step < 2 ? 'Tiếp tục' : 'Hoàn tất & Tạo phòng',
              icon: AppIcon.check,
              loading: _saving,
              onPressed: _step < 2 ? _next : _finish,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final int currentStep;
  const _StepHeader({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final labels = ['1. Nhà trọ', '2. Tầng & Phòng', '3. Dịch vụ'];
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= currentStep
                          ? scheme.primary
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          i == currentStep ? FontWeight.w800 : FontWeight.w500,
                      color: i <= currentStep
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (i < labels.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
