import '../core/constants.dart';
import '../models/app_user.dart';
import '../models/room.dart';
import '../services/room_generator.dart';
import 'base_data_provider.dart';

class RoomProvider extends BaseDataProvider {
  RoomProvider(super.service);

  List<Room> _rooms = [];
  Room? _myRoom;
  AppUser? _landlord;
  String? _statusFilter;
  String _search = '';

  List<Room> get rooms => _rooms;

  List<Room> get filteredRooms {
    final keyword = _search.trim().toLowerCase();
    return _rooms.where((r) {
      final matchStatus = _statusFilter == null || r.status == _statusFilter;
      final matchSearch = keyword.isEmpty ||
          r.name.toLowerCase().contains(keyword) ||
          (r.tenantName ?? '').toLowerCase().contains(keyword) ||
          r.effectiveTenants.any((t) => t.name.toLowerCase().contains(keyword));
      return matchStatus && matchSearch;
    }).toList();
  }

  String? get statusFilter => _statusFilter;
  int get totalRooms => _rooms.length;
  int get occupiedCount =>
      _rooms.where((r) => r.status == RoomStatus.occupied).length;
  int get vacantCount => _rooms.where((r) => r.status == RoomStatus.vacant).length;
  int get maintenanceCount =>
      _rooms.where((r) => r.status == RoomStatus.maintenance).length;
  double get occupancyRate => _rooms.isEmpty ? 0 : occupiedCount / _rooms.length;

  Room? roomById(String id) {
    for (final r in _rooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  Room? get myRoom => _myRoom;
  AppUser? get landlord => _landlord;

  @override
  void subscribe(AppUser user) {
    if (user.isLandlord) {
      listenTo<List<Room>>(service.landlordRooms(user.uid), (data) => _rooms = data);
    } else if (user.hasRoom) {
      listenTo<Room?>(service.roomStream(user.roomId!), (data) => _myRoom = data);
      if (user.landlordId != null) {
        listenTo<AppUser?>(
          service.userStream(user.landlordId!),
          (data) => _landlord = data,
        );
      }
    }
  }

  @override
  void resetData() {
    _rooms = [];
    _myRoom = null;
    _landlord = null;
  }

  void setStatusFilter(String? status) {
    _statusFilter = status;
    safeNotify();
  }

  void setSearch(String keyword) {
    _search = keyword;
    safeNotify();
  }

  Future<String?> addRoom({
    required String name,
    required int floor,
    required double area,
    required int price,
    required int maxPeople,
    required int electricIndex,
    required int waterIndex,
    int? electricPrice,
    int? waterPrice,
    String? waterBillingType,
    int? serviceFee,
    String? serviceFeeType,
    String note = '',
  }) {
    final user = currentUser;
    if (user == null) return Future.value('Bạn chưa đăng nhập');
    final duplicated =
        _rooms.any((r) => r.name.trim().toLowerCase() == name.trim().toLowerCase());
    if (duplicated) return Future.value('Tên phòng "$name" đã tồn tại');
    return guard(() => service.addRoom(
          landlordId: user.uid,
          name: name,
          floor: floor,
          area: area,
          price: price,
          maxPeople: maxPeople,
          electricIndex: electricIndex,
          waterIndex: waterIndex,
          electricPrice: electricPrice,
          waterPrice: waterPrice,
          waterBillingType: waterBillingType,
          serviceFee: serviceFee,
          serviceFeeType: serviceFeeType,
          note: note,
        ));
  }

  Future<String?> addRoomsBatch(List<GeneratedRoomSpec> specs) {
    final user = currentUser;
    if (user == null) return Future.value('Bạn chưa đăng nhập');
    final existing = _rooms.map((r) => r.name.trim().toLowerCase()).toSet();
    final filtered = specs
        .where((s) => !existing.contains(s.name.trim().toLowerCase()))
        .toList();
    if (filtered.isEmpty) {
      return Future.value('Tất cả tên phòng trong danh sách đã tồn tại');
    }
    return guard(() => service.addRoomsBatch(
          landlordId: user.uid,
          specs: filtered,
        ));
  }

  List<String> get allOccupiedTenantIds {
    final ids = <String>{};
    for (final room in _rooms) {
      ids.addAll(room.effectiveTenantIds);
    }
    return ids.toList();
  }

  Future<String?> updateRoom(Room room, Map<String, dynamic> data) {
    final newName = data['name'] as String?;
    if (newName != null &&
        _rooms.any((r) =>
            r.id != room.id &&
            r.name.trim().toLowerCase() == newName.trim().toLowerCase())) {
      return Future.value('Tên phòng "$newName" đã tồn tại');
    }
    final newMax = data['maxPeople'] as int?;
    if (newMax != null && newMax < room.occupiedSlots) {
      return Future.value(
        'Số người tối đa ($newMax) không thể nhỏ hơn số người đang ở (${room.occupiedSlots})',
      );
    }
    return guard(() => service.updateRoom(room, data));
  }

  Future<String?> deleteRoom(Room room) => guard(() => service.deleteRoom(room));

  Future<String?> regenerateInviteCode(Room room) =>
      guard(() => service.regenerateInviteCode(room));

  Future<String?> checkoutTenant(Room room, {String? specificTenantId}) =>
      guard(() => service.checkoutTenant(room, specificTenantId: specificTenantId));

  Future<String?> joinRoom(String code) {
    final user = currentUser;
    if (user == null) return Future.value('Bạn chưa đăng nhập');
    return guard(() => service.joinRoom(code: code, tenant: user));
  }
}
