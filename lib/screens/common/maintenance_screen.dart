import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/maintenance_record.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cashflow_provider.dart';
import '../../providers/maintenance_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

/// Mục bảo trì trọ: chủ trọ đăng kế hoạch/chi phí bảo trì, người thuê theo dõi lịch bảo trì.
class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  Future<void> _openEditor(
    BuildContext context, {
    MaintenanceRecord? editing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(text: editing?.title ?? '');
    final desc = TextEditingController(text: editing?.description ?? '');
    final cost = TextEditingController(text: '${editing?.cost ?? 0}');
    final rooms = context.read<RoomProvider>().rooms;

    String? selectedRoomId = editing?.roomId;
    var status = editing?.status ?? MaintenanceStatus.scheduled;
    var scheduledDate = editing?.scheduledDate ?? DateTime.now();
    var notifyTenants = editing?.notifyTenants ?? true;
    final hasSyncedExpense = editing != null &&
        context
            .read<CashflowProvider>()
            .entries
            .any((e) => e.id == 'maint_${editing.id}');
    var recordExpense = editing != null ? hasSyncedExpense : false;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    editing == null ? 'Đăng thông tin bảo trì' : 'Cập nhật bảo trì',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: 'Hạng mục bảo trì *',
                      hintText: 'VD: Vệ sinh bồn nước, Bảo dưỡng điều hòa...',
                    ),
                    validator: (v) => Validators.required(v, field: 'Hạng mục'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: selectedRoomId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Phạm vi'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Toàn khu trọ'),
                      ),
                      for (final r in rooms)
                        DropdownMenuItem<String?>(
                          value: r.id,
                          child: Text('Phòng ${r.name} (Tầng ${r.floor})'),
                        ),
                    ],
                    onChanged: (v) => setModalState(() => selectedRoomId = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Trạng thái'),
                          items: MaintenanceStatus.all
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(MaintenanceStatus.label(s)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => status = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: cost,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Chi phí (đ)',
                          ),
                          validator: (v) => Validators.intRange(
                            v,
                            min: 0,
                            max: 1000000000,
                            field: 'Chi phí',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Ngày thực hiện'),
                    subtitle: Text(Formatters.date(scheduledDate)),
                    trailing: const Text('Chọn ngày'),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: scheduledDate,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setModalState(() => scheduledDate = picked);
                      }
                    },
                  ),
                  TextFormField(
                    controller: desc,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Mô tả chi tiết'),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Ghi nhận chi phí vào sổ Thu – Chi'),
                    value: recordExpense,
                    onChanged: (v) => setModalState(() => recordExpense = v),
                  ),
                  if (editing == null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Gửi thông báo cho người thuê'),
                      value: notifyTenants,
                      onChanged: (v) => setModalState(() => notifyTenants = v),
                    ),
                  const SizedBox(height: 12),
                  LoadingButton(
                    label: 'Lưu thông tin bảo trì',
                    icon: AppIcon.check,
                    loading: saving,
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      setModalState(() => saving = true);
                      final uid = ctx.read<AuthProvider>().user!.uid;
                      final roomProv = ctx.read<RoomProvider>();
                      Room? targetRoom;
                      if (selectedRoomId != null) {
                        for (final r in roomProv.rooms) {
                          if (r.id == selectedRoomId) {
                            targetRoom = r;
                            break;
                          }
                        }
                      }
                      final now = DateTime.now();
                      final parsedCost = int.parse(cost.text.trim());
                      final record = MaintenanceRecord(
                        id: editing?.id ?? '',
                        landlordId: uid,
                        roomId: targetRoom?.id,
                        roomName: targetRoom?.name ?? '',
                        title: title.text.trim(),
                        description: desc.text.trim(),
                        cost: parsedCost,
                        status: status,
                        notifyTenants: notifyTenants,
                        scheduledDate: scheduledDate,
                        completedDate: status == MaintenanceStatus.completed
                            ? (editing?.completedDate ?? now)
                            : null,
                        createdAt: editing?.createdAt ?? now,
                        updatedAt: now,
                      );
                      final tenantIds = targetRoom != null
                          ? targetRoom.effectiveTenantIds
                          : roomProv.allOccupiedTenantIds;

                      final err = await ctx.read<MaintenanceProvider>().save(
                            record: record,
                            recordExpense: recordExpense && parsedCost > 0,
                            tenantIdsToNotify: tenantIds,
                          );
                      if (!ctx.mounted) return;
                      setModalState(() => saving = false);
                      if (err == null) {
                        Navigator.pop(ctx);
                        showSnack(context, 'Đã lưu thông tin bảo trì.');
                      } else {
                        showSnack(ctx, err, error: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case MaintenanceStatus.completed:
        return const Color(0xFF15803D);
      case MaintenanceStatus.inProgress:
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF2563EB);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLandlord = context.watch<AuthProvider>().user?.isLandlord ?? false;
    final records = context.watch<MaintenanceProvider>().records;

    return Scaffold(
      appBar: AppBar(title: const Text('Bảo trì nhà trọ')),
      floatingActionButton: isLandlord
          ? FloatingActionButton.extended(
              onPressed: () => _openEditor(context),
              icon: const Icon(Icons.build_outlined),
              label: const Text('Đăng bảo trì'),
            )
          : null,
      body: ResponsiveCenter(
        maxWidth: 900,
        child: records.isEmpty
            ? EmptyView(
                icon: AppIcon.issue,
                message: isLandlord
                    ? 'Chưa có lịch sử bảo trì.\nBấm "Đăng bảo trì" để ghi nhận & thông báo.'
                    : 'Chưa có thông báo bảo trì nào từ chủ trọ.',
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                itemCount: records.length,
                itemBuilder: (context, idx) {
                  final r = records[idx];
                  final color = _statusColor(r.status);
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.14),
                        child: Icon(Icons.build_circle_outlined, color: color),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              r.title,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          StatusChip(
                            label: MaintenanceStatus.label(r.status),
                            color: color,
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${r.scopeLabel} • Ngày ${Formatters.date(r.scheduledDate)}'
                              '${isLandlord && r.cost > 0 ? ' • ${Formatters.vnd(r.cost)}' : ''}',
                            ),
                            if (r.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(r.description),
                            ],
                          ],
                        ),
                      ),
                      onTap: isLandlord
                          ? () => _openEditor(context, editing: r)
                          : null,
                      trailing: isLandlord
                          ? IconButton(
                              tooltip: 'Xóa',
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () async {
                                final ok = await confirmDialog(
                                  context,
                                  title: 'Xóa bảo trì',
                                  message: 'Xóa mục bảo trì "${r.title}"?',
                                );
                                if (ok && context.mounted) {
                                  await context
                                      .read<MaintenanceProvider>()
                                      .delete(r.id);
                                }
                              },
                            )
                          : null,
                    ),
                  );
                },
              ),
      ),
    );
  }
}
