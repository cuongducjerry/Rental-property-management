import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/room.dart';
import '../../providers/room_provider.dart';
import '../../widgets/common_widgets.dart';
import '../common/notifications_screen.dart';
import 'room_detail_screen.dart';
import 'room_form_screen.dart';

/// Danh sach phong cua chu tro: tim kiem, loc theo trang thai, them phong.
class RoomListScreen extends StatelessWidget {
  const RoomListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RoomProvider>();
    final rooms = provider.filteredRooms;
    final wide = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: AppBar(
        title: Text('Phòng (${provider.totalRooms})'),
        actions: const [NotificationBell()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const RoomFormScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Thêm phòng'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              onChanged: provider.setSearch,
              decoration: const InputDecoration(
                hintText: 'Tìm theo tên phòng hoặc người thuê',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          FilterChipsBar(
            values: RoomStatus.all,
            selected: provider.statusFilter,
            labelOf: RoomStatus.label,
            onSelected: provider.setStatusFilter,
          ),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : rooms.isEmpty
                    ? EmptyView(
                        icon: Icons.meeting_room_outlined,
                        message: provider.totalRooms == 0
                            ? 'Chưa có phòng nào.\nBấm "Thêm phòng" để bắt đầu.'
                            : 'Không tìm thấy phòng phù hợp',
                      )
                    // Responsive: man hinh rong (tablet) hien dang luoi 2 cot.
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: wide ? 2 : 1,
                          mainAxisExtent: 112,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 4,
                        ),
                        itemCount: rooms.length,
                        itemBuilder: (context, index) => _RoomCard(room: rooms[index]),
                      ),
          ),
        ],
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Room room;

  const _RoomCard({required this.room});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(room.status);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => RoomDetailScreen(roomId: room.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  room.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      room.isOccupied ? room.tenantName ?? '' : 'Chưa có người thuê',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tầng ${room.floor} • ${room.area.toStringAsFixed(0)} m² • '
                      'Tối đa ${room.maxPeople} người',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Formatters.vnd(room.price)}/tháng',
                      style: TextStyle(color: Theme.of(context).colorScheme.primary),
                    ),
                  ],
                ),
              ),
              StatusChip(label: RoomStatus.label(room.status), color: color),
            ],
          ),
        ),
      ),
    );
  }
}
