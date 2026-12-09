import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/invoice.dart';
import '../models/issue_report.dart';
import '../models/room.dart';
import 'invite_code.dart';

/// Loi nghiep vu co thong bao than thien de hien thi len giao dien.
class ServiceException implements Exception {
  final String message;
  ServiceException(this.message);

  @override
  String toString() => message;
}

/// Lop truy cap du lieu (Data Layer / Repository) lam viec voi Cloud Firestore.
///
/// Moi thao tac doc/ghi du lieu cua ung dung deu di qua lop nay, cac Provider
/// chi goi ham o day ma khong truy cap Firestore truc tiep.
///
/// Ghi chu: cac truy van chi dung dieu kien `where ... isEqualTo` va sap xep
/// o phia client de KHONG can tao Composite Index tren Firebase Console.
class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users => _db.collection(Collections.users);
  CollectionReference<Map<String, dynamic>> get _rooms => _db.collection(Collections.rooms);
  CollectionReference<Map<String, dynamic>> get _invoices =>
      _db.collection(Collections.invoices);
  CollectionReference<Map<String, dynamic>> get _issues => _db.collection(Collections.issues);
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection(Collections.notifications);

  // ===========================================================================
  // USERS
  // ===========================================================================

  /// Theo doi ho so mot nguoi dung (VD: nguoi thue xem thong tin chu tro).
  Stream<AppUser?> userStream(String uid) {
    return _users.doc(uid).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : AppUser.fromMap(snap.id, data);
    });
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) =>
      _users.doc(uid).update(data);

  // ===========================================================================
  // ROOMS
  // ===========================================================================

  /// Danh sach phong cua chu tro, sap xep theo tang roi theo ten phong.
  Stream<List<Room>> landlordRooms(String landlordId) {
    return _rooms.where('landlordId', isEqualTo: landlordId).snapshots().map((q) {
      final rooms = q.docs.map((d) => Room.fromMap(d.id, d.data())).toList();
      rooms.sort((a, b) {
        final byFloor = a.floor.compareTo(b.floor);
        return byFloor != 0 ? byFloor : a.name.compareTo(b.name);
      });
      return rooms;
    });
  }

  /// Theo doi mot phong (nguoi thue xem phong cua minh).
  Stream<Room?> roomStream(String roomId) {
    return _rooms.doc(roomId).snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : Room.fromMap(snap.id, data);
    });
  }

  /// Them phong moi, tu dong sinh ma moi vao phong.
  Future<void> addRoom({
    required String landlordId,
    required String name,
    required int floor,
    required double area,
    required int price,
    required int maxPeople,
    required int electricIndex,
    required int waterIndex,
    String note = '',
  }) async {
    final ref = _rooms.doc();
    final room = Room(
      id: ref.id,
      landlordId: landlordId,
      name: name.trim(),
      floor: floor,
      area: area,
      price: price,
      maxPeople: maxPeople,
      inviteCode: InviteCode.generate(),
      electricIndex: electricIndex,
      waterIndex: waterIndex,
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    await ref.set(room.toMap());
  }

  Future<void> updateRoom(String roomId, Map<String, dynamic> data) =>
      _rooms.doc(roomId).update(data);

  /// Xoa phong - chi cho phep khi phong khong co nguoi thue.
  Future<void> deleteRoom(Room room) async {
    if (room.isOccupied) {
      throw ServiceException('Phòng đang có người thuê, hãy trả phòng trước khi xóa.');
    }
    await _rooms.doc(room.id).delete();
  }

  /// Tao lai ma moi (khi ma cu bi lo).
  Future<String> regenerateInviteCode(String roomId) async {
    final code = InviteCode.generate();
    await _rooms.doc(roomId).update({'inviteCode': code});
    return code;
  }

  /// Nguoi thue nhap ma moi de vao phong.
  ///
  /// Dung Transaction de tranh 2 nguoi cung vao 1 phong cung luc.
  Future<Room> joinRoom({required String code, required AppUser tenant}) async {
    final normalized = InviteCode.normalize(code);
    final query = await _rooms.where('inviteCode', isEqualTo: normalized).limit(1).get();
    if (query.docs.isEmpty) {
      throw ServiceException('Mã phòng không đúng. Vui lòng kiểm tra lại với chủ trọ.');
    }
    final roomRef = query.docs.first.reference;

    return _db.runTransaction<Room>((tx) async {
      final snap = await tx.get(roomRef);
      final room = Room.fromMap(snap.id, snap.data()!);
      if (room.isOccupied || room.status != RoomStatus.vacant) {
        throw ServiceException('Phòng ${room.name} hiện không còn trống.');
      }

      tx.update(roomRef, {
        'tenantId': tenant.uid,
        'tenantName': tenant.name,
        'tenantPhone': tenant.phone,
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
          body: '${tenant.name} đã vào phòng ${room.name}.',
          type: NotificationType.room,
        ),
      );
      return room;
    });
  }

  /// Chu tro lam thu tuc tra phong cho nguoi thue.
  Future<void> checkoutTenant(Room room) async {
    final tenantId = room.tenantId;
    final batch = _db.batch();
    batch.update(_rooms.doc(room.id), {
      'tenantId': null,
      'tenantName': null,
      'tenantPhone': null,
      'status': RoomStatus.vacant,
      'inviteCode': InviteCode.generate(), // Doi ma de nguoi cu khong vao lai
    });
    if (tenantId != null && tenantId.isNotEmpty) {
      batch.update(_users.doc(tenantId), {'landlordId': null, 'roomId': null});
      batch.set(
        _notifications.doc(),
        _notificationData(
          userId: tenantId,
          title: 'Đã trả phòng',
          body: 'Chủ trọ đã xác nhận trả phòng ${room.name}. Cảm ơn bạn!',
          type: NotificationType.room,
        ),
      );
    }
    await batch.commit();
  }

  // ===========================================================================
  // INVOICES
  // ===========================================================================

  List<Invoice> _mapInvoices(QuerySnapshot<Map<String, dynamic>> q) {
    final list = q.docs.map((d) => Invoice.fromMap(d.id, d.data())).toList();
    // Moi nhat len dau: theo ky (yyyy-MM) roi theo ten phong.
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

  Stream<List<Invoice>> tenantInvoices(String tenantId) =>
      _invoices.where('tenantId', isEqualTo: tenantId).snapshots().map(_mapInvoices);

  /// Lap hoa don: luu hoa don, cap nhat chi so dien nuoc moi cho phong
  /// va gui thong bao cho nguoi thue - tat ca trong 1 batch (nguyen tu).
  Future<void> createInvoice(Invoice invoice) async {
    final batch = _db.batch();
    batch.set(_invoices.doc(invoice.id), invoice.toMap());
    batch.update(_rooms.doc(invoice.roomId), {
      'electricIndex': invoice.electricNew,
      'waterIndex': invoice.waterNew,
    });
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: invoice.tenantId,
        title: 'Hóa đơn ${Formatters.monthLabel(invoice.month).toLowerCase()}',
        body: 'Phòng ${invoice.roomName}: ${Formatters.vnd(invoice.total)}. '
            'Hạn đóng ${Formatters.date(invoice.dueDate)}.',
        type: NotificationType.invoice,
      ),
    );
    await batch.commit();
  }

  /// Nguoi thue bao "Da chuyen khoan" -> cho chu tro xac nhan.
  Future<void> tenantReportPaid(Invoice invoice) async {
    final batch = _db.batch();
    batch.update(_invoices.doc(invoice.id), {'status': InvoiceStatus.pending});
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: invoice.landlordId,
        title: 'Người thuê báo đã thanh toán',
        body: '${invoice.tenantName} (phòng ${invoice.roomName}) báo đã chuyển '
            '${Formatters.vnd(invoice.total)} cho ${Formatters.monthLabel(invoice.month).toLowerCase()}.',
        type: NotificationType.payment,
      ),
    );
    await batch.commit();
  }

  /// Chu tro xac nhan da thu tien.
  Future<void> confirmPaid(Invoice invoice) async {
    final batch = _db.batch();
    batch.update(_invoices.doc(invoice.id), {
      'status': InvoiceStatus.paid,
      'paidAt': Timestamp.now(),
    });
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: invoice.tenantId,
        title: 'Đã xác nhận thanh toán',
        body: 'Chủ trọ đã nhận ${Formatters.vnd(invoice.total)} - '
            '${Formatters.monthLabel(invoice.month).toLowerCase()}, phòng ${invoice.roomName}.',
        type: NotificationType.payment,
      ),
    );
    await batch.commit();
  }

  /// Xoa hoa don (chi khi chua thanh toan) va tra lai chi so cu cho phong.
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

  // ===========================================================================
  // ISSUES (BAO SU CO)
  // ===========================================================================

  List<IssueReport> _mapIssues(QuerySnapshot<Map<String, dynamic>> q) {
    final list = q.docs.map((d) => IssueReport.fromMap(d.id, d.data())).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Stream<List<IssueReport>> landlordIssues(String landlordId) =>
      _issues.where('landlordId', isEqualTo: landlordId).snapshots().map(_mapIssues);

  Stream<List<IssueReport>> tenantIssues(String tenantId) =>
      _issues.where('tenantId', isEqualTo: tenantId).snapshots().map(_mapIssues);

  Future<void> createIssue({
    required AppUser tenant,
    required Room room,
    required String title,
    required String description,
    required String priority,
  }) async {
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

  Future<void> updateIssueStatus(IssueReport issue, String status, String note) async {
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

  // ===========================================================================
  // NOTIFICATIONS
  // ===========================================================================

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
    return _notifications.where('userId', isEqualTo: userId).snapshots().map((q) {
      final list = q.docs.map((d) => AppNotification.fromMap(d.id, d.data())).toList();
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

  Future<void> deleteNotification(String id) => _notifications.doc(id).delete();

  // ===========================================================================
  // CHAT (chu tro <-> nguoi thue)
  // ===========================================================================

  /// Moi cap chu tro - nguoi thue co 1 phong chat co dinh.
  static String chatId(String landlordId, String tenantId) => '${landlordId}_$tenantId';

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _db.collection(Collections.chats).doc(chatId).collection(Collections.messages);

  /// 200 tin nhan gan nhat, moi nhat dau tien (dung cho ListView reverse).
  Stream<List<ChatMessage>> messages(String chatId) {
    return _messages(chatId)
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((q) => q.docs.map((d) => ChatMessage.fromMap(d.id, d.data())).toList());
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
      ChatMessage(id: '', senderId: senderId, text: text.trim(), createdAt: DateTime.now())
          .toMap(),
    );
    batch.set(
      _notifications.doc(),
      _notificationData(
        userId: receiverId,
        title: 'Tin nhắn từ $senderName',
        body: text.trim().length > 80 ? '${text.trim().substring(0, 80)}...' : text.trim(),
        type: NotificationType.chat,
      ),
    );
    await batch.commit();
  }
}
