import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/issue_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/common_widgets.dart';

/// Nguoi thue gui phieu bao su co / hong hoc cho chu tro.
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
  bool _sending = false;

  /// Goi y nhanh cac su co hay gap.
  static const _suggestions = [
    'Hỏng bóng đèn',
    'Vòi nước rò rỉ',
    'Điều hòa không mát',
    'Mất mạng wifi',
    'Hỏng khóa cửa',
    'Tắc bồn cầu',
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final room = context.read<RoomProvider>().myRoom;
    if (room == null) {
      showSnack(context, 'Không tìm thấy phòng của bạn', error: true);
      return;
    }
    setState(() => _sending = true);
    final error = await context.read<IssueProvider>().createIssue(
          room: room,
          title: _titleCtrl.text,
          description: _descCtrl.text,
          priority: _priority,
        );
    if (!mounted) return;
    setState(() => _sending = false);
    if (error == null) {
      showSnack(context, 'Đã gửi sự cố cho chủ trọ');
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Báo sự cố')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in _suggestions)
                    ActionChip(
                      label: Text(s),
                      onPressed: () => setState(() => _titleCtrl.text = s),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Tiêu đề'),
                validator: (v) => Validators.required(v, field: 'Tiêu đề'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Mô tả chi tiết',
                  hintText: 'Vị trí, tình trạng, thời gian bạn có ở nhà...',
                ),
              ),
              const SizedBox(height: 16),
              const Text('Mức độ', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  for (final p in IssuePriority.all)
                    ButtonSegment(value: p, label: Text(IssuePriority.label(p))),
                ],
                selected: {_priority},
                onSelectionChanged: (s) => setState(() => _priority = s.first),
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: 'Gửi cho chủ trọ',
                icon: Icons.send,
                loading: _sending,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
