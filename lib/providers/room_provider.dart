import '../core/constants.dart';
import '../models/app_user.dart';
import '../models/room.dart';
import 'base_data_provider.dart';

/// Quan ly danh sach phong (chu tro) va phong dang thue + chu tro (nguoi thue).
class RoomProvider extends BaseDataProvider {
  RoomProvider(super.service);

  List<Room> _rooms = [];
  Room? _myRoom;
  AppUser? _landlord;

  String? _statusFilter; // null = tat ca
  String _search = '';

  // ------------------------- Du lieu cho chu tro -------------------------
  List<Room> get rooms => _rooms;

  /// Danh sach da loc theo trang thai va tu khoa tim kiem.
  List<Room> get filteredRooms {
    final keyword = _search.trim().toLowerCase();
    return _rooms.where((r) {
      final matchStatus = _statusFilter == null || r.status == _statusFilter;
      final matchSearch = keyword.isEmpty ||
          r.name.toLowerCase().contains(keyword) ||
          (r.tenantName ?? '').toLowerCase().contains(keyword);
      return matchStatus && matchSearch;
    }).toList();
  }

  String? get statusFilter => _statusFilter;

  int get totalRooms => _rooms.length;
  int get occupiedCount => _rooms.where((r) => r.status == RoomStatus.occupied).length;
  int get vacantCount => _rooms.where((r) => r.status == RoomStatus.vacant).length;
  int get maintenanceCount =>
      _rooms.where((r) => r.status == RoomStatus.maintenance).length;

  /// Ty le lap day (0..1).
  double get occupancyRate => _rooms.isEmpty ? 0 : occupiedCount / _rooms.length;

  Room? roomById(String id) {
    for (final r in _rooms) {
      if (r.id == id) return r;
    }
    return null;
  }

  // ------------------------- Du lieu cho nguoi thue ----------------------
  Room? get myRoom => _myRoom;
  AppUser? get landlord => _landlord;

  // ----------------------------- Lang nghe -------------------------------
  @override
  void subscribe(AppUser user) {
    if (user.isLandlord) {
      listenTo<List<Room>>(service.landlordRooms(user.uid), (data) => _rooms = data);
    } else if (user.hasRoom) {
      listenTo<Room?>(service.roomStream(user.roomId!), (data) => _myRoom = data);
      if (user.landlordId != null) {
        listenTo<AppUser?>(service.userStream(user.landlordId!), (data) => _landlord = data);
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

  // ------------------------------ Thao tac -------------------------------
  Future<String?> addRoom({
    required String name,
    required int floor,
    required double area,
    required int price,
    required int maxPeople,
    required int electricIndex,
    required int waterIndex,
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
          note: note,
        ));
  }

  Future<String?> updateRoom(Room room, Map<String, dynamic> data) {
    final newName = data['name'] as String?;
    if (newName != null &&
        _rooms.any((r) =>
            r.id != room.id && r.name.trim().toLowerCase() == newName.trim().toLowerCase())) {
      return Future.value('Tên phòng "$newName" đã tồn tại');
    }
    return guard(() => service.updateRoom(room.id, data));
  }

  Future<String?> deleteRoom(Room room) => guard(() => service.deleteRoom(room));

  Future<String?> regenerateInviteCode(Room room) =>
      guard(() => service.regenerateInviteCode(room.id));

  Future<String?> checkoutTenant(Room room) => guard(() => service.checkoutTenant(room));

  /// Nguoi thue vao phong bang ma moi.
  Future<String?> joinRoom(String code) {
    final user = currentUser;
    if (user == null) return Future.value('Bạn chưa đăng nhập');
    return guard(() => service.joinRoom(code: code, tenant: user));
  }
}
