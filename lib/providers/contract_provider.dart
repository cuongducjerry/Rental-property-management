import '../core/constants.dart';
import '../models/app_user.dart';
import '../models/contract.dart';
import '../models/room.dart';
import '../services/local_notification_service.dart';
import 'base_data_provider.dart';

class ContractProvider extends BaseDataProvider {
  ContractProvider(super.service, {LocalNotificationService? local})
      : _local = local ?? LocalNotificationService.instance;

  final LocalNotificationService _local;
  List<Contract> _contracts = [];
  List<RoomResident> _residents = [];

  List<Contract> get contracts => _contracts;
  List<RoomResident> get residents => _residents;

  List<Contract> get expiringContracts =>
      _contracts.where((c) => c.isExpiringSoon() || c.isExpired()).toList();

  int get expiringCount => expiringContracts.length;

  Contract? activeContractForRoom(String roomId) {
    for (final c in _contracts) {
      if (c.roomId == roomId && c.isActive) return c;
    }
    return null;
  }

  List<Contract> contractsForRoom(String roomId) =>
      _contracts.where((c) => c.roomId == roomId).toList();

  List<RoomResident> residentsForRoom(String roomId) =>
      _residents.where((r) => r.roomId == roomId).toList();

  @override
  void subscribe(AppUser user) {
    if (user.isLandlord) {
      listenTo<List<Contract>>(service.landlordContracts(user.uid), (data) {
        _contracts = data;
        _local.syncContractReminders(data);
      });
      listenTo<List<RoomResident>>(
        service.landlordResidents(user.uid),
        (data) => _residents = data,
      );
    } else if (user.hasRoom) {
      listenTo<List<Contract>>(service.tenantContracts(user.uid), (data) {
        _contracts = data;
        _local.syncContractReminders(data);
      });
      listenTo<List<RoomResident>>(
        service.tenantResidents(user.uid),
        (data) => _residents = data,
      );
    }
  }

  @override
  void resetData() {
    _contracts = [];
    _residents = [];
  }

  Future<String?> saveContract({
    required Room room,
    required DateTime startDate,
    required DateTime endDate,
    required int depositAmount,
    required int monthlyRent,
    required int paymentDueDay,
    String terms = '',
    Contract? existing,
  }) async {
    final landlord = currentUser;
    if (landlord == null || !landlord.isLandlord) {
      return 'Chỉ chủ trọ mới được tạo hợp đồng';
    }
    if (!room.isOccupied) return 'Phòng chưa có người thuê';
    if (!endDate.isAfter(startDate)) {
      return 'Ngày kết thúc phải sau ngày bắt đầu';
    }

    final contract = Contract(
      id: existing?.id ?? '',
      landlordId: landlord.uid,
      roomId: room.id,
      roomName: room.name,
      tenantId: room.tenantId!,
      tenantName: room.tenantName ?? '',
      startDate: startDate,
      endDate: endDate,
      depositAmount: depositAmount,
      monthlyRent: monthlyRent,
      paymentDueDay: paymentDueDay,
      terms: terms.trim(),
      status: ContractStatus.active,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );

    return guard(() => service.saveContract(contract, isNew: existing == null));
  }

  Future<String?> endContract(Contract contract) =>
      guard(() => service.endContract(contract));

  Future<String?> addResident({
    required Room room,
    required String fullName,
    required String phone,
    required String cccd,
    required String relationship,
  }) async {
    final user = currentUser;
    if (user == null) return 'Bạn chưa đăng nhập';
    final currentCount = residentsForRoom(room.id).length;
    if (currentCount >= room.maxPeople) {
      return 'Phòng ${room.name} đã đạt tối đa ${room.maxPeople} người';
    }
    final resident = RoomResident(
      id: '',
      landlordId: room.landlordId,
      roomId: room.id,
      tenantId: room.tenantId ?? user.uid,
      fullName: fullName.trim(),
      phone: phone.trim(),
      cccd: cccd.trim(),
      relationship: relationship.trim(),
      createdAt: DateTime.now(),
    );
    return guard(() => service.addResident(resident));
  }

  Future<String?> updateResident(String id, Map<String, dynamic> data) =>
      guard(() => service.updateResident(id, data));

  Future<String?> deleteResident(String id) =>
      guard(() => service.deleteResident(id));
}
