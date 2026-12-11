import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/issue_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/issue_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../tenant/report_issue_screen.dart';
import 'notifications_screen.dart';

class IssueListScreen extends StatelessWidget {
  const IssueListScreen({super.key});

  Color _priorityColor(String p) {
    switch (p) {
      case IssuePriority.high:
        return const Color(0xFFDC2626);
      case IssuePriority.medium:
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF64748B);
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
              icon: const AppSvgIcon(AppIcon.plus, color: Colors.white, size: 18),
              label: const Text('Báo sự cố'),
            ),
      body: ResponsiveCenter(
        maxWidth: 920,
        child: Column(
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
                          icon: AppIcon.issue,
                          message: isLandlord
                              ? 'Chưa có sự cố nào được báo'
                              : 'Bạn chưa gửi sự cố nào.\nPhòng có hỏng hóc? Bấm "Báo sự cố".',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                          itemCount: issues.length,
                          itemBuilder: (context, index) {
                            final issue = issues[index];
                            final pColor = _priorityColor(issue.priority);
                            return Card(
                              child: ListTile(
                                onTap: () => _showDetail(context, issue, isLandlord),
                                leading: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: pColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: AppSvgIcon(AppIcon.alert, color: pColor, size: 20),
                                ),
                                title: Text(
                                  issue.title,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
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
      ),
    );
  }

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
  late String _status;
  late final TextEditingController _noteCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.issue.status;
    _noteCtrl = TextEditingController(text: widget.issue.landlordNote);
  }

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
      showSnack(context, 'Đã cập nhật trạng thái sự cố');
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
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              issue.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Phòng ${issue.roomName} • ${issue.tenantName} • ${IssuePriority.label(issue.priority)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Text(issue.description),
            if (issue.imageBase64List.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final b64 in issue.imageBase64List)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        base64Decode(b64),
                        width: 110,
                        height: 110,
                        fit: BoxFit.cover,
                      ),
                    ),
                ],
              ),
            ],
            const Divider(height: 24),
            if (widget.isLandlord) ...[
              const Text('Cập nhật xử lý', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  for (final s in IssueStatus.all)
                    ButtonSegment(value: s, label: Text(IssueStatus.label(s))),
                ],
                selected: {_status},
                onSelectionChanged: (v) => setState(() => _status = v.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phản hồi cho người thuê',
                  hintText: 'VD: Thợ sẽ qua sửa lúc 14h chiều nay',
                ),
              ),
              const SizedBox(height: 16),
              LoadingButton(
                label: 'Lưu cập nhật',
                icon: AppIcon.check,
                loading: _saving,
                onPressed: _save,
              ),
            ] else ...[
              InfoRow(label: 'Trạng thái', value: IssueStatus.label(issue.status), bold: true),
              if (issue.landlordNote.isNotEmpty)
                InfoRow(label: 'Phản hồi của chủ trọ', value: issue.landlordNote),
            ],
          ],
        ),
      ),
    );
  }
}
