import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/app_user.dart';
import '../models/invoice.dart';
import '../models/room.dart';
import '../services/invoice_calculator.dart';
import '../services/local_notification_service.dart';
import 'base_data_provider.dart';

class BatchInvoiceDraft {
  final Room room;
  final int electricOld;
  final int electricNew;
  final int waterOld;
  final int waterNew;
  final int otherFee;
  final String otherFeeNote;

  const BatchInvoiceDraft({
    required this.room,
    required this.electricOld,
    required this.electricNew,
    required this.waterOld,
    required this.waterNew,
    this.otherFee = 0,
    this.otherFeeNote = '',
  });
}

class InvoiceProvider extends BaseDataProvider {
  InvoiceProvider(super.service, {LocalNotificationService? local})
      : _local = local ?? LocalNotificationService.instance;

  final LocalNotificationService _local;
  List<Invoice> _invoices = [];
  String? _statusFilter;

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

  bool hasInvoiceFor(String roomId, String month) =>
      _invoices.any((i) => i.roomId == roomId && i.month == month);

  int unpaidTotalForRoom(String roomId) => _invoices
      .where((i) => i.roomId == roomId && i.status != InvoiceStatus.paid)
      .fold(0, (sum, i) => sum + i.total);

  bool hasPendingPaymentForRoom(String roomId) => _invoices
      .any((i) => i.roomId == roomId && i.status == InvoiceStatus.pending);

  int revenueOf(String month) => _invoices
      .where((i) => i.month == month && i.status == InvoiceStatus.paid)
      .fold(0, (sum, i) => sum + i.total);

  int billedOf(String month) =>
      _invoices.where((i) => i.month == month).fold(0, (sum, i) => sum + i.total);

  int get outstandingTotal => _invoices
      .where((i) => i.status != InvoiceStatus.paid)
      .fold(0, (sum, i) => sum + i.total);

  int get unpaidCount =>
      _invoices.where((i) => i.status != InvoiceStatus.paid).length;

  int get pendingConfirmCount =>
      _invoices.where((i) => i.status == InvoiceStatus.pending).length;

  List<MapEntry<String, int>> revenueLastMonths({int count = 6, DateTime? now}) {
    final today = now ?? DateTime.now();
    return List.generate(count, (index) {
      final month = DateTime(today.year, today.month - (count - 1 - index));
      final key = Formatters.monthKey(month);
      return MapEntry(key, revenueOf(key));
    });
  }

  @override
  void subscribe(AppUser user) {
    final stream = user.isLandlord
        ? service.landlordInvoices(user.uid)
        : service.tenantInvoices(user.uid);
    listenTo<List<Invoice>>(stream, (data) {
      _invoices = data;
      _local.syncInvoiceReminders(data, isLandlord: user.isLandlord);
    });
    _local.scheduleMonthlyMeterReminder(isLandlord: user.isLandlord);
  }

  @override
  void resetData() => _invoices = [];

  void setStatusFilter(String? status) {
    _statusFilter = status;
    safeNotify();
  }

  Invoice _buildInvoice({
    required AppUser landlord,
    required Room room,
    required String month,
    required int electricOld,
    required int electricNew,
    required int waterOld,
    required int waterNew,
    required int otherFee,
    required String otherFeeNote,
  }) {
    final occupantCount = room.occupiedSlots > 0 ? room.occupiedSlots : 1;
    final ePrice = room.effectiveElectricPrice(landlord);
    final wPrice = room.effectiveWaterPrice(landlord);
    final wType = room.effectiveWaterBillingType(landlord);
    final sFee = room.effectiveServiceFee(landlord);
    final sType = room.effectiveServiceFeeType(landlord);
    final breakdown = InvoiceCalculator.calculate(
      roomPrice: room.price,
      electricOld: electricOld,
      electricNew: electricNew,
      electricPrice: ePrice,
      waterOld: waterOld,
      waterNew: waterNew,
      waterPrice: wPrice,
      waterBillingType: wType,
      serviceFee: sFee,
      serviceFeeType: sType,
      occupantCount: occupantCount,
      otherFee: otherFee,
    );
    return Invoice(
      id: Invoice.buildId(room.id, month),
      landlordId: landlord.uid,
      tenantId: room.tenantId ?? room.effectiveTenantIds.first,
      tenantIds: room.effectiveTenantIds,
      tenantName: room.tenantName ?? '',
      roomId: room.id,
      roomName: room.name,
      month: month,
      roomPrice: room.price,
      electricOld: electricOld,
      electricNew: electricNew,
      electricPrice: ePrice,
      waterOld: waterOld,
      waterNew: waterNew,
      waterPrice: wPrice,
      waterBillingType: wType,
      serviceFee: sFee,
      serviceFeeType: sType,
      occupantCount: occupantCount,
      otherFee: otherFee,
      otherFeeNote: otherFeeNote.trim(),
      total: breakdown.total,
      createdAt: DateTime.now(),
      dueDate: InvoiceCalculator.dueDateFor(Formatters.monthFromKey(month)),
    );
  }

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
      final invoice = _buildInvoice(
        landlord: landlord,
        room: room,
        month: month,
        electricOld: electricOld,
        electricNew: electricNew,
        waterOld: waterOld,
        waterNew: waterNew,
        otherFee: otherFee,
        otherFeeNote: otherFeeNote,
      );
      await service.createInvoice(invoice);
    });
  }

  Future<String?> createBatchInvoices({
    required String month,
    required List<BatchInvoiceDraft> drafts,
  }) async {
    final landlord = currentUser;
    if (landlord == null || !landlord.isLandlord) {
      return 'Chỉ chủ trọ mới được lập hóa đơn';
    }
    if (drafts.isEmpty) return 'Không có phòng nào để lập hóa đơn';

    return guard(() async {
      final list = <Invoice>[];
      for (final d in drafts) {
        if (!d.room.isOccupied || hasInvoiceFor(d.room.id, month)) continue;
        list.add(_buildInvoice(
          landlord: landlord,
          room: d.room,
          month: month,
          electricOld: d.electricOld,
          electricNew: d.electricNew,
          waterOld: d.waterOld,
          waterNew: d.waterNew,
          otherFee: d.otherFee,
          otherFeeNote: d.otherFeeNote,
        ));
      }
      if (list.isEmpty) {
        throw ArgumentError('Tất cả phòng đã có hóa đơn kỳ này.');
      }
      await service.createBatchInvoices(list);
    });
  }

  Future<String?> updateInvoice({
    required Invoice original,
    required int electricOld,
    required int electricNew,
    required int waterOld,
    required int waterNew,
    int otherFee = 0,
    String otherFeeNote = '',
  }) async {
    if (original.isPaid) return 'Không thể sửa hóa đơn đã thanh toán';
    return guard(() async {
      final breakdown = InvoiceCalculator.calculate(
        roomPrice: original.roomPrice,
        electricOld: electricOld,
        electricNew: electricNew,
        electricPrice: original.electricPrice,
        waterOld: waterOld,
        waterNew: waterNew,
        waterPrice: original.waterPrice,
        waterBillingType: original.waterBillingType,
        serviceFee: original.serviceFee,
        serviceFeeType: original.serviceFeeType,
        occupantCount: original.occupantCount,
        otherFee: otherFee,
      );
      final updated = Invoice(
        id: original.id,
        landlordId: original.landlordId,
        tenantId: original.tenantId,
        tenantIds: original.tenantIds,
        tenantName: original.tenantName,
        roomId: original.roomId,
        roomName: original.roomName,
        month: original.month,
        roomPrice: original.roomPrice,
        electricOld: electricOld,
        electricNew: electricNew,
        electricPrice: original.electricPrice,
        waterOld: waterOld,
        waterNew: waterNew,
        waterPrice: original.waterPrice,
        waterBillingType: original.waterBillingType,
        serviceFee: original.serviceFee,
        serviceFeeType: original.serviceFeeType,
        occupantCount: original.occupantCount,
        otherFee: otherFee,
        otherFeeNote: otherFeeNote.trim(),
        total: breakdown.total,
        status: original.status,
        createdAt: original.createdAt,
        dueDate: original.dueDate,
        paidAt: original.paidAt,
      );
      await service.updateInvoice(updated);
    });
  }

  Future<String?> tenantReportPaid(
    Invoice invoice, {
    String? sepayTransactionId,
  }) =>
      guard(() => service.tenantReportPaid(
            invoice,
            sepayTransactionId: sepayTransactionId,
          ));

  Future<String?> confirmPaid(
    Invoice invoice, {
    String paymentMethod = 'transfer',
    String? sepayTransactionId,
  }) =>
      guard(() => service.confirmPaid(
            invoice,
            paymentMethod: paymentMethod,
            sepayTransactionId: sepayTransactionId,
          ));

  Future<String?> deleteInvoice(Invoice invoice) =>
      guard(() => service.deleteInvoice(invoice));
}
