import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/room_provider.dart';
import '../../services/invoice_calculator.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

class BatchInvoiceScreen extends StatefulWidget {
  const BatchInvoiceScreen({super.key});

  @override
  State<BatchInvoiceScreen> createState() => _BatchInvoiceScreenState();
}

class _BatchInvoiceScreenState extends State<BatchInvoiceScreen> {
  late DateTime _month;
  final Map<String, TextEditingController> _eCtrl = {};
  final Map<String, TextEditingController> _wCtrl = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  @override
  void dispose() {
    for (final c in _eCtrl.values) {
      c.dispose();
    }
    for (final c in _wCtrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrlFor(Map<String, TextEditingController> map, String id, int initial) {
    return map.putIfAbsent(id, () {
      final c = TextEditingController(text: '$initial');
      c.addListener(() => setState(() {}));
      return c;
    });
  }

  int? _previewRoom(Room r, int electricPrice, int waterPrice, int serviceFee) {
    final landlord = context.read<AuthProvider>().user;
    final waterType = r.effectiveWaterBillingType(landlord);
    final serviceType = r.effectiveServiceFeeType(landlord);
    final ePrice = r.effectiveElectricPrice(landlord);
    final wPrice = r.effectiveWaterPrice(landlord);
    final sFee = r.effectiveServiceFee(landlord);
    final occupantCount = r.occupiedSlots > 0 ? r.occupiedSlots : 1;
    final isMeterWater = waterType == WaterBillingType.meter;
    final eNew = int.tryParse(_eCtrl[r.id]?.text.trim() ?? '');
    final wNew = isMeterWater
        ? int.tryParse(_wCtrl[r.id]?.text.trim() ?? '')
        : r.waterIndex;
    if (eNew == null ||
        wNew == null ||
        eNew < r.electricIndex ||
        (isMeterWater && wNew < r.waterIndex)) {
      return null;
    }
    return InvoiceCalculator.calculate(
      roomPrice: r.price,
      electricOld: r.electricIndex,
      electricNew: eNew,
      electricPrice: ePrice,
      waterOld: r.waterIndex,
      waterNew: wNew,
      waterPrice: wPrice,
      waterBillingType: waterType,
      serviceFee: sFee,
      serviceFeeType: serviceType,
      occupantCount: occupantCount,
    ).total;
  }

  Future<void> _submitAll(List<Room> pendingRooms) async {
    final landlord = context.read<AuthProvider>().user;
    final drafts = <BatchInvoiceDraft>[];
    for (final r in pendingRooms) {
      final isMeterWater = r.effectiveWaterBillingType(landlord) == WaterBillingType.meter;
      final eNew = int.tryParse(_eCtrl[r.id]?.text.trim() ?? '');
      final wNew = isMeterWater
          ? int.tryParse(_wCtrl[r.id]?.text.trim() ?? '')
          : r.waterIndex;
      if (eNew == null ||
          wNew == null ||
          eNew < r.electricIndex ||
          (isMeterWater && wNew < r.waterIndex)) {
        showSnack(
          context,
          'Chỉ số điện/nước phòng ${r.name} không hợp lệ (số mới phải ≥ số cũ).',
          error: true,
        );
        return;
      }
      drafts.add(BatchInvoiceDraft(
        room: r,
        electricOld: r.electricIndex,
        electricNew: eNew,
        waterOld: r.waterIndex,
        waterNew: wNew,
      ));
    }
    setState(() => _saving = true);
    final error = await context.read<InvoiceProvider>().createBatchInvoices(
          month: Formatters.monthKey(_month),
          drafts: drafts,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) {
      showSnack(context, 'Đã lập ${drafts.length} hóa đơn và gửi thông báo.');
      Navigator.pop(context);
    } else {
      showSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final landlord = context.watch<AuthProvider>().user;
    final rooms = context.watch<RoomProvider>().rooms;
    final invoices = context.watch<InvoiceProvider>();
    final monthKey = Formatters.monthKey(_month);
    final pendingRooms = rooms
        .where((r) => r.isOccupied && !invoices.hasInvoiceFor(r.id, monthKey))
        .toList();

    for (final r in pendingRooms) {
      _ctrlFor(_eCtrl, r.id, r.electricIndex);
      _ctrlFor(_wCtrl, r.id, r.waterIndex);
    }

    int grandTotal = 0;
    if (landlord != null) {
      for (final r in pendingRooms) {
        grandTotal += _previewRoom(
              r,
              landlord.electricPrice,
              landlord.waterPrice,
              landlord.serviceFee,
            ) ??
            0;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lập hóa đơn hàng loạt')),
      body: ResponsiveCenter(
        maxWidth: 860,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const AppSvgIcon(AppIcon.invoice),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kỳ ${Formatters.monthLabel(monthKey)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${pendingRooms.length} phòng chưa lập • Dự kiến ${Formatters.vnd(grandTotal)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: pendingRooms.isEmpty
                  ? const EmptyView(
                      icon: AppIcon.check,
                      message: 'Tất cả phòng đang thuê đã có hóa đơn kỳ này.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: pendingRooms.length,
                      itemBuilder: (context, index) {
                        final r = pendingRooms[index];
                        final total = landlord == null
                            ? null
                            : _previewRoom(
                                r,
                                landlord.electricPrice,
                                landlord.waterPrice,
                                landlord.serviceFee,
                              );
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Phòng ${r.name} • ${r.tenantName ?? ''}',
                                        style: const TextStyle(fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    Text(
                                      total == null ? 'Sai chỉ số' : Formatters.vnd(total),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: total == null
                                            ? Theme.of(context).colorScheme.error
                                            : Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _eCtrl[r.id],
                                        keyboardType: TextInputType.number,
                                        decoration: InputDecoration(
                                          labelText: 'Điện mới (cũ ${r.electricIndex})',
                                          isDense: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: r.effectiveWaterBillingType(landlord) ==
                                              WaterBillingType.meter
                                          ? TextField(
                                              controller: _wCtrl[r.id],
                                              keyboardType: TextInputType.number,
                                              decoration: InputDecoration(
                                                labelText: 'Nước mới (cũ ${r.waterIndex})',
                                                isDense: true,
                                              ),
                                            )
                                          : InputDecorator(
                                              decoration: const InputDecoration(
                                                labelText: 'Tiền nước',
                                                isDense: true,
                                              ),
                                              child: Text(
                                                WaterBillingType.label(
                                                  r.effectiveWaterBillingType(landlord),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context).textTheme.bodySmall,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (pendingRooms.isNotEmpty)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: LoadingButton(
                    label: 'Lập ${pendingRooms.length} hóa đơn',
                    icon: AppIcon.check,
                    loading: _saving,
                    onPressed: () => _submitAll(pendingRooms),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
