import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/app_user.dart';
import '../models/invoice.dart';
import '../models/room.dart';
import '../services/invoice_calculator.dart';
import 'base_data_provider.dart';

/// Quan ly hoa don: chu tro lap / xac nhan, nguoi thue xem / bao da thanh toan.
class InvoiceProvider extends BaseDataProvider {
  InvoiceProvider(super.service);

  List<Invoice> _invoices = [];
  String? _statusFilter; // null = tat ca

  List<Invoice> get invoices => _invoices;
  String? get statusFilter => _statusFilter;

  List<Invoice> get filteredInvoices => _statusFilter == null
      ? _invoices
      : _invoices.where((i) => i.status == _statusFilter).toList();

  List<Invoice> invoicesOfRoom(String roomId) =>
      _invoices.where((i) => i.roomId == roomId).toList();

  Invoice? invoiceById(String id) {
    for (final i in _invoices) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Kiem tra phong da co hoa don cua ky [month] chua (tranh lap trung).
  bool hasInvoiceFor(String roomId, String month) =>
      _invoices.any((i) => i.roomId == roomId && i.month == month);

  // --------------------------- Thong ke --------------------------------

  /// Doanh thu da thu duoc cua mot ky.
  int revenueOf(String month) => _invoices
      .where((i) => i.month == month && i.status == InvoiceStatus.paid)
      .fold(0, (sum, i) => sum + i.total);

  /// Tong tien cua ky (ca da thu va chua thu).
  int billedOf(String month) =>
      _invoices.where((i) => i.month == month).fold(0, (sum, i) => sum + i.total);

  /// Tong tien con no (chua thanh toan + cho xac nhan).
  int get outstandingTotal => _invoices
      .where((i) => i.status != InvoiceStatus.paid)
      .fold(0, (sum, i) => sum + i.total);

  int get unpaidCount => _invoices.where((i) => i.status != InvoiceStatus.paid).length;

  int get pendingConfirmCount =>
      _invoices.where((i) => i.status == InvoiceStatus.pending).length;

  /// Doanh thu [count] thang gan nhat (cu -> moi) de ve bieu do.
  List<MapEntry<String, int>> revenueLastMonths({int count = 6, DateTime? now}) {
    final today = now ?? DateTime.now();
    return List.generate(count, (index) {
      final month = DateTime(today.year, today.month - (count - 1 - index));
      final key = Formatters.monthKey(month);
      return MapEntry(key, revenueOf(key));
    });
  }

  // --------------------------- Lang nghe -------------------------------
  @override
  void subscribe(AppUser user) {
    final stream = user.isLandlord
        ? service.landlordInvoices(user.uid)
        : service.tenantInvoices(user.uid);
    listenTo<List<Invoice>>(stream, (data) => _invoices = data);
  }

  @override
  void resetData() => _invoices = [];

  void setStatusFilter(String? status) {
    _statusFilter = status;
    safeNotify();
  }

  // ---------------------------- Thao tac -------------------------------

  /// Chu tro lap hoa don cho [room] o ky [month].
  ///
  /// Don gia dien, nuoc, phi dich vu lay tu cai dat cua chu tro hien tai.
  Future<String?> createInvoice({
    required Room room,
    required String month,
    required int electricOld,
    required int electricNew,
    required int waterOld,
    required int waterNew,
    int otherFee = 0,
    String otherFeeNote = '',
  }) async {
    final landlord = currentUser;
    if (landlord == null || !landlord.isLandlord) {
      return 'Chỉ chủ trọ mới được lập hóa đơn';
    }
    if (!room.isOccupied) return 'Phòng chưa có người thuê';
    if (hasInvoiceFor(room.id, month)) {
      return 'Phòng ${room.name} đã có hóa đơn ${Formatters.monthLabel(month).toLowerCase()}';
    }

    return guard(() async {
      // Tinh tien bang lop nghiep vu (da duoc Unit Test).
      final breakdown = InvoiceCalculator.calculate(
        roomPrice: room.price,
        electricOld: electricOld,
        electricNew: electricNew,
        electricPrice: landlord.electricPrice,
        waterOld: waterOld,
        waterNew: waterNew,
        waterPrice: landlord.waterPrice,
        serviceFee: landlord.serviceFee,
        otherFee: otherFee,
      );
      final invoice = Invoice(
        id: Invoice.buildId(room.id, month),
        landlordId: landlord.uid,
        tenantId: room.tenantId!,
        tenantName: room.tenantName ?? '',
        roomId: room.id,
        roomName: room.name,
        month: month,
        roomPrice: room.price,
        electricOld: electricOld,
        electricNew: electricNew,
        electricPrice: landlord.electricPrice,
        waterOld: waterOld,
        waterNew: waterNew,
        waterPrice: landlord.waterPrice,
        serviceFee: landlord.serviceFee,
        otherFee: otherFee,
        otherFeeNote: otherFeeNote.trim(),
        total: breakdown.total,
        createdAt: DateTime.now(),
        dueDate: InvoiceCalculator.dueDateFor(Formatters.monthFromKey(month)),
      );
      await service.createInvoice(invoice);
    });
  }

  Future<String?> tenantReportPaid(Invoice invoice) =>
      guard(() => service.tenantReportPaid(invoice));

  Future<String?> confirmPaid(Invoice invoice) => guard(() => service.confirmPaid(invoice));

  Future<String?> deleteInvoice(Invoice invoice) =>
      guard(() => service.deleteInvoice(invoice));
}
