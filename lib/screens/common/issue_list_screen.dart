import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/issue_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/issue_provider.dart';
import '../../widgets/common_widgets.dart';
import '../tenant/report_issue_screen.dart';
import 'notifications_screen.dart';

/// Danh sach su co.
/// - Chu tro: xem su co cua tat ca phong, cap nhat trang thai xu ly.
/// - Nguoi thue: xem su co minh da gui, gui su co moi.
class IssueListScreen extends StatelessWidget {
  const IssueListScreen({super.key});

  Color _priorityColor(String p) {
    switch (p) {
      case IssuePriority.high:
        return const Color(0xFFC62828);
      case IssuePriority.medium:
        return const Color(0xFFEF6C00);
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IssueProvider>();
    final isLandlord = context.select<AuthProvider, bool>((a) => a.user?.isLandlord ?? false);
    final issues = provider.filteredIssues;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sự cố & sửa chữa'),
        actions: const [NotificationBell()],
      ),
      floatingActionButton: isLandlord
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReportIssueScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Báo sự cố'),
            ),
      body: Column(
        children: [
          FilterChipsBar(
            values: IssueStatus.all,
            selected: provider.statusFilter,
            labelOf: IssueStatus.label,
            onSelected: provider.setStatusFilter,
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : issues.isEmpty
                    ? EmptyView(
                        icon: Icons.handyman_outlined,
                        message: isLandlord
                            ? 'Chưa có sự cố nào được báo'
                            : 'Bạn chưa gửi sự cố nào.\nPhòng có hỏng hóc? Bấm "Báo sự cố".',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                        itemCount: issues.length,
                        itemBuilder: (context, index) {
                          final issue = issues[index];
                          return Card(
                            child: ListTile(
                              onTap: () => _showDetail(context, issue, isLandlord),
                              leading: Icon(
                                Icons.report_problem_outlined,
                                color: _priorityColor(issue.priority),
                              ),
                              title: Text(issue.title,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                'Phòng ${issue.roomName} • ${IssuePriority.label(issue.priority)}'
                                '\n${Formatters.dateTime(issue.createdAt)}',
                              ),
                              isThreeLine: true,
                              trailing: StatusChip(
                                label: IssueStatus.label(issue.status),
                                color: statusColor(issue.status),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  /// Bottom sheet chi tiet su co; chu tro co the doi trang thai.
  void _showDetail(BuildContext context, IssueReport issue, bool isLandlord) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<IssueProvider>(),
        child: _IssueDetailSheet(issue: issue, isLandlord: isLandlord),
      ),
    );
  }
}

class _IssueDetailSheet extends StatefulWidget {
  final IssueReport issue;
  final bool isLandlord;

  const _IssueDetailSheet({required this.issue, required this.isLandlord});

  @override
  State<_IssueDetailSheet> createState() => _IssueDetailSheetState();
}

class _IssueDetailSheetState extends State<_IssueDetailSheet> {
  late String _status = widget.issue.status;
  late final TextEditingController _noteCtrl =
      TextEditingController(text: widget.issue.landlordNote);
  bool _saving = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final error = await context
        .read<IssueProvider>()
        .updateStatus(widget.issue, _status, _noteCtrl.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.issue;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(issue.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            InfoRow(label: 'Phòng', value: issue.roomName),
            InfoRow(label: 'Người báo', value: issue.tenantName),
            InfoRow(label: 'Mức độ', value: IssuePriority.label(issue.priority)),
            InfoRow(label: 'Thời gian', value: Formatters.dateTime(issue.createdAt)),
            const SizedBox(height: 8),
            Text(issue.description.isEmpty ? '(Không có mô tả)' : issue.description),
            const Divider(height: 28),
            if (!widget.isLandlord) ...[
              InfoRow(label: 'Trạng thái', value: IssueStatus.label(issue.status)),
              if (issue.landlordNote.isNotEmpty)
                InfoRow(label: 'Chủ trọ phản hồi', value: issue.landlordNote),
            ] else ...[
              const Text('Cập nhật trạng thái', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  for (final s in IssueStatus.all)
                    ButtonSegment(value: s, label: Text(IssueStatus.label(s))),
                ],
                selected: {_status},
                onSelectionChanged: (s) => setState(() => _status = s.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phản hồi cho người thuê (tùy chọn)',
                  hintText: 'VD: Thợ sẽ đến sửa lúc 9h sáng mai',
                ),
              ),
              const SizedBox(height: 16),
              LoadingButton(label: 'Lưu cập nhật', loading: _saving, onPressed: _save),
            ],
          ],
        ),
      ),
    );
  }
}
