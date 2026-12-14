import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/room.dart';
import '../../providers/room_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';
import '../common/notifications_screen.dart';
import 'batch_room_form_screen.dart';
import 'room_detail_screen.dart';
import 'room_form_screen.dart';

class RoomListScreen extends StatefulWidget {
  const RoomListScreen({super.key});

  @override
  State<RoomListScreen> createState() => _RoomListScreenState();
}

class _RoomListScreenState extends State<RoomListScreen> {
  bool _groupByFloor = true;

  void _openAddOptions() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.add_home_outlined),
                title: const Text(
                  'Thêm 1 phòng',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Nhập chi tiết cho từng phòng riêng lẻ'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RoomFormScreen()),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: const Text(
                  'Thêm hàng loạt phòng',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Tạo nhanh nhiều phòng theo tầng hoặc thêm tiếp tầng'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BatchRoomFormScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RoomProvider>();
    final rooms = provider.filteredRooms;

    return Scaffold(
      appBar: AppBar(
        title: Text('Phòng (${provider.totalRooms})'),
        actions: [
          IconButton(
            tooltip: _groupByFloor ? 'Xem dạng lưới' : 'Nhóm theo tầng',
            onPressed: () => setState(() => _groupByFloor = !_groupByFloor),
            icon: Icon(
              _groupByFloor ? Icons.grid_view_outlined : Icons.layers_outlined,
            ),
          ),
          const NotificationBell(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddOptions,
        icon: const AppSvgIcon(AppIcon.plus, color: Colors.white, size: 18),
        label: const Text('Thêm phòng'),
      ),
      body: ResponsiveCenter(
        maxWidth: 1120,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: TextField(
                onChanged: provider.setSearch,
                decoration: const InputDecoration(
                  hintText: 'Tìm theo tên phòng hoặc người thuê',
                  prefixIcon: Padding(
                    padding: EdgeInsets.all(12),
                    child: AppSvgIcon(AppIcon.search, size: 20),
                  ),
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
                          icon: AppIcon.room,
                          message: provider.totalRooms == 0
                              ? 'Chưa có phòng nào.\nBấm "Thêm phòng" để bắt đầu.'
                              : 'Không tìm thấy phòng phù hợp',
                        )
                      : _groupByFloor
                          ? _FloorGroupedRoomList(rooms: rooms)
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                final cols = constraints.maxWidth >= 980
                                    ? 3
                                    : constraints.maxWidth >= 620
                                        ? 2
                                        : 1;
                                return GridView.builder(
                                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    mainAxisExtent: 118,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 6,
                                  ),
                                  itemCount: rooms.length,
                                  itemBuilder: (context, index) => _RoomCard(room: rooms[index]),
                                );
                              },
                            ),
            ),
          ],
        ),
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
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Text(
                  room.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      room.isOccupied ? room.tenantName ?? '' : 'Chưa có người thuê',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Tầng ${room.floor} • ${room.area.toStringAsFixed(0)} m² • '
                      'Tối đa ${room.maxPeople} người',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${Formatters.vnd(room.price)}/tháng',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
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

class _FloorGroupedRoomList extends StatelessWidget {
  final List<Room> rooms;
  const _FloorGroupedRoomList({required this.rooms});

  @override
  Widget build(BuildContext context) {
    final byFloor = <int, List<Room>>{};
    for (final r in rooms) {
      byFloor.putIfAbsent(r.floor, () => []).add(r);
    }
    final floors = byFloor.keys.toList()..sort();

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 980
            ? 3
            : constraints.maxWidth >= 620
                ? 2
                : 1;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
          itemCount: floors.length,
          itemBuilder: (context, idx) {
            final floor = floors[idx];
            final floorRooms = byFloor[floor]!;
            final occupied = floorRooms.where((r) => r.isOccupied).length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                  child: Row(
                    children: [
                      Icon(
                        Icons.layers_outlined,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Tầng $floor',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '($occupied/${floorRooms.length} đang thuê)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisExtent: 118,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 6,
                  ),
                  itemCount: floorRooms.length,
                  itemBuilder: (_, i) => _RoomCard(room: floorRooms[i]),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
