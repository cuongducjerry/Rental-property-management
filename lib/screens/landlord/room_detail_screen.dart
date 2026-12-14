import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/contract_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../common/chat_screen.dart';
import '../common/contract_detail_screen.dart';
import '../common/invoice_detail_screen.dart';
import '../common/residents_screen.dart';
import 'invoice_form_screen.dart';
import 'room_form_screen.dart';

class RoomDetailScreen extends StatelessWidget {
  final String roomId;

  const RoomDetailScreen({super.key, required this.roomId});

  Future<void> _delete(BuildContext context, Room room) async {
    final provider = context.read<RoomProvider>();
    final navigator = Navigator.of(context);
    final ok = await confirmDialog(
      context,
      title: 'Xóa phòng ${room.name}?',
      message: 'Thao tác này không thể hoàn tác.',
      confirmText: 'Xóa',
      destructive: true,
    );
    if (!ok) return;
    final error = await provider.deleteRoom(room);
    if (!context.mounted) return;
    if (error == null) {
      showSnack(context, 'Đã xóa phòng ${room.name}');
      navigator.pop();
    } else {
      showSnack(context, error, error: true);
    }
  }

  Future<void> _checkout(
    BuildContext context,
    Room room, {
    RoomTenantInfo? specific,
  }) async {
    final invoices = context.read<InvoiceProvider>();
    if (specific == null && invoices.hasPendingPaymentForRoom(room.id)) {
      showSnack(
        context,
        'Phòng còn hóa đơn đang chờ xác nhận thanh toán. Hãy xử lý trước khi trả phòng.',
        error: true,
      );
      return;
    }
    final debt = specific == null ? invoices.unpaidTotalForRoom(room.id) : 0;
    final debtMsg = debt > 0
        ? '\nCẢNH BÁO: Phòng còn ${Formatters.vnd(debt)} hóa đơn chưa thu!'
        : '';

    final provider = context.read<RoomProvider>();
    final targetName = specific?.name ?? room.tenantName ?? 'người thuê';
    final ok = await confirmDialog(
      context,
      title: specific == null ? 'Trả toàn bộ phòng ${room.name}' : 'Rời phòng ${room.name}',
      message: specific == null
          ? 'Xác nhận trả toàn bộ phòng? Hợp đồng sẽ đóng và mã mời được đổi mới.$debtMsg'
          : 'Xác nhận $targetName rời phòng ${room.name}?',
      confirmText: 'Xác nhận',
      destructive: true,
    );
    if (!ok) return;
    final error = await provider.checkoutTenant(
      room,
      specificTenantId: specific?.uid,
    );
    if (!context.mounted) return;
    showSnack(context, error ?? 'Đã cập nhật trả phòng', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final room = context.select<RoomProvider, Room?>((p) => p.roomById(roomId));
    final invoices = context.watch<InvoiceProvider>().invoicesOfRoom(roomId);
    final contracts = context.watch<ContractProvider>();
    final landlordId = context.select<AuthProvider, String?>((a) => a.uid);

    if (room == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyView(icon: AppIcon.room, message: 'Phòng không tồn tại'),
      );
    }

    final thisMonth = Formatters.monthKey(DateTime.now());
    final hasInvoiceThisMonth = invoices.any((i) => i.month == thisMonth);
    final activeContract = contracts.activeContractForRoom(room.id);
    final residentCount = contracts.residentsForRoom(room.id).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Phòng ${room.name}'),
        actions: [
          IconButton(
            tooltip: 'Sửa',
            icon: const AppSvgIcon(AppIcon.edit, size: 20),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => RoomFormScreen(room: room)),
            ),
          ),
          if (!room.isOccupied)
            IconButton(
              tooltip: 'Xóa',
              icon: const AppSvgIcon(AppIcon.trash, size: 20),
              onPressed: () => _delete(context, room),
            ),
        ],
      ),
      floatingActionButton: room.isOccupied
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => InvoiceFormScreen(room: room)),
              ),
              icon: const AppSvgIcon(AppIcon.plus, color: Colors.white, size: 18),
              label: Text(hasInvoiceThisMonth ? 'Lập hóa đơn' : 'Lập hóa đơn tháng này'),
            )
          : null,
      body: ResponsiveCenter(
        maxWidth: 820,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            Formatters.vnd(room.price),
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                        ),
                        StatusChip(
                          label: RoomStatus.label(room.status),
                          color: statusColor(room.status),
                        ),
                      ],
                    ),
                    const Divider(),
                    InfoRow(label: 'Tầng', value: '${room.floor}'),
                    InfoRow(label: 'Diện tích', value: '${room.area.toStringAsFixed(1)} m²'),
                    InfoRow(label: 'Số người đang ở', value: '${room.occupiedSlots}/${room.maxPeople}'),
                    InfoRow(label: 'Chỉ số điện hiện tại', value: '${room.electricIndex} kWh'),
                    if (room.effectiveWaterBillingType(context.read<AuthProvider>().user) ==
                        WaterBillingType.meter)
                      InfoRow(label: 'Chỉ số nước hiện tại', value: '${room.waterIndex} m³'),
                    InfoRow(
                      label: 'Đơn giá điện${room.electricPrice != null ? ' (riêng)' : ''}',
                      value: '${Formatters.vnd(room.effectiveElectricPrice(context.read<AuthProvider>().user))}/kWh',
                    ),
                    InfoRow(
                      label: 'Đơn giá nước${room.waterPrice != null || room.waterBillingType != null ? ' (riêng)' : ''}',
                      value: '${Formatters.vnd(room.effectiveWaterPrice(context.read<AuthProvider>().user))}'
                          '${WaterBillingType.unitSuffix(room.effectiveWaterBillingType(context.read<AuthProvider>().user))}',
                    ),
                    InfoRow(
                      label: 'Phí dịch vụ${room.serviceFee != null || room.serviceFeeType != null ? ' (riêng)' : ''}',
                      value: '${Formatters.vnd(room.effectiveServiceFee(context.read<AuthProvider>().user))}'
                          '${ServiceBillingType.unitSuffix(room.effectiveServiceFeeType(context.read<AuthProvider>().user))}',
                    ),
                    if (room.note.isNotEmpty) InfoRow(label: 'Ghi chú', value: room.note),
                  ],
                ),
              ),
            ),
            const SectionTitle('Người thuê & Hợp đồng'),
            if (room.isOccupied)
              Card(
                child: Column(
                  children: [
                    for (final tenant in room.effectiveTenants) ...[
                      ListTile(
                        leading: const CircleAvatar(child: AppSvgIcon(AppIcon.profile, size: 20)),
                        title: Text(
                          tenant.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(tenant.phone),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Nhắn tin',
                              icon: const AppSvgIcon(AppIcon.chat),
                              onPressed: landlordId == null
                                  ? null
                                  : () => Navigator.of(context).push(MaterialPageRoute(
                                        builder: (_) => ChatScreen(
                                          landlordId: landlordId,
                                          tenantId: tenant.uid,
                                          partnerName: tenant.name,
                                        ),
                                      )),
                            ),
                            if (room.occupiedSlots > 1)
                              IconButton(
                                tooltip: 'Cho thành viên này rời phòng',
                                icon: AppSvgIcon(
                                  AppIcon.logout,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                                onPressed: () => _checkout(context, room, specific: tenant),
                              ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                    ListTile(
                      leading: const AppSvgIcon(AppIcon.contract),
                      title: const Text('Hợp đồng thuê phòng'),
                      subtitle: Text(
                        activeContract == null
                            ? 'Chưa có hợp đồng — bấm để tạo'
                            : 'Hạn đến ${Formatters.date(activeContract.endDate)} • Cọc ${Formatters.vnd(activeContract.depositAmount)}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ContractDetailScreen(room: room)),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const AppSvgIcon(AppIcon.residents),
                      title: const Text('Danh sách cư dân / CCCD'),
                      subtitle: Text('Đã khai báo $residentCount/${room.maxPeople} người'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ResidentsScreen(room: room)),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: AppSvgIcon(AppIcon.logout, color: Theme.of(context).colorScheme.error),
                      title: const Text('Làm thủ tục trả toàn bộ phòng'),
                      textColor: Theme.of(context).colorScheme.error,
                      onTap: () => _checkout(context, room),
                    ),
                  ],
                ),
              ),
            if (room.hasVacancy)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        room.isOccupied
                            ? 'Phòng còn nhận thêm ${room.maxPeople - room.occupiedSlots} người. Gửi mã mời:'
                            : 'Gửi mã mời dưới đây để người thuê tự vào phòng:',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: SelectableText(
                          room.inviteCode,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: room.inviteCode));
                              showSnack(context, 'Đã sao chép mã ${room.inviteCode}');
                            },
                            icon: const AppSvgIcon(AppIcon.copy, size: 18),
                            label: const Text('Sao chép'),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () =>
                                context.read<RoomProvider>().regenerateInviteCode(room),
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Đổi mã'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SectionTitle('Lịch sử hóa đơn'),
            if (invoices.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: Text('Chưa có hóa đơn nào')),
                ),
              )
            else
              for (final inv in invoices)
                Card(
                  child: ListTile(
                    leading: AppSvgIcon(AppIcon.invoice, color: statusColor(inv.status)),
                    title: Text(
                      Formatters.monthLabel(inv.month),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(Formatters.vnd(inv.total)),
                    trailing: StatusChip(
                      label: InvoiceStatus.label(inv.status),
                      color: statusColor(inv.status),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoiceId: inv.id)),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
