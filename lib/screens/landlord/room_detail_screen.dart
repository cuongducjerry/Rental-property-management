import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/common_widgets.dart';
import '../common/chat_screen.dart';
import '../common/invoice_detail_screen.dart';
import 'invoice_form_screen.dart';
import 'room_form_screen.dart';

/// Chi tiet phong (chu tro): thong tin, ma moi, nguoi thue, lich su hoa don.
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

  Future<void> _checkout(BuildContext context, Room room) async {
    final provider = context.read<RoomProvider>();
    final ok = await confirmDialog(
      context,
      title: 'Trả phòng',
      message: 'Xác nhận ${room.tenantName} trả phòng ${room.name}?\n'
          'Hãy đảm bảo đã thu đủ tiền các hóa đơn. Mã mời sẽ được đổi mới.',
      confirmText: 'Trả phòng',
      destructive: true,
    );
    if (!ok) return;
    final error = await provider.checkoutTenant(room);
    if (!context.mounted) return;
    showSnack(context, error ?? 'Đã làm thủ tục trả phòng', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final room = context.select<RoomProvider, Room?>((p) => p.roomById(roomId));
    final invoices = context.watch<InvoiceProvider>().invoicesOfRoom(roomId);
    final landlordId = context.select<AuthProvider, String?>((a) => a.uid);

    if (room == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyView(icon: Icons.meeting_room_outlined, message: 'Phòng không tồn tại'),
      );
    }

    final thisMonth = Formatters.monthKey(DateTime.now());
    final hasInvoiceThisMonth = invoices.any((i) => i.month == thisMonth);

    return Scaffold(
      appBar: AppBar(
        title: Text('Phòng ${room.name}'),
        actions: [
          IconButton(
            tooltip: 'Sửa',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => RoomFormScreen(room: room)),
            ),
          ),
          if (!room.isOccupied)
            IconButton(
              tooltip: 'Xóa',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, room),
            ),
        ],
      ),
      floatingActionButton: room.isOccupied
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => InvoiceFormScreen(room: room)),
              ),
              icon: const Icon(Icons.post_add),
              label: Text(hasInvoiceThisMonth ? 'Lập hóa đơn' : 'Lập hóa đơn tháng này'),
            )
          : null,
      body: ListView(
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
                                fontWeight: FontWeight.bold,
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
                  InfoRow(label: 'Số người tối đa', value: '${room.maxPeople}'),
                  InfoRow(label: 'Chỉ số điện hiện tại', value: '${room.electricIndex} kWh'),
                  InfoRow(label: 'Chỉ số nước hiện tại', value: '${room.waterIndex} m³'),
                  if (room.note.isNotEmpty) InfoRow(label: 'Ghi chú', value: room.note),
                ],
              ),
            ),
          ),
          const SectionTitle('Người thuê'),
          if (room.isOccupied)
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(room.tenantName ?? ''),
                    subtitle: Text(room.tenantPhone ?? ''),
                    trailing: IconButton(
                      tooltip: 'Nhắn tin',
                      icon: const Icon(Icons.chat_outlined),
                      onPressed: landlordId == null
                          ? null
                          : () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  landlordId: landlordId,
                                  tenantId: room.tenantId!,
                                  partnerName: room.tenantName ?? 'Người thuê',
                                ),
                              )),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Làm thủ tục trả phòng'),
                    textColor: Theme.of(context).colorScheme.error,
                    iconColor: Theme.of(context).colorScheme.error,
                    onTap: () => _checkout(context, room),
                  ),
                ],
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Gửi mã này cho người thuê. Họ đăng ký tài khoản, '
                      'nhập mã để vào phòng.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    SelectableText(
                      room.inviteCode,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            letterSpacing: 6,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: room.inviteCode));
                            if (context.mounted) showSnack(context, 'Đã sao chép mã phòng');
                          },
                          icon: const Icon(Icons.copy),
                          label: const Text('Sao chép'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final error = await context
                                .read<RoomProvider>()
                                .regenerateInviteCode(room);
                            if (context.mounted) {
                              showSnack(context, error ?? 'Đã tạo mã mới', error: error != null);
                            }
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Đổi mã'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          SectionTitle('Lịch sử hóa đơn (${invoices.length})'),
          if (invoices.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Chưa có hóa đơn nào', textAlign: TextAlign.center),
            )
          else
            for (final inv in invoices)
              Card(
                child: ListTile(
                  title: Text(Formatters.monthLabel(inv.month)),
                  subtitle: Text('${inv.tenantName} • ${Formatters.vnd(inv.total)}'),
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
    );
  }
}
