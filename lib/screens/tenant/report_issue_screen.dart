import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/issue_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _priority = IssuePriority.medium;
  String? _selectedRoomId;
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().user;
    final isLandlord = user?.isLandlord ?? false;
    final roomProv = context.read<RoomProvider>();

    setState(() => _saving = true);
    String? error;
    if (isLandlord) {
      Room? selectedRoom;
      if (_selectedRoomId != null) {
        for (final r in roomProv.rooms) {
          if (r.id == _selectedRoomId) {
            selectedRoom = r;
            break;
          }
        }
      }
      error = await context.read<IssueProvider>().createLandlordIssue(
            room: selectedRoom,
            title: _titleCtrl.text,
            description: _descCtrl.text,
            priority: _priority,
          );
    } else {
      final room = roomProv.myRoom;
      if (room == null) {
        setState(() => _saving = false);
        showSnack(context, 'Chưa tải được thông tin phòng', error: true);
        return;
      }
      error = await context.read<IssueProvider>().createIssue(
            room: room,
            title: _titleCtrl.text,
            description: _descCtrl.text,
            priority: _priority,
          );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      showSnack(
        context,
        isLandlord ? 'Đã ghi nhận sự cố mới' : 'Đã gửi báo cáo sự cố cho chủ trọ',
      );
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLandlord = context.watch<AuthProvider>().user?.isLandlord ?? false;
    final rooms = context.watch<RoomProvider>().rooms;
    return Scaffold(
      appBar: AppBar(title: Text(isLandlord ? 'Thêm sự cố / sửa chữa' : 'Báo sự cố phòng')),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (isLandlord) ...[
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedRoomId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Phạm vi / Phòng',
                      prefixIcon: Icon(Icons.meeting_room_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Khu vực chung (toàn khu trọ)'),
                      ),
                      for (final r in rooms)
                        DropdownMenuItem<String?>(
                          value: r.id,
                          child: Text('Phòng ${r.name} (Tầng ${r.floor})'),
                        ),
                    ],
                    onChanged: (v) => setState(() => _selectedRoomId = v),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề sự cố',
                    hintText: 'VD: Vòi nước bị rò rỉ',
                    prefixIcon: Padding(
                      padding: EdgeInsets.all(12),
                      child: AppSvgIcon(AppIcon.issue, size: 20),
                    ),
                  ),
                  validator: (v) => Validators.required(v, field: 'Tiêu đề'),
                ),
                const SizedBox(height: 14),
                const Text('Mức độ ưu tiên', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    for (final p in IssuePriority.all)
                      ButtonSegment(value: p, label: Text(IssuePriority.label(p))),
                  ],
                  selected: {_priority},
                  onSelectionChanged: (s) => setState(() => _priority = s.first),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả chi tiết lỗi cần xử lý',
                    hintText: 'Mô tả vị trí, tình trạng hư hỏng và thời gian bạn có thể tiếp nhận sửa chữa...',
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => Validators.required(v, field: 'Mô tả chi tiết'),
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: 'Gửi báo cáo sự cố',
                  icon: AppIcon.check,
                  loading: _saving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
