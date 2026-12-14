import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/validators.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/cashflow_entry.dart';
import '../models/contract.dart';
import '../models/house_rule.dart';
import '../models/invoice.dart';
import '../models/issue_report.dart';
import '../models/maintenance_record.dart';
import '../models/room.dart';
import 'invite_code.dart';
import 'room_generator.dart';

class ServiceException implements Exception {
  final String message;
  ServiceException(this.message);

  @override
  String toString() => message;
}

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(Collections.users);
  CollectionReference<Map<String, dynamic>> get _rooms =>
      _db.collection(Collections.rooms);
  CollectionReference<Map<String, dynamic>> get _inviteCodes =>
      _db.collection(Collections.inviteCodes);
  CollectionReference<Map<String, dynamic>> get _invoices =>
      _db.collection(Collections.invoices);
  CollectionReference<Map<String, dynamic>> get _issues =>
      _db.collection(Collections.issues);
  CollectionReference<Map<String, dynamic>> get _contracts =>
      _db.collection(Collections.contracts);
  CollectionReference<Map<String, dynamic>> get _residents =>
      _db.collection(Collections.residents);
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection(Collections.notifications);
  CollectionReference<Map<String, dynamic>> get _cashflow =>
      _db.collection(Collections.cashflow);
  CollectionReference<Map<String, dynamic>> get _houseRules =>
      _db.collection(Collections.houseRules);
  CollectionReference<Map<String, dynamic>> get _maintenances =>
      _db.collection(Collections.maintenances);

  Stream<AppUser?> userStream(String uid) {
    return _users.doc(uid).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : AppUser.fromMap(snap.id, data);
    });
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) =>
      _users.doc(uid).update(data);

  Stream<List<Room>> landlordRooms(String landlordId) {
    return _rooms
        .where('landlordId', isEqualTo: landlordId)
        .snapshots()
        .map((q) {
      final rooms = q.docs.map((d) => Room.fromMap(d.id, d.data())).toList();
      rooms.sort((a, b) {
        final byFloor = a.floor.compareTo(b.floor);
        return byFloor != 0 ? byFloor : a.name.compareTo(b.name);
      });
      return rooms;
    });
  }

  Stream<Room?> roomStream(String roomId) {
    return _rooms.doc(roomId).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : Room.fromMap(snap.id, data);
    });
  }

  Future<void> addRoom({
    required String landlordId,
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
  }) async {
    final ref = _rooms.doc();
    final code = InviteCode.generate();
    final room = Room(
      id: ref.id,
      landlordId: landlordId,
      name: name.trim(),
      floor: floor,
      area: area,
      price: price,
      maxPeople: maxPeople,
      inviteCode: code,
      electricIndex: electricIndex,
      waterIndex: waterIndex,
      electricPrice: electricPrice,
      waterPrice: waterPrice,
      waterBillingType: waterBillingType,
      serviceFee: serviceFee,
      serviceFeeType: serviceFeeType,
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    final batch = _db.batch();
    batch.set(ref, room.toMap());
    batch.set(_inviteCodes.doc(code), {
      'roomId': ref.id,
      'landlordId': landlordId,
      'maxPeople': maxPeople,
      'currentCount': 0,
      'status': RoomStatus.vacant,
    });
    await batch.commit();
  }

  /// Tạo hàng loạt phòng từ danh sách cấu hình (tối đa 500 ops / batch nên chia chunk).
  Future<void> addRoomsBatch({
    required String landlordId,
    required List<GeneratedRoomSpec> specs,
  }) async {
    if (specs.isEmpty) return;
    final now = DateTime.now();
    // Mỗi phòng cần 2 writes (rooms + invite_codes), giữ chunk <= 200 phòng/batch.
    for (var i = 0; i < specs.length; i += 200) {
      final chunk = specs.sublist(i, i + 200 > specs.length ? specs.length : i + 200);
      final batch = _db.batch();
      for (final spec in chunk) {
        final ref = _rooms.doc();
        final code = InviteCode.generate();
        final room = Room(
          id: ref.id,
          landlordId: landlordId,
          name: spec.name,
          floor: spec.floor,
          area: spec.area,
          price: spec.price,
          maxPeople: spec.maxPeople,
          inviteCode: code,
          electricPrice: spec.electricPrice,
          waterPrice: spec.waterPrice,
          waterBillingType: spec.waterBillingType,
          serviceFee: spec.serviceFee,
          serviceFeeType: spec.serviceFeeType,
          createdAt: now,
        );
        batch.set(ref, room.toMap());
        batch.set(_inviteCodes.doc(code), {
          'roomId': ref.id,
          'landlordId': landlordId,
          'maxPeople': spec.maxPeople,
          'currentCount': 0,
          'status': RoomStatus.vacant,
        });
      }
      await batch.commit();
    }
  }

  Future<void> updateRoom(Room room, Map<String, dynamic> data) async {
    final batch = _db.batch();
    batch.update(_rooms.doc(room.id), data);
    final codeUpdate = <String, dynamic>{
      if (data.containsKey('maxPeople')) 'maxPeople': data['maxPeople'],
      if (data.containsKey('status')) 'status': data['status'],
    };
    if (codeUpdate.isNotEmpty && room.inviteCode.isNotEmpty) {
      batch.set(
        _inviteCodes.doc(room.inviteCode),
        {
          'roomId': room.id,
          'landlordId': room.landlordId,
          'maxPeople': data['maxPeople'] ?? room.maxPeople,
          'currentCount': room.occupiedSlots,
          'status': data['status'] ?? room.status,
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  Future<void> deleteRoom(Room room) async {
    if (room.isOccupied) {
      throw ServiceException(
        'Phòng đang có người thuê, hãy trả phòng trước khi xóa.',
      );
    }
    final batch = _db.batch();
    batch.delete(_rooms.doc(room.id));
    if (room.inviteCode.isNotEmpty) {
      batch.delete(_inviteCodes.doc(room.inviteCode));
    }
    await batch.commit();
  }

  Future<String> regenerateInviteCode(Room room) async {
    final code = InviteCode.generate();
    final batch = _db.batch();
    if (room.inviteCode.isNotEmpty) {
      batch.delete(_inviteCodes.doc(room.inviteCode));
    }
    batch.update(_rooms.doc(room.id), {'inviteCode': code});
    batch.set(_inviteCodes.doc(code), {
      'roomId': room.id,
      'landlordId': room.landlordId,
      'maxPeople': room.maxPeople,
      'currentCount': room.occupiedSlots,
      'status': room.status,
    });
    await batch.commit();
    return code;
  }

  Future<Room> joinRoom({
    required String code,
    required AppUser tenant,
  }) async {
    if (tenant.hasRoom) {
      throw ServiceException('Bạn đang ở một phòng khác.');
    }
    final normalized = InviteCode.normalize(code);
    final codeRef = _inviteCodes.doc(normalized);
    final codeSnap = await codeRef.get();
    if (!codeSnap.exists || codeSnap.data() == null) {
      throw ServiceException(
        'Mã phòng không đúng hoặc đã hết hiệu lực. Vui lòng kiểm tra lại với chủ trọ.',
      );
    }
    final roomId = codeSnap.data()!['roomId'] as String? ?? '';
    if (roomId.isEmpty) {
      throw ServiceException('Mã phòng không hợp lệ.');
    }
    if (tenant.phone.isNotEmpty) {
      final normalizedPhone = Validators.normalizePhone(tenant.phone);
      final activeResidents = await _residents
          .where('phone', isEqualTo: normalizedPhone)
          .get();
      final inOtherRoom = activeResidents.docs.any(
        (d) => (d.data()['roomId'] as String? ?? '') != roomId,
      );
      if (inOtherRoom) {
        throw ServiceException(
          'Số điện thoại $normalizedPhone đang cư trú ở một phòng trọ khác. '
          'Vui lòng trả phòng cũ trước khi tham gia phòng mới.',
        );
      }
    }
    final roomRef = _rooms.doc(roomId);

    return _db.runTransaction<Room>((tx) async {
      final userSnap = await tx.get(_users.doc(tenant.uid));
      final userData = userSnap.data();
      if (userData != null) {
        final role = userData['role'] as String? ?? UserRole.tenant;
        if (role != UserRole.tenant) {
          throw ServiceException('Chỉ tài khoản người thuê mới được tham gia phòng.');
        }
        final currentRoomId = userData['roomId'] as String?;
        if (currentRoomId != null && currentRoomId.isNotEmpty) {
          throw ServiceException('Bạn đang ở một phòng khác. Hãy trả phòng cũ trước.');
        }
      }

      final snap = await tx.get(roomRef);
      if (!snap.exists || snap.data() == null) {
        throw ServiceException('Phòng không còn tồn tại.');
      }
      final room = Room.fromMap(snap.id, snap.data()!);
      if (room.status == RoomStatus.maintenance) {
        throw ServiceException('Phòng ${room.name} đang sửa chữa.');
      }
      final currentIds = List<String>.from(room.effectiveTenantIds);
      if (currentIds.contains(tenant.uid)) {
        throw ServiceException('Bạn đã ở trong phòng ${room.name}.');
      }
      if (currentIds.length >= room.maxPeople) {
        throw ServiceException(
          'Phòng ${room.name} đã đủ tối đa ${room.maxPeople} người.',
        );
      }

      final updatedIds = [...currentIds, tenant.uid];
      final updatedTenants = [
        ...room.effectiveTenants,
        RoomTenantInfo(uid: tenant.uid, name: tenant.name, phone: tenant.phone),
      ];
      final primaryId = room.tenantId?.isNotEmpty == true ? room.tenantId : tenant.uid;
      final primaryName =
          room.tenantName?.isNotEmpty == true ? room.tenantName : tenant.name;
      final primaryPhone =
          room.tenantPhone?.isNotEmpty == true ? room.tenantPhone : tenant.phone;

      tx.update(roomRef, {
        'tenantId': primaryId,
        'tenantName': primaryName,
        'tenantPhone': primaryPhone,
        'tenantIds': updatedIds,
        'tenants': updatedTenants.map((t) => t.toMap()).toList(),
        'status': RoomStatus.occupied,
      });
      tx.update(codeRef, {
        'currentCount': updatedIds.length,
        'status': RoomStatus.occupied,
      });
      tx.update(_users.doc(tenant.uid), {
        'landlordId': room.landlordId,
        'roomId': room.id,
      });
      tx.set(
        _notifications.doc(),
        _notificationData(
          userId: room.landlordId,
          title: 'Có người thuê mới',
          body: '${tenant.name} đã vào phòng ${room.name} (${updatedIds.length}/${room.maxPeople}).',
          type: NotificationType.room,
        ),
      );
      return room;
    });
  }

  Future<void> checkoutTenant(Room room, {String? specificTenantId}) async {
    final targetIds = specificTenantId != null
        ? [specificTenantId]
        : List<String>.from(room.effectiveTenantIds);
    final remainingTenants = room.effectiveTenants
        .where((t) => !targetIds.contains(t.uid))
        .toList();
    final remainingIds = remainingTenants.map((t) => t.uid).toList();
    final fullCheckout = remainingIds.isEmpty;

    final landlordContracts = await _contracts
        .where('landlordId', isEqualTo: room.landlordId)
        .get();
    final landlordResidents = await _residents
        .where('landlordId', isEqualTo: room.landlordId)
        .get();

    final batch = _db.batch();
    if (fullCheckout) {
      final newCode = InviteCode.generate();
      if (room.inviteCode.isNotEmpty) {
        batch.delete(_inviteCodes.doc(room.inviteCode));
      }
      batch.set(_inviteCodes.doc(newCode), {
        'roomId': room.id,
        'landlordId': room.landlordId,
        'maxPeople': room.maxPeople,
        'currentCount': 0,
        'status': RoomStatus.vacant,
      });
      batch.update(_rooms.doc(room.id), {
        'tenantId': null,
        'tenantName': null,
        'tenantPhone': null,
        'tenantIds': <String>[],
        'tenants': <Map<String, dynamic>>[],
        'status': RoomStatus.vacant,
        'inviteCode': newCode,
      });
      for (final doc in landlordContracts.docs) {
        final data = doc.data();
        if (data['roomId'] == room.id && data['status'] == ContractStatus.active) {
          batch.update(doc.reference, {'status': ContractStatus.ended});
        }
      }
      for (final doc in landlordResidents.docs) {
        if (doc.data()['roomId'] == room.id) {
          batch.delete(doc.reference);
        }
      }
    } else {
      final departingPhones = room.effectiveTenants
          .where((t) => targetIds.contains(t.uid))
          .map((t) => Validators.normalizePhone(t.phone))
          .where((p) => p.isNotEmpty)
          .toSet();
      for (final doc in landlordResidents.docs) {
        final data = doc.data();
        final rPhone = Validators.normalizePhone(data['phone'] as String? ?? '');
        if (data['roomId'] == room.id && departingPhones.contains(rPhone)) {
          batch.delete(doc.reference);
        }
      }
      final nextPrimary = remainingTenants.first;
      batch.update(_rooms.doc(room.id), {
        'tenantId': nextPrimary.uid,
        'tenantName': nextPrimary.name,
        'tenantPhone': nextPrimary.phone,
        'tenantIds': remainingIds,
        'tenants': remainingTenants.map((t) => t.toMap()).toList(),
        'status': RoomStatus.occupied,
      });
      if (room.inviteCode.isNotEmpty) {
        batch.update(_inviteCodes.doc(room.inviteCode), {
          'currentCount': remainingIds.length,
        });
      }
    }

    for (final uid in targetIds) {
      if (uid.isEmpty) continue;
      batch.update(_users.doc(uid), {'landlordId': null, 'roomId': null});
      batch.set(
        _notifications.doc(),
        _notificationData(
          userId: uid,
          title: 'Đã trả phòng',
          body: 'Chủ trọ đã xác nhận trả phòng ${room.name}. Cảm ơn bạn!',
          type: NotificationType.room,
        ),
      );
    }
    await batch.commit();
  }

  List<Invoice> _mapInvoices(QuerySnapshot<Map<String, dynamic>> q) {
    final list = q.docs.map((d) => Invoice.fromMap(d.id, d.data())).toList();
    list.sort((a, b) {
      final byMonth = b.month.compareTo(a.month);
      return byMonth != 0 ? byMonth : a.roomName.compareTo(b.roomName);
    });
    return list;
  }

  Stream<List<Invoice>> landlordInvoices(String landlordId) => _invoices
      .where('landlordId', isEqualTo: landlordId)
      .snapshots()
      .map(_mapInvoices);

  Stream<List<Invoice>> tenantInvoices(String tenantId) => _invoices
      .where('tenantIds', arrayContains: tenantId)
      .snapshots()
      .map(_mapInvoices);

  Future<void> createInvoice(Invoice invoice) async {
    final batch = _db.batch();
    batch.set(_invoices.doc(invoice.id), invoice.toMap());
    batch.update(_rooms.doc(invoice.roomId), {
      'electricIndex': invoice.electricNew,
      'waterIndex': invoice.waterNew,
    });
    final targets = invoice.tenantIds.isNotEmpty ? invoice.tenantIds : [invoice.tenantId];
    for (final uid in targets) {
      if (uid.isEmpty) continue;
      batch.set(
        _notifications.doc(),
        _notificationData(
          userId: uid,
          title: 'Hóa đơn ${Formatters.monthLabel(invoice.month).toLowerCase()}',
          body: 'Phòng ${invoice.roomName}: ${Formatters.vnd(invoice.total)}. '
              'Hạn đóng ${Formatters.date(invoice.dueDate)}.',
          type: NotificationType.invoice,
        ),
      );
    }
    await batch.commit();
  }

  Future<void> createBatchInvoices(List<Invoice> invoices) async {
    if (invoices.isEmpty) return;
    final batch = _db.batch();
    for (final invoice in invoices) {
      batch.set(_invoices.doc(invoice.id), invoice.toMap());
      batch.update(_rooms.doc(invoice.roomId), {
        'electricIndex': invoice.electricNew,
        'waterIndex': invoice.waterNew,
      });
      final targets = invoice.tenantIds.isNotEmpty ? invoice.tenantIds : [invoice.tenantId];
      for (final uid in targets) {
        if (uid.isEmpty) continue;
        batch.set(
          _notifications.doc(),
          _notificationData(
            userId: uid,
            title: 'Hóa đơn ${Formatters.monthLabel(invoice.month).toLowerCase()}',
            body: 'Phòng ${invoice.roomName}: ${Formatters.vnd(invoice.total)}. '
                'Hạn đóng ${Formatters.date(invoice.dueDate)}.',
            type: NotificationType.invoice,
          ),
        );
      }
    }
    await batch.commit();
  }

  Future<void> updateInvoice(Invoice invoice) async {
    if (invoice.isPaid) {
      throw ServiceException('Không thể sửa hóa đơn đã thanh toán.');
    }
    final batch = _db.batch();
    batch.update(_invoices.doc(invoice.id), {
      'electricOld': invoice.electricOld,
      'electricNew': invoice.electricNew,
      'waterOld': invoice.waterOld,
      'waterNew': invoice.waterNew,
      'otherFee': invoice.otherFee,
      'otherFeeNote': invoice.otherFeeNote,
      'total': invoice.total,
    });
    batch.update(_rooms.doc(invoice.roomId), {
      'electricIndex': invoice.electricNew,
      'waterIndex': invoice.waterNew,
    });
    await batch.commit();
  }

  Future<void> tenantReportPaid(
    Invoice invoice, {
    String? sepayTransactionId,
  }) async {
    if (invoice.isPaid) return;
    final batch = _db.batch();
    batch.update(_invoices.doc(invoice.id), {
      'status': InvoiceStatus.paid,
      'paymentMethod': 'transfer',
      'paidAt': Timestamp.now(),
      if (sepayTransactionId != null && sepayTransactionId.isNotEmpty)
        'sepayTransactionId': sepayTransactionId,
    });
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: invoice.landlordId,
        title: 'Thanh toán thành công (Chuyển khoản)',
        body: '${invoice.tenantName} (phòng ${invoice.roomName}) đã thanh toán thành công '
            '${Formatters.vnd(invoice.total)} (${Formatters.monthLabel(invoice.month).toLowerCase()}).',
        type: NotificationType.payment,
      ),
    );
    await batch.commit();
  }

  Future<void> confirmPaid(
    Invoice invoice, {
    String paymentMethod = 'transfer',
    String? sepayTransactionId,
  }) async {
    final batch = _db.batch();
    batch.update(_invoices.doc(invoice.id), {
      'status': InvoiceStatus.paid,
      'paymentMethod': paymentMethod,
      'paidAt': Timestamp.now(),
      if (sepayTransactionId != null && sepayTransactionId.isNotEmpty)
        'sepayTransactionId': sepayTransactionId,
    });
    final targets =
        invoice.tenantIds.isNotEmpty ? invoice.tenantIds : [invoice.tenantId];
    final methodLabel = paymentMethod == 'cash' ? 'tiền mặt' : 'chuyển khoản';
    for (final uid in targets) {
      if (uid.isEmpty) continue;
      batch.set(
        _notifications.doc(),
        _notificationData(
          userId: uid,
          title: 'Đã xác nhận thanh toán ($methodLabel)',
          body: 'Chủ trọ đã xác nhận nhận ${Formatters.vnd(invoice.total)} ($methodLabel) - '
              '${Formatters.monthLabel(invoice.month).toLowerCase()}, phòng ${invoice.roomName}.',
          type: NotificationType.payment,
        ),
      );
    }
    await batch.commit();
  }

  Future<void> deleteInvoice(Invoice invoice) async {
    if (invoice.isPaid) {
      throw ServiceException('Không thể xóa hóa đơn đã thanh toán.');
    }
    final batch = _db.batch();
    batch.delete(_invoices.doc(invoice.id));
    batch.update(_rooms.doc(invoice.roomId), {
      'electricIndex': invoice.electricOld,
      'waterIndex': invoice.waterOld,
    });
    await batch.commit();
  }

  List<IssueReport> _mapIssues(QuerySnapshot<Map<String, dynamic>> q) {
    final list = q.docs.map((d) => IssueReport.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Stream<List<IssueReport>> landlordIssues(String landlordId) => _issues
      .where('landlordId', isEqualTo: landlordId)
      .snapshots()
      .map(_mapIssues);

  Stream<List<IssueReport>> tenantIssues(String tenantId) =>
      _issues.where('tenantId', isEqualTo: tenantId).snapshots().map(_mapIssues);

  Future<void> createIssue({
    required AppUser tenant,
    required Room room,
    required String title,
    required String description,
    required String priority,
    List<String> imageBase64List = const [],
  }) async {
    if (imageBase64List.length > ValidationBounds.maxIssueImages) {
      throw ServiceException(
        'Tối đa ${ValidationBounds.maxIssueImages} ảnh đính kèm.',
      );
    }
    final now = DateTime.now();
    final ref = _issues.doc();
    final issue = IssueReport(
      id: ref.id,
      landlordId: room.landlordId,
      tenantId: tenant.uid,
      tenantName: tenant.name,
      roomId: room.id,
      roomName: room.name,
      title: title.trim(),
      description: description.trim(),
      priority: priority,
      imageBase64List: imageBase64List,
      createdAt: now,
      updatedAt: now,
    );
    final batch = _db.batch();
    batch.set(ref, issue.toMap());
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: room.landlordId,
        title: 'Sự cố mới - phòng ${room.name}',
        body: '[${IssuePriority.label(priority)}] ${issue.title}',
        type: NotificationType.issue,
      ),
    );
    await batch.commit();
  }

  Future<void> createLandlordIssue({
    required AppUser landlord,
    Room? room,
    required String title,
    required String description,
    required String priority,
  }) async {
    final now = DateTime.now();
    final ref = _issues.doc();
    final issue = IssueReport(
      id: ref.id,
      landlordId: landlord.uid,
      tenantId: room?.tenantId ?? landlord.uid,
      tenantName: room != null && room.isOccupied
          ? (room.tenantName ?? landlord.name)
          : '${landlord.name} (Chủ trọ)',
      roomId: room?.id ?? '',
      roomName: room?.name ?? 'Khu vực chung',
      title: title.trim(),
      description: description.trim(),
      priority: priority,
      createdAt: now,
      updatedAt: now,
    );
    final batch = _db.batch();
    batch.set(ref, issue.toMap());
    if (room != null && room.isOccupied) {
      for (final uid in room.effectiveTenantIds) {
        batch.set(
          _notifications.doc(),
          _notificationData(
            userId: uid,
            title: 'Ghi nhận sự cố - phòng ${room.name}',
            body: '[${IssuePriority.label(priority)}] ${issue.title}',
            type: NotificationType.issue,
          ),
        );
      }
    }
    await batch.commit();
  }

  Future<void> updateIssueStatus(
    IssueReport issue,
    String status,
    String note,
  ) async {
    final batch = _db.batch();
    batch.update(_issues.doc(issue.id), {
      'status': status,
      'landlordNote': note.trim(),
      'updatedAt': Timestamp.now(),
    });
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: issue.tenantId,
        title: 'Cập nhật sự cố: ${issue.title}',
        body: 'Trạng thái: ${IssueStatus.label(status)}'
            '${note.trim().isEmpty ? '' : ' - ${note.trim()}'}',
        type: NotificationType.issue,
      ),
    );
    await batch.commit();
  }

  List<Contract> _mapContracts(QuerySnapshot<Map<String, dynamic>> q) {
    final list = q.docs.map((d) => Contract.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Stream<List<Contract>> landlordContracts(String landlordId) => _contracts
      .where('landlordId', isEqualTo: landlordId)
      .snapshots()
      .map(_mapContracts);

  Stream<List<Contract>> tenantContracts(String tenantId) => _contracts
      .where('tenantId', isEqualTo: tenantId)
      .snapshots()
      .map(_mapContracts);

  Future<void> saveContract(Contract contract, {bool isNew = true}) async {
    final ref = isNew ? _contracts.doc() : _contracts.doc(contract.id);
    final batch = _db.batch();
    if (isNew) {
      final existing = await _contracts
          .where('landlordId', isEqualTo: contract.landlordId)
          .get();
      for (final doc in existing.docs) {
        final data = doc.data();
        if (data['roomId'] == contract.roomId &&
            data['status'] == ContractStatus.active) {
          batch.update(doc.reference, {'status': ContractStatus.ended});
        }
      }
      batch.set(ref, contract.toMap());
      batch.set(
        _notifications.doc(),
        _notificationData(
          userId: contract.tenantId,
          title: 'Hợp đồng phòng ${contract.roomName}',
          body:
              'Hợp đồng hiệu lực từ ${Formatters.date(contract.startDate)} đến ${Formatters.date(contract.endDate)}.',
          type: NotificationType.contract,
        ),
      );
    } else {
      batch.update(ref, contract.toMap());
    }
    await batch.commit();
  }

  Future<void> endContract(Contract contract) async {
    await _contracts.doc(contract.id).update({'status': ContractStatus.ended});
  }

  List<RoomResident> _mapResidents(QuerySnapshot<Map<String, dynamic>> q) {
    final list =
        q.docs.map((d) => RoomResident.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Stream<List<RoomResident>> landlordResidents(String landlordId) => _residents
      .where('landlordId', isEqualTo: landlordId)
      .snapshots()
      .map(_mapResidents);

  Stream<List<RoomResident>> tenantResidents(String tenantId) => _residents
      .where('tenantId', isEqualTo: tenantId)
      .snapshots()
      .map(_mapResidents);

  Future<void> addResident(RoomResident resident) async {
    final normalizedPhone = Validators.normalizePhone(resident.phone);
    final normalizedCccd = resident.cccd.trim();

    final byPhone = await _residents
        .where('phone', isEqualTo: normalizedPhone)
        .get();
    if (byPhone.docs.isNotEmpty) {
      final sameRoom = byPhone.docs.any(
        (d) => d.data()['roomId'] == resident.roomId,
      );
      throw ServiceException(
        sameRoom
            ? 'Số điện thoại $normalizedPhone đã có trong phòng này.'
            : 'Số điện thoại $normalizedPhone đang cư trú ở một phòng trọ khác.',
      );
    }

    if (normalizedCccd.isNotEmpty) {
      final byCccd = await _residents
          .where('cccd', isEqualTo: normalizedCccd)
          .get();
      if (byCccd.docs.isNotEmpty) {
        throw ServiceException(
          'Số CCCD $normalizedCccd đang được đăng ký cư trú ở một phòng khác.',
        );
      }
    }

    final phoneIdx =
        await _db.collection(Collections.phoneIndex).doc(normalizedPhone).get();
    final existingUid = phoneIdx.data()?['uid'] as String?;
    if (existingUid != null && existingUid.isNotEmpty) {
      final uSnap = await _users.doc(existingUid).get();
      final uRoomId = uSnap.data()?['roomId'] as String?;
      if (uRoomId != null &&
          uRoomId.isNotEmpty &&
          uRoomId != resident.roomId) {
        throw ServiceException(
          'Số điện thoại $normalizedPhone đang thuê ở một phòng trọ khác.',
        );
      }
    }

    final cleanResident = RoomResident(
      id: resident.id,
      landlordId: resident.landlordId,
      roomId: resident.roomId,
      tenantId: resident.tenantId,
      fullName: resident.fullName.trim(),
      phone: normalizedPhone,
      cccd: normalizedCccd,
      relationship: resident.relationship.trim(),
      createdAt: resident.createdAt,
    );
    final ref = _residents.doc();
    await ref.set(cleanResident.toMap());
  }

  Future<void> updateResident(String id, Map<String, dynamic> data) =>
      _residents.doc(id).update(data);

  Future<void> deleteResident(String id) => _residents.doc(id).delete();

  Map<String, dynamic> _notificationData({
    required String userId,
    required String title,
    required String body,
    required String type,
  }) {
    return AppNotification(
      id: '',
      userId: userId,
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
    ).toMap();
  }

  Stream<List<AppNotification>> notifications(String userId) {
    return _notifications
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((q) {
      final list =
          q.docs.map((d) => AppNotification.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> markNotificationRead(String id) =>
      _notifications.doc(id).update({'read': true});

  Future<void> markAllNotificationsRead(List<String> ids) async {
    if (ids.isEmpty) return;
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_notifications.doc(id), {'read': true});
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String id) =>
      _notifications.doc(id).delete();

  static String chatId(String landlordId, String tenantId) =>
      '${landlordId}_$tenantId';

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _db.collection(Collections.chats).doc(chatId).collection(Collections.messages);

  Stream<List<ChatMessage>> messages(String chatId) {
    return _messages(chatId)
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((q) =>
            q.docs.map((d) => ChatMessage.fromMap(d.id, d.data())).toList());
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String receiverId,
    required String text,
  }) async {
    final batch = _db.batch();
    batch.set(
      _messages(chatId).doc(),
      ChatMessage(
        id: '',
        senderId: senderId,
        text: text.trim(),
        createdAt: DateTime.now(),
      ).toMap(),
    );
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: receiverId,
        title: 'Tin nhắn từ $senderName',
        body: text.trim().length > 80
            ? '${text.trim().substring(0, 80)}...'
            : text.trim(),
        type: NotificationType.chat,
      ),
    );
    await batch.commit();
  }

  // --- ADMIN METHODS ---
  Stream<List<AppUser>> adminAllUsers() => _users
      .snapshots()
      .map((q) => q.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList());

  Stream<List<Invoice>> adminAllInvoices() => _invoices
      .snapshots()
      .map(_mapInvoices);

  Stream<List<IssueReport>> adminAllIssues() => _issues
      .snapshots()
      .map(_mapIssues);

  Future<void> adminDeleteUser(String uid) async {
    await _users.doc(uid).delete();
  }

  Future<void> adminBroadcastNotification({
    required String title,
    required String body,
  }) async {
    final usersSnap = await _users.get();
    final batch = _db.batch();
    for (final doc in usersSnap.docs) {
      final uid = doc.id;
      batch.set(
        _notifications.doc(),
        _notificationData(
          userId: uid,
          title: title.trim(),
          body: body.trim(),
          type: NotificationType.invoice,
        ),
      );
    }
    await batch.commit();
  }

  // --- CASHFLOW (THU - CHI NGOÀI HÓA ĐƠN) ---
  Stream<List<CashflowEntry>> landlordCashflow(String landlordId) {
    return _cashflow
        .where('landlordId', isEqualTo: landlordId)
        .snapshots()
        .map((q) {
      final list =
          q.docs.map((d) => CashflowEntry.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      return list;
    });
  }

  Future<void> addCashflowEntry(CashflowEntry entry) async {
    final ref = _cashflow.doc();
    await ref.set(entry.toMap());
  }

  Future<void> deleteCashflowEntry(String id) async {
    await _cashflow.doc(id).delete();
  }

  // --- HOUSE RULES (SỔ QUY ĐỊNH NHÀ TRỌ) ---
  Stream<List<HouseRule>> houseRulesOf(String landlordId) {
    return _houseRules
        .where('landlordId', isEqualTo: landlordId)
        .snapshots()
        .map((q) {
      final list =
          q.docs.map((d) => HouseRule.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => a.order.compareTo(b.order));
      return list;
    });
  }

  Future<void> saveHouseRule(HouseRule rule) async {
    if (rule.id.isEmpty) {
      await _houseRules.doc().set(rule.toMap());
    } else {
      await _houseRules.doc(rule.id).set(rule.toMap());
    }
  }

  Future<void> deleteHouseRule(String id) async {
    await _houseRules.doc(id).delete();
  }

  // --- MAINTENANCES (BẢO TRÌ TRỌ) ---
  Stream<List<MaintenanceRecord>> maintenancesOf(String landlordId) {
    return _maintenances
        .where('landlordId', isEqualTo: landlordId)
        .snapshots()
        .map((q) {
      final list =
          q.docs.map((d) => MaintenanceRecord.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => b.scheduledDate.compareTo(a.scheduledDate));
      return list;
    });
  }

  Future<void> saveMaintenance({
    required MaintenanceRecord record,
    bool recordExpense = false,
    List<String> tenantIdsToNotify = const [],
  }) async {
    final isNew = record.id.isEmpty;
    final ref = isNew ? _maintenances.doc() : _maintenances.doc(record.id);
    final batch = _db.batch();
    batch.set(ref, record.toMap());

    if (recordExpense && record.cost > 0) {
      final month = Formatters.monthKey(record.scheduledDate);
      final expenseRef = _cashflow.doc('maint_${ref.id}');
      batch.set(
        expenseRef,
        CashflowEntry(
          id: expenseRef.id,
          landlordId: record.landlordId,
          type: CashflowType.expense,
          category: CashflowCategory.maintenance,
          title: 'Bảo trì: ${record.title}',
          amount: record.cost,
          month: month,
          note: record.scopeLabel,
          maintenanceId: ref.id,
          occurredAt: record.scheduledDate,
          createdAt: DateTime.now(),
        ).toMap(),
      );
    } else if (!isNew) {
      batch.delete(_cashflow.doc('maint_${ref.id}'));
    }

    if (isNew && record.notifyTenants && tenantIdsToNotify.isNotEmpty) {
      for (final uid in tenantIdsToNotify) {
        batch.set(
          _notifications.doc(),
          _notificationData(
            userId: uid,
            title: 'Thông báo bảo trì: ${record.title}',
            body:
                '${record.scopeLabel} • Ngày ${Formatters.date(record.scheduledDate)}',
            type: NotificationType.maintenance,
          ),
        );
      }
    }

    await batch.commit();
  }

  Future<void> deleteMaintenance(String id) async {
    final batch = _db.batch();
    batch.delete(_maintenances.doc(id));
    batch.delete(_cashflow.doc('maint_$id'));
    await batch.commit();
  }
}
