import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/house_map.dart';
import '../common/chat_screen.dart';
import '../common/invoice_detail_screen.dart';
import '../common/map_screen.dart';
import '../common/notifications_screen.dart';

/// Trang chu nguoi thue: phong dang o, hoa don can dong, chu tro, ban do.
class MyRoomScreen extends StatelessWidget {
  final VoidCallback onOpenInvoices;

  const MyRoomScreen({super.key, required this.onOpenInvoices});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user;
    final roomProvider = context.watch<RoomProvider>();
    final room = roomProvider.myRoom;
    final landlord = roomProvider.landlord;
    final invoices = context.watch<InvoiceProvider>().invoices;

    // Hoa don can thanh toan gan nhat.
    Invoice? due;
    for (final inv in invoices) {
      if (inv.status == InvoiceStatus.unpaid) {
        due = inv;
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(landlord?.houseName.isNotEmpty == true ? landlord!.houseName : 'Phòng của tôi'),
        actions: const [NotificationBell()],
      ),
      body: room == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Xin chào, ${me?.name ?? ''} 👋',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Phòng ${room.name}',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text('Tầng ${room.floor} • ${room.area.toStringAsFixed(1)} m² • '
                            '${Formatters.vnd(room.price)}/tháng'),
                        const SizedBox(height: 4),
                        Text('Chỉ số hiện tại: điện ${room.electricIndex} kWh • '
                            'nước ${room.waterIndex} m³'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // The hoa don can dong.
                Card(
                  child: ListTile(
                    leading: Icon(
                      due == null ? Icons.check_circle : Icons.warning_amber_rounded,
                      color: due == null ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                      size: 36,
                    ),
                    title: Text(due == null
                        ? 'Bạn không còn hóa đơn nào cần thanh toán'
                        : '${Formatters.monthLabel(due.month)}: ${Formatters.vnd(due.total)}'),
                    subtitle: due == null
                        ? null
                        : Text('Hạn đóng ${Formatters.date(due.dueDate)} - bấm để xem chi tiết'),
                    onTap: due == null
                        ? onOpenInvoices
                        : () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => InvoiceDetailScreen(invoiceId: due!.id),
                            )),
                  ),
                ),
                if (landlord != null) ...[
                  const SectionTitle('Chủ trọ'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.home_work_outlined)),
                          title: Text(landlord.name),
                          subtitle: Text(landlord.phone),
                          trailing: IconButton.filledTonal(
                            tooltip: 'Nhắn tin',
                            icon: const Icon(Icons.chat_outlined),
                            onPressed: me == null
                                ? null
                                : () => Navigator.of(context).push(MaterialPageRoute(
                                      builder: (_) => ChatScreen(
                                        landlordId: landlord.uid,
                                        tenantId: me.uid,
                                        partnerName: landlord.name,
                                      ),
                                    )),
                          ),
                        ),
                        const Divider(height: 1),
                        InfoTile(
                          icon: Icons.bolt,
                          text: 'Điện ${Formatters.vnd(landlord.electricPrice)}/kWh • '
                              'Nước ${Formatters.vnd(landlord.waterPrice)}/m³',
                        ),
                        InfoTile(
                          icon: Icons.wifi,
                          text: 'Phí dịch vụ ${Formatters.vnd(landlord.serviceFee)}/tháng',
                        ),
                        if (landlord.address.isNotEmpty)
                          InfoTile(icon: Icons.place_outlined, text: landlord.address),
                      ],
                    ),
                  ),
                  if (landlord.hasLocation) ...[
                    const SectionTitle('Vị trí nhà trọ'),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          SizedBox(
                            height: 200,
                            child: HouseMap(
                              center: LatLng(landlord.latitude!, landlord.longitude!),
                              marker: LatLng(landlord.latitude!, landlord.longitude!),
                            ),
                          ),
                          ListTile(
                            leading: const Icon(Icons.fullscreen),
                            title: const Text('Xem bản đồ lớn'),
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => MapViewScreen(
                                title: landlord.houseName,
                                address: landlord.address,
                                latitude: landlord.latitude!,
                                longitude: landlord.longitude!,
                              ),
                            )),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
    );
  }
}

/// Dong thong tin nho co icon.
class InfoTile extends StatelessWidget {
  final IconData icon;
  final String text;

  const InfoTile({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return ListTile(dense: true, leading: Icon(icon, size: 20), title: Text(text));
  }
}
