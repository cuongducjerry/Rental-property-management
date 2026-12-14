import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/invoice.dart';
import '../../providers/auth_provider.dart';
import '../../providers/contract_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/house_map.dart';
import '../../widgets/responsive_layout.dart';
import '../common/chat_screen.dart';
import '../common/contract_detail_screen.dart';
import '../common/house_rules_screen.dart';
import '../common/invoice_detail_screen.dart';
import '../common/maintenance_screen.dart';
import '../common/map_screen.dart';
import '../common/notifications_screen.dart';
import '../common/residents_screen.dart';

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
    final contracts = context.watch<ContractProvider>();
    final scheme = Theme.of(context).colorScheme;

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
          : ResponsiveCenter(
              maxWidth: 860,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.primary, scheme.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Xin chào, ${me?.name ?? ''}',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Phòng ${room.name}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tầng ${room.floor} • ${room.area.toStringAsFixed(1)} m² • '
                          '${Formatters.vnd(room.price)}/tháng',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.92)),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          room.effectiveWaterBillingType(landlord) ==
                                  WaterBillingType.meter
                              ? 'Chỉ số hiện tại: Điện ${room.electricIndex} kWh • Nước ${room.waterIndex} m³'
                              : 'Chỉ số điện hiện tại: ${room.electricIndex} kWh',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (due == null ? const Color(0xFF15803D) : const Color(0xFFDC2626))
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: AppSvgIcon(
                          due == null ? AppIcon.check : AppIcon.invoice,
                          color: due == null ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                        ),
                      ),
                      title: Text(
                        due == null
                            ? 'Bạn không còn hóa đơn nào cần thanh toán'
                            : '${Formatters.monthLabel(due.month)}: ${Formatters.vnd(due.total)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: due == null
                          ? null
                          : Text('Hạn đóng ${Formatters.date(due.dueDate)} — bấm để xem VietQR'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: due == null
                          ? onOpenInvoices
                          : () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => InvoiceDetailScreen(invoiceId: due!.id),
                              )),
                    ),
                  ),
                  const SectionTitle('Hợp đồng & Cư dân'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const AppSvgIcon(AppIcon.contract),
                          title: const Text('Hợp đồng thuê phòng'),
                          subtitle: Text(
                            contracts.activeContractForRoom(room.id) == null
                                ? 'Chưa có hợp đồng'
                                : 'Hạn đến ${Formatters.date(contracts.activeContractForRoom(room.id)!.endDate)}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ContractDetailScreen(room: room)),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const AppSvgIcon(AppIcon.residents),
                          title: const Text('Thành viên ở cùng'),
                          subtitle: Text(
                            '${contracts.residentsForRoom(room.id).length}/${room.maxPeople} người',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ResidentsScreen(room: room)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (landlord != null) ...[
                    const SectionTitle('Chủ trọ & Bảng giá'),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const CircleAvatar(child: AppSvgIcon(AppIcon.profile, size: 20)),
                            title: Text(landlord.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(landlord.phone),
                            trailing: IconButton.filledTonal(
                              tooltip: 'Nhắn tin',
                              icon: const AppSvgIcon(AppIcon.chat, size: 20),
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
                            icon: AppIcon.bolt,
                            text: 'Điện ${Formatters.vnd(room.effectiveElectricPrice(landlord))}/kWh',
                          ),
                          InfoTile(
                            icon: AppIcon.water,
                            text: 'Nước ${Formatters.vnd(room.effectiveWaterPrice(landlord))}'
                                '${WaterBillingType.unitSuffix(room.effectiveWaterBillingType(landlord))} • '
                                'Dịch vụ ${Formatters.vnd(room.effectiveServiceFee(landlord))}'
                                '${ServiceBillingType.unitSuffix(room.effectiveServiceFeeType(landlord))}',
                          ),
                          if (landlord.address.isNotEmpty)
                            InfoTile(icon: AppIcon.mapPin, text: landlord.address),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.menu_book_outlined),
                            title: const Text('Sổ quy định nhà trọ'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const HouseRulesScreen()),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.build_outlined),
                            title: const Text('Lịch bảo trì khu trọ'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const MaintenanceScreen()),
                            ),
                          ),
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
                              leading: const AppSvgIcon(AppIcon.mapPin),
                              title: const Text('Xem bản đồ lớn'),
                              trailing: const Icon(Icons.chevron_right),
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
            ),
    );
  }
}

class InfoTile extends StatelessWidget {
  final AppIcon icon;
  final String text;

  const InfoTile({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          AppSvgIcon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
